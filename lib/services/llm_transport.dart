import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:http/http.dart' as http;

import 'api_settings.dart';
import 'sources.dart' show AuthVault;

Future<http.StreamedResponse> sendLlmRequest({
  required http.Client client,
  required ApiSettings settings,
  required AuthVault vault,
  required LlmTier tier,
  required Map<String, Object?> payload,
  required Duration timeout,
  required bool Function() isCurrent,
  bool test = false,
  LlmEndpoint? testEndpoint,
  LlmEndpoint? primaryOverride,
  void Function(String)? onCredential,
  void Function(int attempt, int status)? onRetry,
  void Function(String model, bool backup, int? status)? onAttempt,
}) async {
  final watch = Stopwatch()..start();
  final route = settings.llmRoute(tier);
  final selected = test ? testEndpoint : (primaryOverride ?? route.primary);
  if (selected == null) throw const FormatException('尚未选择主模型');
  var target = selected;
  final extra = test ? 0 : route.retries;
  final credentials = <String, String>{};
  var backup = route.backup;
  String tokenFor(LlmEndpoint endpoint) => credentials[endpoint.keyId] ?? '';

  void checkCurrent() {
    if (!isCurrent()) throw http.ClientException('模型配置已更改或请求已取消');
  }

  Duration remaining() {
    final time = timeout - watch.elapsed;
    if (time <= Duration.zero) throw TimeoutException('模型请求已超时');
    return time;
  }

  Future<void> loadCredential(LlmEndpoint endpoint) async {
    final keyId = endpoint.keyId;
    if (keyId == null || credentials.containsKey(keyId)) return;
    final value = (await vault.read(keyId, 'token').timeout(remaining()) ?? '')
        .trim();
    credentials[keyId] = value;
    if (value.isNotEmpty) onCredential?.call(value);
  }

  await loadCredential(target);
  for (var attempt = 0; ; attempt++) {
    checkCurrent();
    final current = target;
    final token = tokenFor(current);
    final uri = Uri.parse(ApiSettings.validateLlmUrl(current.url));
    final request = http.Request('POST', uri)..followRedirects = false;
    request.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    });
    request.body = jsonEncode({...payload, 'model': current.model});
    final budget = remaining();
    late final http.StreamedResponse response;
    int? attemptedStatus;
    try {
      response = await client.send(request).timeout(budget);
      attemptedStatus = response.statusCode;
    } finally {
      onAttempt?.call(
        current.model,
        !identical(current, selected),
        attemptedStatus,
      );
    }
    final status = response.statusCode;
    if (attempt >= extra || ![429, 502, 503, 504].contains(status)) {
      return response;
    }

    // Inspect only bounded error bodies, never successful model output.
    const maxErrorSize = 65536;
    final bytes = <int>[];
    var truncated = false;
    await for (final chunk in response.stream.timeout(remaining())) {
      if (bytes.length + chunk.length > maxErrorSize) {
        bytes.addAll(chunk.take(maxErrorSize - bytes.length));
        truncated = true;
        break;
      }
      bytes.addAll(chunk);
      remaining();
    }
    final original = http.StreamedResponse(
      Stream<List<int>>.value(bytes),
      status,
      request: response.request,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
      contentLength: bytes.length,
    );
    if (truncated || !isCurrent()) return original;

    final quota = status == 429 && _isQuotaExhausted(bytes);
    final retryAfter = _retryAfter(response.headers['retry-after']);
    final retryAfterDelay =
        retryAfter ?? Duration(milliseconds: 700 * (1 << attempt));
    if (retryAfterDelay >= remaining()) return original;

    // Do not read the backup secret unless the primary actually fails.
    final candidate = backup;
    if (candidate != null && !identical(current, candidate)) {
      try {
        await loadCredential(candidate);
      } catch (_) {
        backup = null;
      }
    }
    final fallback = backup;
    final differentAccount =
        fallback != null &&
        (Uri.parse(fallback.url).origin != uri.origin ||
            tokenFor(fallback) != token);
    final canSwitch =
        fallback != null &&
        !identical(current, fallback) &&
        (fallback.url != current.url ||
            fallback.model != current.model ||
            tokenFor(fallback) != token);
    if (quota) {
      if (!canSwitch || !differentAccount) return original;
      target = fallback ?? current;
    } else if (canSwitch && (status != 429 || retryAfter == null)) {
      target = fallback ?? current;
    }

    if (!isCurrent() || retryAfterDelay >= timeout - watch.elapsed)
      return original;
    onRetry?.call(attempt + 1, status);
    final until = watch.elapsed + retryAfterDelay;
    while (watch.elapsed < until) {
      checkCurrent();
      final left = until - watch.elapsed;
      const poll = Duration(milliseconds: 200);
      if (left > Duration.zero) {
        await Future<void>.delayed(left < poll ? left : poll);
      }
    }
  }
}

bool _isQuotaExhausted(List<int> bytes) {
  try {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) return false;
    final error = decoded['error'];
    final fields = error is Map ? error : decoded;
    const quotaCodes = {
      'insufficient_quota',
      'quota_exceeded',
      'billing_hard_limit_reached',
      'insufficient_balance',
      'billing_not_active',
      'credit_balance_exhausted',
    };
    return [fields['code'], fields['type']].any(
      (value) => value is String && quotaCodes.contains(value.toLowerCase()),
    );
  } on Exception {
    return false;
  }
}

Duration? _retryAfter(String? value) {
  if (value == null) return null;
  final seconds = int.tryParse(value.trim());
  if (seconds != null && seconds >= 0) {
    return Duration(seconds: seconds.clamp(0, 86400).toInt());
  }
  try {
    final delay = HttpDate.parse(value).difference(DateTime.now());
    return delay.isNegative ? Duration.zero : delay;
  } on Exception {
    return null;
  }
}
