import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/data/library_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppDb db;
  late LibraryCatalog catalog;
  SourceProfile source(String id, {bool enabled = true}) => SourceProfile(
    id: id,
    name: id,
    kind: SourceKind.emby,
    url: 'https://example.invalid',
    username: id,
    enabled: enabled,
  );
  Track track(String sourceId, String id, {String? title}) => Track(
    ref: TrackRef(sourceId, id),
    title: title ?? id,
    artist: 'Artist',
    album: 'Album',
    year: 2020,
    durationMs: 1000,
  );
  setUp(() async {
    root = await Directory.systemTemp.createTemp('sylphy-catalog-');
    db = AppDb(root);
    await db.open();
    catalog = LibraryCatalog(db);
    await db.putSource(source('a'));
    await db.putSource(source('b'));
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test(
    'v27 upgrade adds catalog indexes without changing saved results',
    () async {
      const indexNames = [
        'idx_catalog_visible_title',
        'idx_catalog_visible_artist',
        'idx_catalog_visible_album',
      ];
      await db.replaceSourceTracks('a', [
        track('a', 'one', title: 'same'),
        track('a', 'two', title: 'SAME'),
        track('a', 'hidden'),
        track('a', 'blocked'),
      ]);
      await db.replaceSourceTracks('b', [track('b', 'remote')]);
      await db.putSource(source('b', enabled: false));
      await db.db.update(
        'tracks',
        {'missing': 1},
        where: 'source_id=? AND id=?',
        whereArgs: ['a', 'hidden'],
      );
      await db.setBlocked(const TrackRef('a', 'blocked'), true);
      await db.db.insert('settings', {
        'key': 'migration-fixture',
        'value': 'keep',
      });

      Future<Set<String>> currentIndexes() async => {
        for (final row in await db.db.rawQuery("PRAGMA index_list('tracks')"))
          row['name'] as String,
      };
      expect(await currentIndexes(), containsAll(indexNames));
      for (final name in indexNames) {
        await db.db.execute('DROP INDEX $name');
      }
      await db.db.execute('PRAGMA user_version=27');
      final before = await catalog.queue(const CatalogQuery());
      expect(before, [const TrackRef('a', 'one'), const TrackRef('a', 'two')]);

      await db.close();
      db = AppDb(root);
      await db.open();
      catalog = LibraryCatalog(db);
      expect(
        (await db.db.rawQuery('PRAGMA user_version')).single.values.single,
        28,
      );
      expect(await currentIndexes(), containsAll(indexNames));
      expect(await catalog.queue(const CatalogQuery()), before);
      expect((await db.db.query('tracks')).length, 5);
      expect((await db.db.query('blacklist')).length, 1);
      expect(
        (await db.db.query(
          'settings',
          where: 'key=?',
          whereArgs: ['migration-fixture'],
        )).single['value'],
        'keep',
      );
      for (final view in [1, 2]) {
        final query = CatalogQuery(view: view);
        final page = await catalog.page(query);
        expect(page.total, 1);
        expect(page.rows.single.count, 2);
        expect(
          await catalog.queue(
            query.songsIn(view == 1 ? 'album' : 'artist', page.rows.single.key),
          ),
          before,
        );
      }
    },
  );

  test(
    'paging and queue identities preserve the same deterministic order',
    () async {
      await db.replaceSourceTracks(
        'a',
        List.generate(
          205,
          (i) => track('a', 'id${i.toString().padLeft(3, '0')}'),
        ),
      );
      final first = await catalog.page(const CatalogQuery());
      final second = await catalog.page(const CatalogQuery(), offset: 100);
      final last = await catalog.page(const CatalogQuery(), offset: 200);
      expect(first.total, 205);
      expect(first.rows.length, 100);
      expect(second.rows.first.track.ref.id, 'id100');
      expect(last.rows.length, 5);
      expect(
        (await catalog.queue(const CatalogQuery())).map((r) => r.id),
        [
          ...first.rows,
          ...second.rows,
          ...last.rows,
        ].map((row) => row.track.ref.id),
      );
      final reverse = await catalog.page(const CatalogQuery(descending: true));
      expect(reverse.rows.first.track.ref.id, 'id204');
    },
  );

  test(
    'groups combine sources and drill down without replacing song identities',
    () async {
      await db.replaceSourceTracks('a', [track('a', 'one')]);
      await db.replaceSourceTracks('b', [track('b', 'one')]);
      for (final view in [1, 2]) {
        final query = CatalogQuery(view: view, sort: 'duration');
        final groups = await catalog.page(query);
        expect(groups.total, 1);
        expect(groups.rows.single.count, 2);
        expect(groups.rows.single.sources, 2);
        final songs = await catalog.page(
          query.songsIn(view == 1 ? 'album' : 'artist', groups.rows.single.key),
        );
        expect(songs.total, 2);
        expect(songs.rows.map((row) => row.track.ref.sourceId).toSet(), {
          'a',
          'b',
        });
      }
    },
  );

  test(
    'group play-all uses every matching song and preserves filters',
    () async {
      await db.replaceSourceTracks('a', [
        track('a', 'one', title: 'keep one'),
        track('a', 'two', title: 'keep two'),
        track('a', 'blocked', title: 'keep blocked'),
        track('a', 'other'),
      ]);
      await db.replaceSourceTracks('b', [
        track('b', 'outside', title: 'keep outside'),
      ]);
      await db.setBlocked(const TrackRef('a', 'blocked'), true);
      for (final view in [1, 2]) {
        for (final sort in ['name', 'duration', 'year']) {
          final query = CatalogQuery(
            view: view,
            sourceId: 'a',
            search: 'keep',
            sort: sort,
            descending: true,
          );
          final groups = await catalog.page(query);
          expect(groups.total, 1);
          final songs = query.songs;
          expect(songs.view, 0);
          expect(songs.sort, sort);
          expect(songs.descending, isTrue);
          final refs = await catalog.queue(songs);
          expect(refs.toSet(), {
            const TrackRef('a', 'one'),
            const TrackRef('a', 'two'),
          });
          final narrowed = query.songsIn(
            view == 1 ? 'album' : 'artist',
            groups.rows.single.key,
          );
          expect((await catalog.queue(narrowed.songs)).toSet(), refs.toSet());
        }
        expect(
          await catalog.queue(
            CatalogQuery(view: view, sourceId: 'missing').songs,
          ),
          isEmpty,
        );
      }
    },
  );

  test('source, literal search and blacklist filters apply before paging and grouping', () async {
    final special = track('a', 'quote"\\id', title: '100%_music');
    await db.replaceSourceTracks('a', [special, track('a', 'other')]);
    await db.replaceSourceTracks('b', [track('b', 'hidden')]);
    await db.putSource(source('b', enabled: false));
    expect((await catalog.page(const CatalogQuery(search: '%_'))).total, 1);
    await db.setBlocked(special.ref, true);
    expect((await catalog.page(const CatalogQuery(search: '%_'))).total, 0);
    expect(
      (await catalog.page(const CatalogQuery(blocked: true)))
          .rows
          .single
          .track
          .ref,
      special.ref,
    );
    expect((await catalog.page(const CatalogQuery(sourceId: 'b'))).total, 0);
    await db.setBlocked(const TrackRef('b', 'hidden'), true);
    expect((await catalog.page(const CatalogQuery(blocked: true))).total, 2);
    expect(
      (await catalog.page(const CatalogQuery(view: 1))).rows.single.count,
      1,
    );
  });
}
