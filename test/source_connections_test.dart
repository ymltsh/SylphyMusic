import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/services/source_connections.dart';
import 'package:sylphy_music/services/sources.dart';

class ConnectionAdapter extends MusicAdapter {
  ConnectionAdapter(super.profile, this.validate, this.closed);
  final Future<void> Function() validate;
  final void Function() closed;
  @override
  Future<void> validateConnection() => validate();
  @override
  void close() => closed();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class ConnectionFactory extends AdapterFactory {
  ConnectionFactory(this.validate, this.closed) : super(const AuthVault());
  final Future<void> Function() validate;
  final void Function() closed;
  @override
  MusicAdapter create(SourceProfile profile) =>
      ConnectionAdapter(profile, validate, closed);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppDb db;
  late SourceConnections connections;
  var authFails = false, validations = 0, enabledCalls = 0, closed = 0;
  Completer<void>? gate, validating;
  const source = SourceProfile(
    id: 's',
    name: 'S',
    kind: SourceKind.emby,
    url: 'https://example.invalid',
    username: 'u',
  );
  setUp(() async {
    authFails = false;
    validations = 0;
    enabledCalls = 0;
    closed = 0;
    gate = null;
    validating = null;
    root = await Directory.systemTemp.createTemp('sylphy-connections-');
    db = AppDb(root);
    await db.open();
    await db.putSource(source);
    connections = SourceConnections(
      db,
      ConnectionFactory(
        () async {
          validations++;
          if (validating?.isCompleted == false) validating!.complete();
          await gate?.future;
          if (authFails) throw const HttpFailure(401, 'Login expired');
        },
        () {
          closed++;
          if (gate?.isCompleted == false) gate!.complete();
        },
      ),
      onDisabled: (s) async {
        expect((await db.source(s.id))!.enabled, false);
      },
      onEnabled: (s) async {
        enabledCalls++;
        expect((await db.source(s.id))!.enabled, true);
      },
    );
  });
  tearDown(() async {
    await connections.shutdown();
    await db.close();
    await root.delete(recursive: true);
  });

  Future<bool> keep(SourceProfile s, {String? url, String path = ''}) =>
      connections.saveWithCurrentLogin(
        s,
        name: 'Renamed',
        url: url ?? s.url,
        basePath: path,
        maxDepth: -1,
        beforeScopeChange: () async {},
      );

  test(
    'a local edit does not use credentials or require a valid session',
    () async {
      authFails = true; // any attempt to validate would fail
      await db.updateSyncTime(source.id);
      await connections.toggle(source.id);
      final before = (await db.source(source.id))!;
      expect(await keep(source), isFalse);
      final after = (await db.source(source.id))!;
      expect(after.name, 'Renamed');
      expect(after.enabled, isFalse);
      expect(after.lastSync, before.lastSync);
      expect(after.id, before.id);
      expect(validations, 0);
      expect(closed, 0);
    },
  );

  test('keep-login rejects a different destination or stale source', () async {
    await expectLater(
      keep(source, url: 'https://other.invalid'),
      throwsStateError,
    );
    await expectLater(keep(source, url: '${source.url}/new'), throwsStateError);
    await db.putSource(
      const SourceProfile(
        id: 's',
        name: 'Other',
        kind: SourceKind.emby,
        url: 'https://example.invalid',
        username: 'different',
      ),
    );
    await expectLater(keep(source), throwsStateError);
    expect((await db.source('s'))!.name, 'Other');
    expect(validations, 0);
  });

  test('WebDAV scope verifies current login, not password login; failure keeps old scope', () async {
    const dav = SourceProfile(
      id: 'dav',
      name: 'Test',
      kind: SourceKind.webdav,
      url: 'https://dav.invalid',
      username: 'u',
    );
    await db.putSource(dav);
    authFails = true;
    await expectLater(keep(dav, path: 'music'), throwsA(isA<HttpFailure>()));
    expect((await db.source(dav.id))!.webdavBasePath, '');
    expect(closed, 1);
    authFails = false;
    expect(await keep(dav, path: 'music'), isTrue);
    expect((await db.source(dav.id))!.webdavBasePath, 'music');
    expect(validations, 2);
    expect(closed, 2);
  });

  test('disable preserves metadata and personal playlist; failed reauthentication stays disabled', () async {
    const track = Track(
      ref: TrackRef('s', 'one'),
      title: 'One',
      artist: '',
      album: '',
    );
    await db.replaceSourceTracks(source.id, [track]);
    await db.replacePlaylistKeys('favorites', [track.ref.key]);
    await connections.toggle(source.id);
    authFails = true;
    await expectLater(
      connections.toggle(source.id),
      throwsA(isA<HttpFailure>()),
    );
    expect((await db.source(source.id))!.enabled, false);
    expect((await db.tracks()).single.ref, track.ref);
    expect(await db.playlistKeys('favorites'), [track.ref.key]);
    expect(enabledCalls, 0);
    expect(closed, 1);
  });
  test(
    'reenable authenticates once and schedules synchronization after enabling',
    () async {
      await connections.toggle(source.id);
      await connections.toggle(source.id);
      expect(validations, 1);
      expect(enabledCalls, 1);
      expect(closed, 1);
    },
  );
  test(
    'repeated enable clicks share one validation instead of toggling back off',
    () async {
      await connections.toggle(source.id);
      gate = Completer<void>();
      validating = Completer<void>();
      final first = connections.toggle(source.id);
      await validating!.future;
      final second = connections.toggle(source.id);
      gate!.complete();
      await Future.wait([first, second]);
      expect(validations, 1);
      expect(enabledCalls, 1);
      expect((await db.source(source.id))!.enabled, true);
    },
  );
  test(
    'changed connection during validation is not overwritten by old operation',
    () async {
      await connections.toggle(source.id);
      gate = Completer<void>();
      validating = Completer<void>();
      final enable = connections.toggle(source.id);
      final failed = expectLater(enable, throwsStateError);
      await validating!.future;
      await db.putSource(
        const SourceProfile(
          id: 's',
          name: 'Changed',
          kind: SourceKind.emby,
          url: 'https://other.invalid',
          username: 'u',
          enabled: false,
        ),
      );
      gate!.complete();
      await failed;
      expect((await db.source(source.id))!.url, 'https://other.invalid');
      expect((await db.source(source.id))!.enabled, false);
      expect(enabledCalls, 0);
    },
  );
  test(
    'shutdown aborts validation and cannot enable a source afterwards',
    () async {
      await connections.toggle(source.id);
      gate = Completer<void>();
      validating = Completer<void>();
      final failed = expectLater(
        connections.toggle(source.id),
        throwsStateError,
      );
      await validating!.future;
      await connections.shutdown();
      await failed;
      expect((await db.source(source.id))!.enabled, false);
      expect(enabledCalls, 0);
    },
  );
}
