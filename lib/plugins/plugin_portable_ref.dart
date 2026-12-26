import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../core/models.dart';

/// Conservative v1 identity for remote sources. Never return the account,
/// server URL or credentials in clear text. The hash is not a secret.
String? portableSourceKey(SourceProfile source) {
  if (source.kind == SourceKind.local || source.kind == SourceKind.plugin) {
    return null;
  }
  final uri = Uri.tryParse(source.url.trim());
  if (uri == null || !['http', 'https'].contains(uri.scheme) ||
      !uri.hasAuthority || uri.host.isEmpty || uri.userInfo.isNotEmpty ||
      uri.hasQuery || uri.hasFragment) return null;
  final identity = jsonEncode([
    'sylphy.remote-source.v1',
    source.kind.name,
    uri.toString().replaceFirst(RegExp(r'/+$'), ''),
    source.username.trim(),
    source.remoteUserId,
    source.webdavBasePath,
  ]);
  return sha256.convert(utf8.encode(identity)).toString();
}

/// Fail closed for ambiguous matches and disabled sources.
SourceProfile? resolvePortableSource(
  Iterable<SourceProfile> sources, String key,
) {
  SourceProfile? match;
  for (final source in sources) {
    if (!source.enabled || portableSourceKey(source) != key) continue;
    if (match != null) return null;
    match = source;
  }
  return match;
}
