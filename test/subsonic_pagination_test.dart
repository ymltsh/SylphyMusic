import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/services/sources.dart';

import 'media_proxy_test.dart' show NetworkTestBinding;

class _CountingVault extends AuthVault {
  int reads = 0;
  @override
  Future<String?> read(String id, String name) async {
    reads++;
    return 'fixture-password';
  }
}

void main() {
  NetworkTestBinding();
  late HttpServer server;
  late SubsonicAdapter adapter;
  late _CountingVault vault;
  late List<int> offsets;
  late List<String> salts;
  late int concurrent;
  late int peak;
  late bool repeatedPage;
  late bool incompleteAlbum;
  late bool malformedJson;
  late bool apiFailure;

  setUp(() async {
    offsets = [];
    salts = [];
    concurrent = 0;
    peak = 0;
    repeatedPage = false;
    incompleteAlbum = false;
    malformedJson = false;
    apiFailure = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final query = request.uri.queryParameters;
      salts.add(query['s']!);
      Map<String, Object?> payload = {'status': 'ok'};
      if (request.uri.path.endsWith('/getAlbumList2.view')) {
        final offset = int.parse(query['offset']!);
        offsets.add(offset);
        // Clamp the requested 300 items to a fixture-imposed limit of five.
        final first = repeatedPage && offset == 5 ? 0 : offset;
        payload['albumList2'] = {
          'album': [
            for (var i = first; i < min(11, first + 5); i++) {'id': 'a$i'},
          ],
        };
      } else if (request.uri.path.endsWith('/getAlbum.view')) {
        final id = query['id']!;
        final n = int.parse(id.substring(1));
        concurrent++;
        peak = max(peak, concurrent);
        // Return the first request in each fixture batch last.
        await Future<void>.delayed(Duration(milliseconds: n % 5 == 0 ? 70 : 8));
        concurrent--;
        if (apiFailure && id == 'a1') {
          payload = {
            'status': 'failed',
            'error': {'code': 50},
          };
        } else {
          payload['album'] = {
            'id': id,
            'songCount': incompleteAlbum && id == 'a1' ? 2 : 1,
            'song': [
              {'id': 's$n', 'title': '每首歌 $n'},
            ],
          };
        }
      }
      // Omit charset deliberately: the Subsonic JSON bytes are UTF-8.
      request.response.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json',
      );
      if (malformedJson) {
        request.response.add([123, 0xff, 125]);
      } else {
        request.response.add(
          utf8.encode(jsonEncode({'subsonic-response': payload})),
        );
      }
      await request.response.close();
    });
    vault = _CountingVault();
    adapter = SubsonicAdapter(
      SourceProfile(
        id: 'fixture-subsonic',
        name: 'Fixture Subsonic',
        kind: SourceKind.subsonic,
        url: 'http://127.0.0.1:${server.port}',
        username: 'fixture',
      ),
      vault,
    );
  });

  tearDown(() async {
    adapter.close();
    await server.close(force: true);
  });

  test(
    'capped pages reach empty, album fan-out is bounded and ordered',
    () async {
      final tracks = await adapter.fetchLibrary();
      expect(offsets, [0, 5, 10, 11]);
      expect(
        tracks.map((track) => track.ref.id),
        List.generate(11, (i) => 's$i'),
      );
      expect(tracks.first.title, '每首歌 0');
      expect(peak, 4);
      expect(vault.reads, 1);
      expect(salts.toSet(), hasLength(salts.length));
      await adapter.validateConnection();
      expect(
        vault.reads,
        2,
        reason: 'scan credentials were not cached on the adapter',
      );
    },
  );

  test('a repeated album page fails rather than ending the scan', () async {
    repeatedPage = true;
    await expectLater(adapter.libraryPages().drain<void>(), throwsStateError);
    expect(offsets, [0, 5]);
  });

  test('an incomplete album fails before yielding a partial batch', () async {
    incompleteAlbum = true;
    var pages = 0;
    await expectLater(
      adapter.libraryPages().map((page) => pages++).drain<void>(),
      throwsStateError,
    );
    expect(pages, 0);
    expect(offsets, [0]);
    expect(concurrent, 0);
  });

  test('an API failure drains the other requests without advancing', () async {
    apiFailure = true;
    await expectLater(
      adapter.fetchLibrary(),
      throwsA(isA<HttpFailure>().having((e) => e.status, 'status', 403)),
    );
    expect(concurrent, 0);
    expect(offsets, [0]);
  });

  test('invalid UTF-8 fails strictly', () async {
    malformedJson = true;
    await expectLater(adapter.fetchLibrary(), throwsFormatException);
  });
}
