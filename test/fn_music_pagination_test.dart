import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/services/library_sync.dart';
import 'package:sylphy_music/services/sources.dart';

import 'live_emby_test.dart' show MemoryVault;
import 'media_proxy_test.dart' show NetworkTestBinding;

void main() {
  NetworkTestBinding();
  late HttpServer server;
  late FnMusicAdapter adapter;
  late List<int> requested;
  late FutureOr<Map<String, Object?>> Function(int page) response;
  List<Map<String, String>> tracks(int start, int length) => List.generate(
    length,
    (i) => {'guid': 'track-${start + i}', 'title': '歌曲 ${start + i}'},
  );

  setUp(() async {
    requested = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      expect(request.uri.path, '/music/api/v1/track/list');
      expect(request.uri.queryParameters['size'], '200');
      final page = int.parse(request.uri.queryParameters['page']!);
      requested.add(page);
      final data = await response(page);
      // Includes UTF-8 without a charset to exercise explicit byte decoding.
      request.response.headers.set('content-type', 'application/json');
      request.response.add(utf8.encode(jsonEncode({'code': 0, 'data': data})));
      await request.response.close();
    });
    adapter = FnMusicAdapter(
      SourceProfile(
        id: 's',
        name: 'Fixture',
        kind: SourceKind.fnMusic,
        url: 'http://127.0.0.1:${server.port}/music',
        username: 'fixture',
      ),
      MemoryVault(),
    );
  });

  tearDown(() async {
    adapter.close();
    await server.close(force: true);
  });

  test(
    'prefetches only one page while staging and reads UTF-8 metadata',
    () async {
      final prefetched = Completer<void>();
      response = (page) {
        if (page == 2) prefetched.complete();
        return {
          'total': '401',
          'list': tracks((page - 1) * 200, page == 3 ? 1 : 200),
        };
      };
      final stream = StreamIterator(adapter.libraryPages());
      addTearDown(stream.cancel);

      expect(await stream.moveNext(), isTrue);
      expect(stream.current.first.title, '歌曲 0');
      await prefetched.future.timeout(const Duration(seconds: 3));
      expect(requested, [1, 2]);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.first.ref.id, 'track-200');
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.single.ref.id, 'track-400');
      expect(await stream.moveNext(), isFalse);
      expect(requested, [1, 2, 3]);
    },
  );

  test('returns only an explicitly empty library', () async {
    response = (_) => {'total': 0, 'list': []};
    expect(await adapter.fetchLibrary(), isEmpty);
    expect(requested, [1]);
  });

  test(
    'short first page with larger total fails; never adapts stride',
    () async {
      response = (_) => {'total': 201, 'list': tracks(0, 100)};
      await expectLater(adapter.fetchLibrary(), throwsStateError);
      expect(requested, [1]);
    },
  );

  test('later empty page cannot certify a complete index', () async {
    response = (page) => {
      'total': 201,
      'list': page == 1 ? tracks(0, 200) : [],
    };
    await expectLater(adapter.fetchLibrary(), throwsStateError);
  });

  test('rejects changing totals and adjacent repeated identities', () async {
    response = (page) => {
      'total': page == 1 ? 201 : 202,
      'list': tracks((page - 1) * 200, page == 1 ? 200 : 2),
    };
    await expectLater(adapter.fetchLibrary(), throwsStateError);

    response = (page) => {
      'total': 201,
      'list': page == 1 ? tracks(0, 200) : tracks(42, 1),
    };
    await expectLater(adapter.fetchLibrary(), throwsStateError);
  });

  test(
    'malformed prefetched page does not leak an unhandled error on cancel',
    () async {
      final seen = Completer<void>();
      final resumeResponse = Completer<void>();
      response = (page) async {
        if (page == 1) return {'total': 201, 'list': tracks(0, 200)};
        seen.complete();
        await resumeResponse.future;
        return {'total': 201, 'list': 'wrong'};
      };
      final stream = StreamIterator(adapter.libraryPages());
      addTearDown(stream.cancel);
      expect(await stream.moveNext(), isTrue);
      await seen.future;
      await stream.cancel();
      resumeResponse.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(requested, [1, 2]);
    },
  );
  test(
    'non-adjacent duplicate discards staging and retains the previous catalog',
    () async {
      response = (page) => {
        'total': 401,
        'list': page == 3 ? tracks(20, 1) : tracks((page - 1) * 200, 200),
      };
      final root = await Directory.systemTemp.createTemp('sylphy-fnos-stage-');
      final db = AppDb(root);
      final source = adapter.profile;
      final sync = LibrarySync(db, AdapterFactory(MemoryVault()));
      addTearDown(() async {
        await sync.shutdown();
        await db.close();
        await root.delete(recursive: true);
      });
      await db.open();
      await db.putSource(source);
      await db.replaceSourceTracks(source.id, [
        Track(
          ref: TrackRef(source.id, 'old'),
          title: 'old',
          artist: 'A',
          album: 'B',
        ),
      ]);
      await expectLater(sync.sync(source), throwsStateError);
      expect((await db.tracks()).map((track) => track.ref.id), ['old']);
      expect(await db.db.query('index_tracks'), isEmpty);
      expect(requested, [1, 2, 3]);
    },
  );
}
