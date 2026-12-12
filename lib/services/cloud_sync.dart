import 'dart:async';
import 'dart:convert';

import 'package:synchronized/synchronized.dart';

import 'package:uuid/uuid.dart';

import '../core/models.dart';
import '../data/app_db.dart';
import 'sources.dart';

class MergeResult {
  const MergeResult(this.keys, {this.conflict = false, this.reason = ''});
  final List<String> keys;
  final bool conflict;
  final String reason;
}

bool listEqualsExact(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool isPrefix(List<String> prefix, List<String> whole) {
  if (prefix.length > whole.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (prefix[i] != whole[i]) return false;
  }
  return true;
}

/// Conservative three-way merge: only append-only concurrent changes are safe.
/// Unlike set-based merges, repeated tracks remain repeated entries.
MergeResult mergePlaylist(
  List<String> base,
  List<String> local,
  List<String> remote,
) {
  if (listEqualsExact(remote, base)) return MergeResult(local);
  if (listEqualsExact(local, base)) return MergeResult(remote);
  if (isPrefix(base, local) && isPrefix(base, remote)) {
    return MergeResult([
      ...base,
      ...remote.skip(base.length),
      ...local.skip(base.length),
    ]);
  }
  if (listEqualsExact(remote, local)) return MergeResult(remote);
  return const MergeResult(
    [],
    conflict: true,
    reason: '两端删除、重排或修改了重叠区域，需要手动决定',
  );
}

class PlaylistSyncService {
  PlaylistSyncService(this.db, this.factory);
  final AppDb db;
  final AdapterFactory factory;
  final Set<String> busy = {};
  final Map<String, Set<MusicAdapter>> _refreshAdapters = {};
  final Map<String, int> _refreshEpochs = {};
  final Map<String, Lock> _sourceLocks = {};
  final Lock _localLock = Lock();
  final Set<Future<void>> _active = {};
  bool _closed = false;

  Lock _sourceLock(String id) => _sourceLocks.putIfAbsent(id, Lock.new);

  Future<T> _track<T>(Future<T> Function() work) {
    if (_closed) return Future<T>.error(StateError('歌单服务已关闭'));
    final task = Future<T>.microtask(work);
    final done = task.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    _active.add(done);
    unawaited(done.whenComplete(() {
      _active.remove(done);
    }));
    return task;
  }

  Future<T> _withSource<T>(String id, Future<T> Function() work) =>
      _track(() => _sourceLock(id).synchronized(() async {
        if (_closed) throw StateError('歌单服务已关闭');
        return await work();
      }));

  Future<T> _withPlaylist<T>(String id, Future<T> Function() work) =>
      _track(() async {
        final playlist = await db.playlist(id);
        final sourceId = playlist?.sourceId;
        final lock = sourceId == null ? _localLock : _sourceLock(sourceId);
        return lock.synchronized(() async {
          if (_closed) throw StateError('歌单服务已关闭');
          final current = await db.playlist(id);
          if (current != null && current.sourceId != sourceId) {
            throw StateError('歌单已变更，请重试');
          }
          return await work();
        });
      });

  Future<void> drainSource(String id) =>
      _sourceLock(id).synchronized(() async {});

  Future<void> removeSourceData(String id) => _track(() =>
      _sourceLock(id).synchronized(() =>
          _localLock.synchronized(() => db.removeSourceData(id))));

  Future<void> shutdown() async {
    _closed = true;
    for (final id in _refreshAdapters.keys.toList()) {
      cancelRefresh(id);
    }
    await Future.wait(_active.toList());
  }

  void cancelRefresh(String sourceId) {
    _refreshEpochs[sourceId] = (_refreshEpochs[sourceId] ?? 0) + 1;
    for (final adapter
        in _refreshAdapters.remove(sourceId) ?? <MusicAdapter>{}) {
      adapter.close();
    }
  }

  Future<bool> _refreshValid(SourceProfile source, int epoch) async {
    if (_closed || (_refreshEpochs[source.id] ?? 0) != epoch) return false;
    final current = await db.source(source.id);
    return !_closed &&
        (_refreshEpochs[source.id] ?? 0) == epoch &&
        current != null &&
        current.enabled &&
        current.kind == source.kind &&
        current.url == source.url &&
        current.username == source.username &&
        current.remoteUserId == source.remoteUserId;
  }

  static String cloudFavoriteId(String sourceId) => 'cloud-favorites:$sourceId';

  // Server favorites are distinct from playlists. Keep a source-scoped local
  // mirror so server favorites never overwrite cross-source local favorites.
  Future<void> refreshStarredForSource(SourceProfile source) {
    final epoch = _refreshEpochs[source.id] ?? 0;
    return _withSource(source.id, () => _refreshStarredForSource(source, epoch));
  }

  Future<void> _refreshStarredForSource(SourceProfile source, int epoch) async {
    if (!source.enabled || !source.kind.cloudFavorites) return;
    if (!await _refreshValid(source, epoch)) return;
    final adapter = factory.create(source);
    (_refreshAdapters[source.id] ??= {}).add(adapter);
    try {
      final ids = await adapter.fetchStarredIds();
      if (!await _refreshValid(source, epoch)) return;
      await db.savePlaylistSnapshot(
        PlaylistModel(
          id: cloudFavoriteId(source.id),
          name: '${source.name} · 云端收藏',
          kind: PlaylistKind.favorites,
          sourceId: source.id,
        ),
        ids.map((id) => TrackRef(source.id, id).key).toList(),
      );
    } finally {
      _refreshAdapters[source.id]?.remove(adapter);
      if (_refreshAdapters[source.id]?.isEmpty == true) {
        _refreshAdapters.remove(source.id);
      }
      adapter.close();
    }
  }

  Future<void> refreshCloudForSource(SourceProfile source) {
    final epoch = _refreshEpochs[source.id] ?? 0;
    return _track(() => _refreshCloudForSource(source, epoch));
  }

  Future<void> _refreshCloudForSource(SourceProfile source, int epoch) async {
    if (!source.enabled || !source.kind.cloudPlaylists) return;
    if (!await _refreshValid(source, epoch)) return;
    final adapter = factory.create(source);
    (_refreshAdapters[source.id] ??= {}).add(adapter);
    try {
      final remote = await adapter.fetchPlaylists();
      if (!await _refreshValid(source, epoch)) return;
      for (final meta in remote) {
        if (!await _refreshValid(source, epoch)) return;
        // Release the source lock between remote playlists so a full refresh
        // does not keep every user edit waiting behind the whole collection.
        await _sourceLock(source.id).synchronized(() async {
          if (!await _refreshValid(source, epoch)) return;
          final existing = await db.cloudPlaylistByRemote(source.id, meta.id);
          if (existing != null && await db.hasPlaylistSyncIntent(existing.id)) {
            return;
          }
          final detail = await adapter.fetchPlaylist(meta.id);
          if (!await _refreshValid(source, epoch)) return;
          if (existing == null) {
            final model = PlaylistModel(
              id: const Uuid().v4(),
              name: detail.name,
              kind: PlaylistKind.cloud,
              sourceId: source.id,
              remoteId: meta.id,
              base: detail.tracks,
              status: detail.readonly ? SyncStatus.readonly : SyncStatus.synced,
            );
            await db.savePlaylistSnapshot(model, detail.tracks);
          } else if ((existing.status == SyncStatus.synced ||
                  existing.status == SyncStatus.readonly) &&
              existing.name ==
                  (existing.baseName.isEmpty ? existing.name : existing.baseName) &&
              listEqualsExact(
                await db.playlistKeys(existing.id),
                existing.base,
              )) {
            await db.savePlaylistSnapshot(
              existing.copyWith(
                name: detail.name,
                baseName: detail.name,
                base: detail.tracks,
                status: detail.readonly ? SyncStatus.readonly : SyncStatus.synced,
              ),
              detail.tracks,
            );
          } else if (detail.readonly &&
              existing.status != SyncStatus.conflict &&
              existing.status != SyncStatus.syncing) {
            await db.putPlaylist(
              existing.copyWith(
                status: SyncStatus.readonly,
                message: '服务器歌单只读，本地编辑已保留',
              ),
            );
          }
        });
      }
    } finally {
      _refreshAdapters[source.id]?.remove(adapter);
      if (_refreshAdapters[source.id]?.isEmpty == true) {
        _refreshAdapters.remove(source.id);
      }
      adapter.close();
    }
  }

  Future<void> toggleFavorite(TrackRef ref, {required bool cloud}) {
    if (!cloud) {
      return _track(() => _localLock.synchronized(() => db.toggleLocalFavorite(ref)));
    }
    return _withSource(ref.sourceId, () async {
      final source = await db.source(ref.sourceId);
      if (source == null || !source.enabled || !source.kind.cloudFavorites) {
        throw StateError('音乐源已停用，无法修改云端收藏');
      }
      final epoch = _refreshEpochs[source.id] ?? 0;
      final id = cloudFavoriteId(source.id);
      final keys = await db.playlistKeys(id);
      final starred = !keys.contains(ref.key);
      if (!await _refreshValid(source, epoch)) {
        throw StateError('音乐源已停用或变更');
      }
      final adapter = factory.create(source);
      try {
        await adapter.setStarred(ref.id, starred);
      } finally {
        adapter.close();
      }
      if (starred) {
        keys.add(ref.key);
      } else {
        keys.removeWhere((key) => key == ref.key);
      }
      await db.savePlaylistSnapshot(
        PlaylistModel(
          id: id,
          name: '${source.name} · 云端收藏',
          kind: PlaylistKind.favorites,
          sourceId: source.id,
        ),
        keys,
      );
    });
  }

  Future<void> editLocal(String playlistId, List<String> trackKeys) =>
      _withPlaylist(playlistId, () => _editLocal(playlistId, trackKeys));

  Future<void> _editLocal(String playlistId, List<String> trackKeys) async {
    if (busy.contains(playlistId)) throw StateError('歌单正在同步，请稍后再编辑');
    final p = await db.playlist(playlistId);
    if (p == null) throw StateError('歌单不存在');
    if (p.kind == PlaylistKind.cloud) {
      for (final key in trackKeys) {
        if (TrackRef.parse(key).sourceId != p.sourceId) {
          throw StateError('云歌单仅允许添加绑定来源的歌曲');
        }
      }
      if (p.status == SyncStatus.readonly) throw StateError('服务器只读；请先复制为本地歌单');
    }
    await db.savePlaylistSnapshot(
      p.kind == PlaylistKind.cloud
          ? p.copyWith(
              status: p.status == SyncStatus.conflict
                  ? SyncStatus.conflict
                  : SyncStatus.pending,
              message: '',
            )
          : p,
      trackKeys,
    );
  }

  Future<void> removeEntry(String playlistId, String entryId) =>
      _withPlaylist(playlistId, () => _removeEntry(playlistId, entryId));

  Future<void> _removeEntry(String playlistId, String entryId) async {
    if (busy.contains(playlistId)) throw StateError('歌单正在同步，请稍后再编辑');
    final playlist = await db.playlist(playlistId);
    if (playlist == null) throw StateError('歌单不存在');
    if (playlist.kind == PlaylistKind.cloud) {
      final source = await db.source(playlist.sourceId!);
      if (playlist.status == SyncStatus.readonly ||
          source == null ||
          !source.kind.cloudPlaylistWritable) {
        throw StateError('服务器只读；请先复制为本地歌单');
      }
    }
    if (playlist.kind == PlaylistKind.favorites && playlist.sourceId != null) {
      final entries = await db.playlistEntries(playlist.id);
      final key = entries.where((entry) => entry.id == entryId).firstOrNull?.key;
      if (key == null) return;
      final source = await db.source(playlist.sourceId!);
      if (source == null || !source.enabled) {
        throw StateError('音乐源已停用，无法修改云端收藏');
      }
      final epoch = _refreshEpochs[source.id] ?? 0;
      if (!await _refreshValid(source, epoch)) {
        throw StateError('音乐源已停用或变更');
      }
      final adapter = factory.create(source);
      try {
        await adapter.setStarred(TrackRef.parse(key).id, false);
      } finally {
        adapter.close();
      }
    }
    await db.removePlaylistEntry(playlist, entryId);
  }

  Future<void> renameLocal(String id, String name) =>
      _withPlaylist(id, () => _renameLocal(id, name));

  Future<void> _renameLocal(String id, String name) async {
    if (busy.contains(id)) throw StateError('歌单正在同步，请稍后再编辑');
    final playlist = await db.playlist(id);
    if (playlist == null ||
        name.trim().isEmpty ||
        playlist.kind == PlaylistKind.favorites) {
      return;
    }
    if (playlist.status == SyncStatus.readonly) throw StateError('服务器歌单只读');
    await db.putPlaylist(
      playlist.copyWith(
        name: name.trim(),
        baseName: playlist.baseName.isEmpty ? playlist.name : playlist.baseName,
        status: playlist.kind == PlaylistKind.cloud
            ? (playlist.status == SyncStatus.conflict
                ? SyncStatus.conflict
                : SyncStatus.pending)
            : SyncStatus.synced,
      ),
    );
  }

  Future<PlaylistModel> newLocal(
    String name, {
    List<String> keys = const [],
  }) => _track(() => _localLock.synchronized(() => _newLocal(name, keys)));

  Future<PlaylistModel> _newLocal(String name, List<String> keys) async {
    final p = PlaylistModel(
      id: const Uuid().v4(),
      name: name,
      kind: PlaylistKind.local,
    );
    await db.savePlaylistSnapshot(p, keys);
    return p;
  }

  Future<PlaylistModel> createCloud(
    SourceProfile source,
    String name, {
    List<String> keys = const [],
  }) => _withSource(source.id, () => _createCloud(source, name, keys: keys));

  Future<PlaylistModel> _createCloud(
    SourceProfile source,
    String name, {
    required List<String> keys,
  }) async {
    if (!source.kind.cloudPlaylists) throw UnsupportedError('此来源使用本地歌单');
    final epoch = _refreshEpochs[source.id] ?? 0;
    if (!await _refreshValid(source, epoch)) throw StateError('音乐源已停用或变更');
    final selected = keys
        .where((k) => TrackRef.parse(k).sourceId == source.id)
        .toList();
    final adapter = factory.create(source);
    try {
      final remote = await adapter.createPlaylist(name); // online-only creation
      final p = PlaylistModel(
        id: const Uuid().v4(),
        name: name,
        kind: PlaylistKind.cloud,
        sourceId: source.id,
        remoteId: remote.id,
        base: const [],
        status: SyncStatus.pending,
      );
      await db.savePlaylistSnapshot(p, selected);
      if (selected.isNotEmpty && await _refreshValid(source, epoch)) {
        await _syncOne(p.id);
      }
      return p;
    } finally {
      adapter.close();
    }
  }

  Future<PlaylistModel> copyToLocal(PlaylistModel source, String name) =>
      _track(() async => newLocal(name, keys: await db.playlistKeys(source.id)));

  Future<PlaylistModel> copyToCloud(
    PlaylistModel from,
    SourceProfile to,
    String name,
  ) => _track(() async =>
      createCloud(to, name, keys: await db.playlistKeys(from.id)));

  Future<void> syncOne(String id) =>
      _withPlaylist(id, () => _syncOne(id));

  Future<void> _syncOne(String id) async {
    if (!busy.add(id)) return;
    try {
      var p = await db.playlist(id);
      if (p?.status == SyncStatus.conflict) return;
      if (p == null ||
          p.kind != PlaylistKind.cloud ||
          p.remoteId == null ||
          p.sourceId == null) {
        return;
      }
      final source = await db.source(p.sourceId!);
      if (source == null || !source.enabled) return;
      final epoch = _refreshEpochs[source.id] ?? 0;
      if (!await _refreshValid(source, epoch)) return;
      final adapter = factory.create(source);
      try {
        final local = await db.playlistKeys(p.id);
        final remote = await adapter.fetchPlaylist(p.remoteId!);
        final intents = await db.db.query(
          'sync_intents',
          where: 'playlist_id=?',
          whereArgs: [id],
        );
        if (intents.isNotEmpty) {
          final intent = intents.first;
          final desired = List<String>.from(
            jsonDecode(intent['desired_json'] as String) as List,
          );
          final before = List<String>.from(
            jsonDecode(intent['before_json'] as String) as List,
          );
          final priorLocal = List<String>.from(
            jsonDecode(intent['local_json'] as String) as List,
          );
          // Legacy builds could commit the baseline before deleting the intent.
          final committed = listEqualsExact(p.base, desired) &&
              p.baseName == intent['desired_name'];
          final nameUnchanged = p.name == intent['desired_name'] ||
              p.name == p.baseName;
          if (!committed &&
              listEqualsExact(remote.tracks, desired) &&
              remote.name == intent['desired_name'] &&
              (listEqualsExact(local, priorLocal) ||
                  listEqualsExact(local, desired)) &&
              nameUnchanged) {
            await db.commitPlaylistSync(
              p.copyWith(
                name: remote.name,
                baseName: remote.name,
                base: desired,
                status: SyncStatus.synced,
                message: '',
              ),
              desired,
            );
            return;
          }
          if (!committed && (!listEqualsExact(remote.tracks, before) ||
              remote.name != intent['before_name'])) {
            await db.putPlaylist(
              p.copyWith(
                status: SyncStatus.conflict,
                message: '上次写入尚未确认且远端已改变，保留本地修改并暂停写入',
              ),
            );
            return;
          }
          await db.db.delete(
            'sync_intents',
            where: 'playlist_id=?',
            whereArgs: [id],
          );
        }
        if (remote.readonly) {
          await db.putPlaylist(
            p.copyWith(
              status: SyncStatus.readonly,
              message: '服务器歌单只读，待同步编辑仍留在本机',
            ),
          );
          return;
        }
        final result = mergePlaylist(p.base, local, remote.tracks);
        final baseName = p.baseName.isEmpty ? p.name : p.baseName;
        final renamedHere = p.name != baseName;
        if (renamedHere && remote.name != baseName && remote.name != p.name) {
          await db.putPlaylist(
            p.copyWith(
              status: SyncStatus.conflict,
              message: '两端修改了歌单名称，请选择要保留的版本',
            ),
          );
          return;
        }
        final desiredName = renamedHere ? p.name : remote.name;
        if (result.conflict) {
          await db.putPlaylist(
            p.copyWith(status: SyncStatus.conflict, message: result.reason),
          );
          return;
        }
        if (!await _refreshValid(source, epoch)) return;
        await db.beginPlaylistSync(p, {
          'playlist_id': id,
          'before_json': jsonEncode(remote.tracks),
          'local_json': jsonEncode(local),
          'desired_json': jsonEncode(result.keys),
          'before_name': remote.name,
          'desired_name': desiredName,
        });
        if (desiredName != remote.name) {
          if (!await _refreshValid(source, epoch)) return;
          await adapter.renamePlaylist(remote.id, desiredName);
        }
        if (!listEqualsExact(result.keys, remote.tracks)) {
          if (!await _refreshValid(source, epoch)) return;
          await adapter.mutatePlaylist(remote, result.keys);
        }
        final verified = await adapter.fetchPlaylist(remote.id);
        if (!listEqualsExact(verified.tracks, result.keys) ||
            verified.name != desiredName) {
          throw StateError('云端回读与提交结果不一致，已保留本地修改');
        }
        await db.commitPlaylistSync(
          p.copyWith(
            name: desiredName,
            baseName: desiredName,
            base: result.keys,
            status: SyncStatus.synced,
            message: '',
          ),
          result.keys,
        );
      } finally {
        adapter.close();
      }
    } catch (e) {
      final p = await db.playlist(id);
      if (p != null) {
        await db.putPlaylist(
          p.copyWith(status: SyncStatus.failed, message: e.toString()),
        );
      }
    } finally {
      busy.remove(id);
    }
  }

  Future<void> syncAll({bool Function()? isCancelled}) =>
      _track(() => _syncAll(isCancelled));

  Future<void> _syncAll(bool Function()? isCancelled) async {
    if (_closed) return;
    final intents = await db.playlistSyncIntentIds();
    for (final p in await db.playlists()) {
      if (_closed || isCancelled?.call() == true) break;
      if (p.kind == PlaylistKind.cloud &&
          p.status != SyncStatus.conflict &&
          (p.status == SyncStatus.pending ||
              p.status == SyncStatus.failed ||
              p.status == SyncStatus.syncing ||
              intents.contains(p.id))) {
        await _withPlaylist(p.id, () async {
          if (isCancelled?.call() != true) await _syncOne(p.id);
        });
      }
    }
  }

  Future<void> resolveConflict(String id, {required bool useLocal}) =>
      _withPlaylist(id, () => _resolveConflict(id, useLocal: useLocal));

  Future<void> _resolveConflict(String id, {required bool useLocal}) async {
    final p = await db.playlist(id);
    if (p == null || p.status != SyncStatus.conflict) return;
    if (!useLocal) {
      final source = await db.source(p.sourceId!);
      if (source == null || !source.enabled) return;
      final epoch = _refreshEpochs[source.id] ?? 0;
      if (!await _refreshValid(source, epoch)) return;
      final adapter = factory.create(source);
      try {
        final remote = await adapter.fetchPlaylist(p.remoteId!);
        // Preserve changes as a separate local draft before choosing server.
        await newLocal('${p.name} · 冲突草稿', keys: await db.playlistKeys(p.id));
        await db.commitPlaylistSync(
          p.copyWith(
            name: remote.name,
            baseName: remote.name,
            base: remote.tracks,
            status: SyncStatus.synced,
            message: '',
          ),
          remote.tracks,
        );
      } finally {
        adapter.close();
      }
    } else {
      // An overwrite after conflict must be explicit; preserving cloud changes as
      // a local draft first avoids silent loss. Underlying API is not atomic.
      final source = await db.source(p.sourceId!);
      if (source == null || !source.enabled) return;
      final epoch = _refreshEpochs[source.id] ?? 0;
      if (!await _refreshValid(source, epoch)) return;
      final adapter = factory.create(source);
      try {
        final remote = await adapter.fetchPlaylist(p.remoteId!);
        await newLocal('${p.name} · 服务器冲突备份', keys: remote.tracks);
        await db.commitPlaylistSync(
          p.copyWith(
            base: remote.tracks,
            baseName: remote.name,
            status: SyncStatus.pending,
            message: '用户明确选择本地版本',
          ),
          await db.playlistKeys(p.id),
        );
      } finally {
        adapter.close();
      }
      await _syncOne(id);
    }
  }

  Future<void> deleteLocal(String id) =>
      _withPlaylist(id, () => db.removePlaylist(id));

  Future<void> deleteRemoteOnline(PlaylistModel p) =>
      _withPlaylist(p.id, () => _deleteRemoteOnline(p.id));

  Future<void> _deleteRemoteOnline(String id) async {
    final p = await db.playlist(id);
    if (p == null) return;
    if (p.kind != PlaylistKind.cloud || p.remoteId == null) {
      throw StateError('不是已创建的云歌单');
    }
    final source = await db.source(p.sourceId!);
    if (source == null || !source.enabled) throw StateError('来源不存在或已停用');
    final epoch = _refreshEpochs[source.id] ?? 0;
    if (!await _refreshValid(source, epoch)) throw StateError('音乐源已停用或变更');
    final adapter = factory.create(source);
    try {
      await adapter.deletePlaylist(p.remoteId!);
      await db.removePlaylist(p.id);
    } finally {
      adapter.close();
    }
  }
}
