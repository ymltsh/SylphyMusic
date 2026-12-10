import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/services/sources.dart';

import 'media_proxy_test.dart' show NetworkTestBinding;

class _MemoryVault extends AuthVault {
  final values = <String, String>{};

  @override
  Future<String?> read(String id, String name) async => values[name];

  @override
  Future<void> write(String id, String name, String value) async {
    values[name] = value;
  }
}

void main() {
  NetworkTestBinding();
  test(
    'Emby decodes unlabelled JSON as UTF-8 and rejects invalid bytes',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final vault = _MemoryVault();
      final adapter = EmbyAdapter(
        SourceProfile(
          id: 'source',
          name: 'fixture',
          kind: SourceKind.emby,
          url: 'http://127.0.0.1:${server.port}',
          username: 'fixture',
        ),
        vault,
      );
      addTearDown(adapter.close);
      List<int> bytes = utf8.encode(
        '{"AccessToken":"fixture","User":{"Id":"测试"}}',
      );
      server.listen((request) async {
        await request.drain<void>();
        request.response
          ..headers.contentType = ContentType('application', 'json')
          ..add(bytes);
        await request.response.close();
      });
      await adapter.login('fixture');
      expect(vault.values['userId'], '测试');

      bytes = [
        ...utf8.encode('{"AccessToken":"fixture","User":{"Id":"'),
        0xff,
        ...utf8.encode('"}}'),
      ];
      await expectLater(adapter.login('fixture'), throwsFormatException);
      expect(vault.values['userId'], '测试');
    },
  );
}
