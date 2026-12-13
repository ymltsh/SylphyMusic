import 'package:flutter_test/flutter_test.dart';

import '../../lib/core/models.dart';
import '../../lib/plugins/plugin_portable_ref.dart';

SourceProfile source(String id, {
  String url = 'https://example.test/music',
  String username = 'alice',
  String remoteUserId = 'user-1',
  bool enabled = true,
  SourceKind kind = SourceKind.emby,
}) => SourceProfile(
  id: id, name: id, kind: kind, url: url, username: username,
  remoteUserId: remoteUserId, enabled: enabled,
);

void main() {
  test('portable source identity survives a migrated local UUID', () {
    final a = source('device-a');
    final b = source('device-b', url: 'https://example.test/music/');
    final key = portableSourceKey(a)!;
    expect(portableSourceKey(b), key);
    expect(resolvePortableSource([b], key)?.id, 'device-b');
    expect(key, hasLength(64));
  });

  test('rejects ambiguous, disabled and unrelated sources', () {
    final key = portableSourceKey(source('a'))!;
    expect(resolvePortableSource([source('b'), source('c')], key), isNull);
    expect(resolvePortableSource([source('b', enabled: false)], key), isNull);
    expect(resolvePortableSource([source('b', username: 'bob')], key), isNull);
    expect(resolvePortableSource([source('b', remoteUserId: 'other')], key), isNull);
    expect(resolvePortableSource([source('b', url: 'https://example.test/Music')], key), isNull);
    expect(portableSourceKey(source('b', kind: SourceKind.local)), isNull);
    expect(portableSourceKey(source('b', kind: SourceKind.plugin)), isNull);
    expect(portableSourceKey(source('b', url: 'https://alice:secret@example.test')), isNull);
    expect(portableSourceKey(source('b', url: 'https://example.test?token=secret')), isNull);
  });
}
