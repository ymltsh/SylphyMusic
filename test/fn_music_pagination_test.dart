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

class CountingFnVault extends MemoryVault {
  CountingFnVault([this.token = 'one']);
  String token;
  int reads = 0;
  @override
  Future<String?> read(String id, String name) async {
    if (name != 'token') return super.read(id, name);
    reads++;
    return token;
  }
}

void main() {
  NetworkTestBinding();
  late HttpServer server;
  late FnMusicAdapter adapter;
  late List<int> requested;
  late FutureOr<Map<String, Object?>> Function(int page) response;
  late FutureOr<({int status, Map<String, Object?> data})> Function(
    int page,
    int size,
  )?
  sizedResponse;
  late List<(int, int)> requests;
  late List<String?> cookies;
  late CountingFnVault vault;
  List<Map<String, String>> tracks(int start, int length) => List.generate(
    length,
    (i) => {'guid': 'track-${start + i}', 'title': '歌曲 ${start + i}'},
  );

  setUp(() async {
    requested = [];
    requests = [];
    cookies = [];
    sizedResponse = null;
    vault = CountingFnVault();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      expect(request.uri.path, '/music/api/v1/track/list');
      final page = int.parse(request.uri.queryParameters['page']!);
      final size = int.parse(request.uri.queryParameters['size']!);
      requested.add(page);
      requests.add((page, size));
      cookies.add(request.headers.value('cookie'));
      final forSize = sizedResponse;
      if (forSize == null) expect(size, 200);
      final result = forSize == null
          ? (status: 200, data: await response(page))
          : await forSize(page, size);
      request.response.statusCode = result.status;
      final data = result.data;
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
      vault,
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
  const largeTotal = 5401;
  ({int status, Map<String, Object?> data}) sizedPage(
    int page,
    int size, {
    int? servedSize,
    int? offset,
    int total = largeTotal,
    int status = 200,
  }) {
    final start = offset ?? (page - 1) * size;
    return (
      status: status,
      data: {
        'total': total,
        'list': tracks(start, (total - start).clamp(0, servedSize ?? size)),
      },
    );
  }

  test(
    'proves large page boundaries before staging and preserves staging size',
    () async {
      sizedResponse = (page, size) => sizedPage(page, size);
      final ids = <String>[];
      await for (final batch in adapter.libraryPages()) {
        if (ids.isEmpty) {
          expect(requests, [
            (1, 200),
            (1, 1000),
            (2, 1000),
            (5, 200),
            (6, 200),
          ]);
          vault.token = 'two';
        }
        expect(batch.length, lessThanOrEqualTo(200));
        ids.addAll(batch.map((t) => t.ref.id));
      }
      expect(ids, List.generate(largeTotal, (i) => 'track-$i'));
      expect(requests, [
        (1, 200),
        (1, 1000),
        (2, 1000),
        (5, 200),
        (6, 200),
        for (var p = 3; p <= 6; p++) (p, 1000),
      ]);
      expect(vault.reads, 1);
      expect(cookies.toSet(), {'music-token=one'});
      requests.clear();
      cookies.clear();
      await adapter.fetchLibrary();
      expect(vault.reads, 2);
      expect(cookies.toSet(), {'music-token=two'});
    },
  );

  test(
    'HTTP rejection falls back before staging, authentication does not',
    () async {
      sizedResponse = (page, size) =>
          sizedPage(page, size, status: size == 1000 ? 400 : 200);
      expect((await adapter.fetchLibrary()).length, largeTotal);
      expect(requests.take(6), [
        (1, 200),
        (1, 1000),
        (1, 600),
        (2, 600),
        (3, 200),
        (4, 200),
      ]);
      expect(requests.skip(6).every((r) => r.$2 == 600), isTrue);

      requests.clear();
      sizedResponse = (page, size) =>
          sizedPage(page, size, status: size == 1000 ? 401 : 200);
      await expectLater(adapter.fetchLibrary(), throwsA(isA<HttpFailure>()));
      expect(requests, [(1, 200), (1, 1000)]);
    },
  );

  test(
    'server clamps or uses a different offset: walk from page one at 200',
    () async {
      sizedResponse = (page, size) {
        if (size == 1000) return sizedPage(page, size, servedSize: 200);
        if (size == 600 && page == 2) return sizedPage(page, size, offset: 625);
        return sizedPage(page, size);
      };
      final ids = (await adapter.fetchLibrary()).map((track) => track.ref.id);
      expect(ids, List.generate(largeTotal, (i) => 'track-$i'));
      expect(requests.take(6), [
        (1, 200),
        (1, 1000),
        (1, 600),
        (2, 600),
        (3, 200),
        (4, 200),
      ]);
      expect(requests.skip(6), [for (var p = 2; p <= 28; p++) (p, 200)]);
    },
  );

  test(
    'invalid later large page never renegotiates after emitting rows',
    () async {
      sizedResponse = (page, size) => sizedPage(
        page,
        size,
        servedSize: size == 1000 && page == 3 ? 800 : null,
      );
      await expectLater(adapter.fetchLibrary(), throwsStateError);
      expect(requests, [
        (1, 200),
        (1, 1000),
        (2, 1000),
        (5, 200),
        (6, 200),
        (3, 1000),
      ]);
    },
  );

  test(
    'synchronization yields to buffering; cancel leaves old index untouched',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'sylphy-fnos-pressure-',
      );
      final db = AppDb(root);
      var buffering = true;
      final source = adapter.profile;
      final sync = LibrarySync(
        db,
        AdapterFactory(vault),
        deferFnMusicWork: () => buffering,
      );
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
      response = (_) => {'total': 1, 'list': tracks(0, 1)};

      final waiting = sync.sync(source);
      await Future<void>.delayed(const Duration(milliseconds: 130));
      expect(requests, isEmpty);
      await sync.cancelAndWait(source.id);
      await waiting;
      expect((await db.tracks()).single.ref.id, 'old');
      expect(await db.db.query('index_tracks'), isEmpty);
      expect(requests, isEmpty);

      buffering = false;
      await sync.sync(source);
      expect(requests, [(1, 200)]);
      expect((await db.tracks()).single.ref.id, 'track-0');
    },
  );
  test(
    'late prefetched response after cancel cannot commit or restage',
    () async {
      final requestedPageTwo = Completer<void>();
      final releaseResponse = Completer<void>();
      final source = adapter.profile;
      final root = await Directory.systemTemp.createTemp('sylphy-fnos-cancel-');
      final db = AppDb(root);
      final sync = LibrarySync(db, AdapterFactory(vault));
      addTearDown(() async {
        if (!releaseResponse.isCompleted) releaseResponse.complete();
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
      response = (page) async {
        if (page == 2) {
          if (!requestedPageTwo.isCompleted) requestedPageTwo.complete();
          await releaseResponse.future;
        }
        return {
          'total': 201,
          'list': tracks((page - 1) * 200, page == 1 ? 200 : 1),
        };
      };

      final pending = sync.sync(source);
      await requestedPageTwo.future.timeout(const Duration(seconds: 3));
      await sync.cancelAndWait(source.id).timeout(const Duration(seconds: 3));
      await pending;
      releaseResponse.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(requests, [(1, 200), (2, 200)]);
      expect((await db.tracks()).single.ref.id, 'old');
      expect(await db.db.query('index_tracks'), isEmpty);
    },
  );
}
