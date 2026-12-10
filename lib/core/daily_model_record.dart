import 'dart:convert';

/// A bounded receipt for the two requests involved in making one daily mix.
class DailyModelAttempt {
  const DailyModelAttempt(this.model, this.backup, this.status);
  final String model;
  final bool backup;
  final int? status;

  Map<String, Object?> toJson() => {
    'model': model,
    'backup': backup,
    if (status != null) 'status': status,
  };

  static DailyModelAttempt? fromJson(Object? value) {
    if (value is! Map || value['model'] is! String) return null;
    final model = value['model'] as String;
    return DailyModelAttempt(
      model,
      value['backup'] == true,
      _number(value['status']),
    );
  }
}

class DailyModelStage {
  const DailyModelStage({
    required this.writing,
    required this.attempts,
    required this.elapsedMs,
    required this.succeeded,
    this.reportedModel,
    this.inputTokens,
    this.outputTokens,
    this.totalTokens,
    this.timedOut = false,
  });

  final bool writing, succeeded, timedOut;
  final List<DailyModelAttempt> attempts;
  final int elapsedMs;
  final String? reportedModel;
  final int? inputTokens, outputTokens, totalTokens;

  Map<String, Object?> toJson() => {
    'writing': writing,
    'attempts': attempts.map((attempt) => attempt.toJson()).toList(),
    'elapsed_ms': elapsedMs,
    'succeeded': succeeded,
    if (reportedModel != null) 'reported_model': reportedModel,
    if (inputTokens != null) 'input_tokens': inputTokens,
    if (outputTokens != null) 'output_tokens': outputTokens,
    if (totalTokens != null) 'total_tokens': totalTokens,
    if (timedOut) 'timed_out': true,
  };

  static DailyModelStage? fromJson(Object? value) {
    if (value is! Map) return null;
    final attempts = value['attempts'];
    final reported = value['reported_model'];
    if (attempts is! List) return null;
    return DailyModelStage(
      writing: value['writing'] == true,
      attempts: List.unmodifiable(
        attempts
            .take(4)
            .map(DailyModelAttempt.fromJson)
            .whereType<DailyModelAttempt>(),
      ),
      elapsedMs: _number(value['elapsed_ms']) ?? 0,
      succeeded: value['succeeded'] == true,
      reportedModel: reported is String ? reported : null,
      inputTokens: _number(value['input_tokens']),
      outputTokens: _number(value['output_tokens']),
      totalTokens: _number(value['total_tokens']),
      timedOut: value['timed_out'] == true,
    );
  }

  static List<DailyModelStage>? decode(Object? stored) {
    if (stored is! String) return null;
    try {
      final value = jsonDecode(stored);
      if (value is! List) return null;
      return List.unmodifiable(
        value.take(2).map(fromJson).whereType<DailyModelStage>(),
      );
    } on FormatException {
      return null;
    }
  }
}

int? _number(Object? value) => value is int && value >= 0 ? value : null;
