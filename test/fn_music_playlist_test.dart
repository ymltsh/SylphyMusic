import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/services/sources.dart';

import 'media_proxy_test.dart' show NetworkTestBinding;

class _RotatingVault extends AuthVault {
  int reads = 0;

  @override
  Future<String?> read(String id, String name) async {
    expect((id, name), ('s', 'token'));
    return 'fixture-token-${++reads}';
  }
}

void main() {
  NetworkTestBinding();
  const listPath = '/music/api/v1/playlist/list';
  const detailPath = '/music/api/v1/track/playlist-detail/list';
  late HttpServer server;
  late FnMusicAdapter adapter;
  late _RotatingVault vault;
  late List<
    ({String path, String? size, int page, String? guid, String? cookie})
  >
  requests;
  late Map<String, Object?> Function(int page) response;

  List<Map<String, String>> entries(int start, int count) => [
    for (var i = start; i < start + count; i++)
      {'guid': 'entry-$i', 'name': '歌单 $i'},
  ];

  setUp(() async {
    requests = [];
    vault = _RotatingVault();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final q = request.uri.queryParameters;
      final page = int.tryParse(q['page'] ?? '') ?? -1;
      requests.add((
        path: request.uri.path,
        size: q['size'],
        page: page,
        guid: q['playlistGUID'],
        cookie: request.headers.value(HttpHeaders.cookieHeader),
      ));
      // Deliberately omit charset and send UTF-8 bytes.
      request.response.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json',
      );
      request.response.add(utf8.encode(jsonEncode(response(page))));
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

  Map<String, Object?> ok(Object? data) => {'code': 0, 'data': data};

  test(
    'ordered playlist list uses fixed 200 stride and one token per read',
    () async {
      response = (page) => ok({
        'total': '201',
        'list': page == 1 ? entries(0, 200) : entries(200, 1),
      });
      final result = await adapter.fetchPlaylists();
      expect(
        result.map((value) => value.id),
        List.generate(201, (i) => 'entry-$i'),
      );
      expect(result.every((value) => value.readonly), isTrue);
      expect(result.last.name, '歌单 200');
      expect(vault.reads, 1);
      expect(requests, [
        (
          path: listPath,
          size: '200',
          page: 1,
          guid: null,
          cookie: 'music-token=fixture-token-1',
        ),
        (
          path: listPath,
          size: '200',
          page: 2,
          guid: null,
          cookie: 'music-token=fixture-token-1',
        ),
      ]);

      response = (_) => ok({'total': 0, 'list': []});
      expect(await adapter.fetchPlaylists(), isEmpty);
      expect(
        vault.reads,
        2,
        reason: 'a new read must not reuse the prior token',
      );
      expect(requests.last.cookie, 'music-token=fixture-token-2');
    },
  );

  test(
    'playlist header endpoint may return one complete unpaged list',
    () async {
      response = (_) => ok({'total': 201, 'list': entries(0, 201)});
      final playlists = await adapter.fetchPlaylists();
      expect(playlists, hasLength(201));
      expect(requests.map((r) => (r.page, r.size)), [(1, '200')]);
    },
  );

  test(
    'detail preserves a repeated song across the page boundary and its order',
    () async {
      response = (page) => ok({
        'total': 202,
        'list': page == 1 ? entries(0, 200) : entries(199, 2),
      });
      final playlist = await adapter.fetchPlaylist('detail-1');
      expect(playlist.id, 'detail-1');
      expect(playlist.readonly, isTrue);
      expect(playlist.tracks, [
        for (var i = 0; i < 200; i++) TrackRef('s', 'entry-$i').key,
        TrackRef('s', 'entry-199').key,
        TrackRef('s', 'entry-200').key,
      ]);
      expect(vault.reads, 1);
      expect(requests, [
        (
          path: detailPath,
          size: '200',
          page: 1,
          guid: 'detail-1',
          cookie: 'music-token=fixture-token-1',
        ),
        (
          path: detailPath,
          size: '200',
          page: 2,
          guid: 'detail-1',
          cookie: 'music-token=fixture-token-1',
        ),
      ]);

      response = (_) => ok({'total': 0, 'list': []});
      expect((await adapter.fetchPlaylist('empty')).tracks, isEmpty);
      expect(vault.reads, 2);
      expect(requests.last.cookie, 'music-token=fixture-token-2');
    },
  );

  test('repeated playlist identity on the next list page fails', () async {
    response = (page) => ok({
      'total': 201,
      'list': page == 1 ? entries(0, 200) : entries(199, 1),
    });
    await expectLater(adapter.fetchPlaylists(), throwsStateError);
    expect(requests.map((r) => r.page), [1, 2]);
  });

  for (final detail in [false, true]) {
    final label = detail ? 'detail' : 'list';
    Future<Object> read() =>
        detail ? adapter.fetchPlaylist('detail-1') : adapter.fetchPlaylists();

    test(
      '$label rejects total drift instead of returning a partial result',
      () async {
        response = (page) => ok({
          'total': page == 1 ? 202 : 201,
          'list': page == 1 ? entries(0, 200) : entries(200, 1),
        });
        await expectLater(read(), throwsStateError);
        expect(requests.map((r) => r.page), [1, 2]);
      },
    );

    test(
      '$label rejects short nonterminal pages without changing stride',
      () async {
        response = (_) => ok({'total': 201, 'list': entries(0, 199)});
        await expectLater(read(), throwsStateError);
        expect(requests.map((r) => (r.page, r.size)), [(1, '200')]);
      },
    );

    test('$label rejects malformed list shape and records', () async {
      for (final data in [
        {'total': 0},
        {'total': 0, 'list': {}},
        {
          'total': 2,
          'list': [...entries(0, 1), 42],
        },
        {
          'total': 1,
          'list': [
            {'guid': ''},
          ],
        },
        {'total': 'not-a-total', 'list': []},
        {'total': 1, 'list': entries(0, 2)},
        {'total': detail ? 201 : 202, 'list': entries(0, 201)},
      ]) {
        final count = requests.length;
        response = (_) => ok(data);
        await expectLater(read(), throwsStateError);
        expect(requests.length, count + 1);
      }
    });

    test('$label rejects an advertised total above the page cap', () async {
      response = (page) => ok({
        'total': 200 * 10000 + 1,
        'list': page == 1 ? entries(0, 200) : [],
      });
      await expectLater(read(), throwsStateError);
      expect(requests.map((r) => r.page), [1]);
    });

    test(
      '$label does not publish a partial result after auth failure',
      () async {
        response = (page) => page == 1
            ? ok({'total': 201, 'list': entries(0, 200)})
            : {'code': 99999};
        await expectLater(
          read(),
          throwsA(
            isA<HttpFailure>().having((error) => error.status, 'status', 401),
          ),
        );
        expect(requests.map((r) => r.page), [1, 2]);
        expect(vault.reads, 1);
      },
    );
  }
}
