import 'package:synchronized/synchronized.dart';

import '../core/models.dart';
import '../data/app_db.dart';
import '../data/library_catalog.dart';
import '../services/cloud_sync.dart';
import '../services/playback.dart';
import 'plugin_host.dart';
import 'plugin_portable_ref.dart';

/// Stable JSON projection over existing application services. No player
/// internals, paths, raw remote metadata, credentials or database handles.
class PluginMusicApi {
  PluginMusicApi({
    required this.db,
    required this.catalog,
    required this.playback,
    required this.cloud,
    required this.reload,
    required this.playlists,
  });

  final AppDb db;
  final LibraryCatalog catalog;
  final PlaybackCoordinator playback;
  final PlaylistSyncService cloud;
  final Future<void> Function() reload;
  final List<PlaylistModel> Function() playlists;
  final _writes = Lock();

  void register(PluginHost host) {
    host.register('library.search', _search, permission: 'library.read');
    host.register('library.groups', _groups, permission: 'library.read');
    host.register('library.get', _getTrack, permission: 'library.read');
    host.register('library.getTracks', _getTracks, permission: 'library.read',
        timeout: const Duration(seconds: 20));
    host.register('library.exportRef', _exportRef, permission: 'library.read');
    host.register('library.resolveRef', _resolveRef, permission: 'library.read');
    host.register('player.state', _state, permission: 'player.read');
    host.register('player.queue', _queue, permission: 'player.read');
    host.register('playlists.list', _playlists, permission: 'playlists.read');
    host.register('playlists.entries', _entries, permission: 'playlists.read');
    void control(String name, Future<Object?> Function(PluginCall, JsonObject) fn) {
      host.register(name, (call, args) => _writes.synchronized(() async {
        call.checkActive();
        final result = await fn(call, args);
        call.checkActive();
        return result;
      }), permission: 'player.control', timeout: const Duration(seconds: 20));
    }
    control('player.play', (call, args) async { await playback.play(); return true; });
    control('player.pause', (call, args) async { await playback.pause(); return true; });
    control('player.next', (call, args) async { await playback.next(); return true; });
    control('player.previous', (call, args) async { await playback.previous(); return true; });
    control('player.seek', (call, args) async {
      final value = _integer(args['positionMs'], 0, playback.duration.inMilliseconds < 0
          ? 0 : playback.duration.inMilliseconds);
      await playback.seek(Duration(milliseconds: value));
      return true;
    });
    control('player.volume', (call, args) async {
      final value = args['value'];
      if (value is! num || !value.isFinite || value < 0 || value > 100) {
        throw const PluginException('invalid_argument');
      }
      await playback.setVolume(value.toDouble());
      return true;
    });
    control('player.speed', (call, args) async {
      final value = args['value'];
      if (value is! num || !value.isFinite || value < 0.5 || value > 2) {
        throw const PluginException('invalid_argument');
      }
      await playback.setSpeed(value.toDouble());
      return true;
    });
    control('player.jumpTo', (call, args) async {
      final index = _integer(args['index'], 0, playback.snapshot.tracks.length - 1);
      await playback.jumpTo(index);
      return true;
    });
    control('player.removeAt', (call, args) async {
      final index = _integer(args['index'], 0, playback.snapshot.tracks.length - 1);
      await playback.removeAt(index);
      return true;
    });
    control('player.clearQueue', (call, args) async {
      await playback.clearQueue();
      return true;
    });
    control('player.mode', (call, args) async {
      final mode = PlaybackMode.values.where((item) => item.name == args['mode']).firstOrNull;
      if (mode == null) throw const PluginException('invalid_argument');
      await playback.setPlaybackMode(mode);
      return true;
    });
    control('player.setQueue', (call, args) async {
      final refs = await _checkedTracks(call, args['tracks'], playable: true);
      final start = _integer(args['start'] ?? 0, 0, refs.length - 1);
      final autoplay = args['autoplay'] ?? false;
      if (autoplay is! bool) throw const PluginException('invalid_argument');
      call.checkActive();
      await playback.setQueue(refs, start: start, autoplay: autoplay);
      return true;
    });
    control('player.enqueue', (call, args) async {
      final refs = await _checkedTracks(call, args['tracks'], playable: true);
      call.checkActive();
      await playback.enqueueAll(refs);
      return true;
    });
    control('player.enqueueNext', (call, args) async {
      final refs = await _checkedTracks(call, args['tracks'], playable: true);
      call.checkActive();
      await playback.enqueueNextAll(refs);
      return true;
    });
    void edit(String name, PluginHandler handler, {String permission = 'playlists.edit'}) {
      host.register(name, (call, args) => _writes.synchronized(() async {
        call.checkActive();
        final result = await handler(call, args);
        call.checkActive();
        return result;
      }), permission: permission, timeout: const Duration(seconds: 20));
    }
    edit('playlists.rename', (call, args) async {
      final id = _string(args['id'], 256);
      final name = _string(args['name'], 256).trim();
      if (name.isEmpty) throw const PluginException('invalid_argument');
      await _localPlaylist(call, id);
      await cloud.renameLocal(id, name);
      await reload();
      return true;
    });
    edit('playlists.append', (call, args) async {
      final id = _string(args['id'], 256);
      final refs = await _checkedTracks(call, args['tracks'], playable: false);
      await _localPlaylist(call, id);
      final ids = await db.appendLocalPlaylistEntries(id, refs);
      await reload();
      return ids;
    });
    edit('playlists.replace', (call, args) async {
      final id = _string(args['id'], 256);
      final refs = await _checkedTracks(call, args['tracks'], playable: false, allowEmpty: true);
      if (!await db.replaceLocalPlaylistEntries(id, refs.map((ref) => ref.key).toList(),
          checkActive: call.checkActive)) {
        throw const PluginException('local_playlist_required');
      }
      await reload();
      return true;
    });
    edit('playlists.delete', (call, args) async {
      final id = _string(args['id'], 256);
      if (!await db.deleteLocalPlaylist(id, checkActive: call.checkActive)) {
        throw const PluginException('local_playlist_required');
      }
      await reload();
      return true;
    }, permission: 'playlists.delete');
    edit('playlists.removeEntry', (call, args) async {
      final id = _string(args['id'], 256);
      final entryId = _string(args['entryId'], 256);
      await _localPlaylist(call, id);
      await cloud.removeEntry(id, entryId);
      await reload();
      return true;
    });
    host.register('favorites.listLocal', (call, args) async {
      final page = _page(args);
      final entries = await db.playlistEntries('favorites', offset: page.offset, limit: page.limit + 1);
      call.checkActive();
      return {
        'items': [for (final entry in entries.take(page.limit)) _ref(TrackRef.parse(entry.key))],
        'offset': page.offset,
        'nextOffset': entries.length > page.limit ? page.offset + page.limit : null,
      };
    }, permission: 'favorites.read');
    host.register('favorites.containsLocal', (call, args) async {
      final result = await db.isLocalFavorite(_parseRef(args['ref']));
      call.checkActive();
      return result;
    }, permission: 'favorites.read');
    host.register('favorites.setLocal', (call, args) => _writes.synchronized(() async {
      final selected = args['selected'];
      if (selected is! bool) throw const PluginException('invalid_argument');
      final ref = _parseRef(args['ref']);
      if (selected) {
        await _checkedTracks(call, [args['ref']], playable: false);
      }
      call.checkActive();
      final changed = await db.setLocalFavorite(ref, selected);
      if (changed) await reload();
      call.checkActive();
      return changed;
    }), permission: 'favorites.write', timeout: const Duration(seconds: 20));
    host.register('playlists.create', (call, args) => _writes.synchronized(() async {
      final name = _string(args['name'], 256).trim();
      if (name.isEmpty) throw const PluginException('invalid_argument');
      final refs = args['tracks'] == null ? <TrackRef>[] :
          await _checkedTracks(call, args['tracks'], playable: false, allowEmpty: true);
      call.checkActive();
      final playlist = await cloud.newLocal(name, keys: refs.map((ref) => ref.key).toList());
      await reload();
      call.checkActive();
      return _playlist(playlist);
    }), permission: 'playlists.write', timeout: const Duration(seconds: 20));
  }

  Future<void> _localPlaylist(PluginCall call, String id) async {
    final playlist = await db.playlist(id);
    call.checkActive();
    if (playlist == null || playlist.kind != PlaylistKind.local) {
      throw const PluginException('local_playlist_required');
    }
  }

  int _integer(Object? raw, int min, int max) {
    if (raw is! int || raw < min || raw > max) {
      throw const PluginException('invalid_argument');
    }
    return raw;
  }

  String _string(Object? raw, int max, {bool empty = false}) {
    if (raw is! String || raw.length > max || (!empty && raw.isEmpty)) {
      throw const PluginException('invalid_argument');
    }
    return raw;
  }

  ({int offset, int limit}) _page(JsonObject args) => (
    offset: _integer(args['offset'] ?? 0, 0, 10000000),
    limit: _integer(args['limit'] ?? 30, 1, 100),
  );

  TrackRef _parseRef(Object? raw) {
    if (raw is! Map) throw const PluginException('invalid_argument');
    return TrackRef(_string(raw['sourceId'], 256), _string(raw['id'], 16384));
  }

  JsonObject _ref(TrackRef ref) => {'sourceId': ref.sourceId, 'id': ref.id};
  JsonObject _track(Track track) => {
    'ref': _ref(track.ref),
    'title': track.title,
    'artist': track.artist,
    'album': track.album,
    'albumArtist': track.albumArtist,
    'durationMs': track.durationMs,
    'year': track.year,
    'disc': track.disc,
    'number': track.number,
    'missing': track.missing,
  };
  JsonObject _playlist(PlaylistModel playlist) => {
    'id': playlist.id, 'name': playlist.name, 'kind': playlist.kind.name,
    'sourceId': playlist.sourceId, 'status': playlist.status.name,
  };

  Future<List<TrackRef>> _checkedTracks(PluginCall call, Object? raw, {
    required bool playable, bool allowEmpty = false,
  }) async {
    if (raw is! List || (!allowEmpty && raw.isEmpty)) {
      throw const PluginException('invalid_argument');
    }
    final refs = raw.map(_parseRef).toList();
    await validatePluginTracks(db, refs, playable:playable, checkActive:call.checkActive);
    return refs;
  }

  Future<Object?> _search(PluginCall call, JsonObject args) async {
    final page = _page(args);
    final sort = args['sort'] ?? 'name';
    final descending = args['descending'] ?? false;
    if (sort is! String || !['name', 'artist', 'album', 'year', 'duration'].contains(sort) ||
        descending is! bool) {
      throw const PluginException('invalid_argument');
    }
    final group = args['group'];
    String? groupKind, groupKey;
    if (group != null) {
      if (group is! Map || !const {'album','artist'}.contains(group['kind'])) {
        throw const PluginException('invalid_argument');
      }
      groupKind = group['kind'] as String;
      groupKey = _string(group['key'], 16384, empty: true);
    }
    final result = await catalog.page(CatalogQuery(
      groupKind: groupKind, groupKey: groupKey,
      search: _string(args['query'] ?? '', 256, empty: true),
      sourceId: args['sourceId'] == null ? null : _string(args['sourceId'], 256),
      sort: sort, descending: descending,
    ), offset: page.offset, limit: page.limit);
    call.checkActive();
    final end = page.offset + result.rows.length;
    return {
      'items': result.rows.map((row) => _track(row.track)).toList(),
      'total': result.total, 'offset': page.offset,
      'nextOffset': end < result.total && result.rows.isNotEmpty ? end : null,
    };
  }

  Future<Object?> _groups(PluginCall call, JsonObject args) async {
    final kind = args['kind'];
    if (kind != 'album' && kind != 'artist') throw const PluginException('invalid_argument');
    final page = _page(args);
    final descending = args['descending'] ?? false;
    if (descending is! bool) throw const PluginException('invalid_argument');
    final result = await catalog.page(CatalogQuery(
      view: kind == 'album' ? 1 : 2,
      search: _string(args['query'] ?? '', 256, empty: true),
      sourceId: args['sourceId'] == null ? null : _string(args['sourceId'], 256),
      descending: descending,
    ), offset: page.offset, limit: page.limit);
    call.checkActive();
    final end = page.offset + result.rows.length;
    return {
      'items': [for (final row in result.rows) {
        'key': row.key, 'kind': kind,
        'name': kind == 'album' ? row.track.album : row.track.artist,
        if (kind == 'album') 'artist': row.track.albumArtist.isEmpty ? row.track.artist : row.track.albumArtist,
        'trackCount': row.count, 'sourceCount': row.sources,
        'representative': _ref(row.track.ref),
      }],
      'total': result.total, 'offset': page.offset,
      'nextOffset': end < result.total && result.rows.isNotEmpty ? end : null,
    };
  }

  Future<Object?> _getTrack(PluginCall call, JsonObject args) async {
    final track = await db.track(_parseRef(args['ref']));
    call.checkActive();
    return track == null ? null : _track(track);
  }

  Future<Object?> _getTracks(PluginCall call, JsonObject args) async {
    final raw = args['refs'];
    if (raw is! List) throw const PluginException('invalid_argument');
    final refs = raw.map(_parseRef).toList();
    final tracks = await db.tracksByRefs(refs, checkActive: call.checkActive);
    return [for (final ref in refs)
      if (tracks[ref] case final track?) _track(track) else null];
  }

  Future<Object?> _exportRef(PluginCall call, JsonObject args) async {
    final ref = _parseRef(args['ref']);
    final source = await db.source(ref.sourceId);
    final track = await db.track(ref);
    call.checkActive();
    if (source == null || !source.enabled || track == null || track.missing) return null;
    final key = portableSourceKey(source);
    return key == null ? null : {'version': 1, 'sourceKey': key, 'trackId': ref.id};
  }

  Future<Object?> _resolveRef(PluginCall call, JsonObject args) async {
    final raw = args['reference'];
    if (raw is! Map || raw['version'] != 1) {
      throw const PluginException('invalid_argument');
    }
    final key = _string(raw['sourceKey'], 64);
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
      throw const PluginException('invalid_argument');
    }
    final id = _string(raw['trackId'], 16384);
    final source = resolvePortableSource(await db.sources(), key);
    call.checkActive();
    if (source == null) return null;
    final ref = TrackRef(source.id, id);
    final track = await db.track(ref);
    call.checkActive();
    return track == null || track.missing ? null : _ref(ref);
  }

  Future<Object?> _state(PluginCall call, JsonObject args) async {
    call.checkActive();
    final snapshot = playback.snapshot;
    final current = playback.current;
    return {
      'current': current == null ? null : _track(current),
      'playing': playback.playing, 'buffering': playback.buffering,
      'positionMs': playback.position.inMilliseconds,
      'durationMs': playback.duration.inMilliseconds,
      'volume': playback.volume, 'speed': playback.speed,
      'index': snapshot.index, 'queueLength': snapshot.tracks.length,
      'shuffle': snapshot.shuffle, 'repeat': snapshot.repeat.name,
      'hasError': playback.error != null,
    };
  }

  Future<Object?> _queue(PluginCall call, JsonObject args) async {
    call.checkActive();
    final page = _page(args);
    final tracks = playback.snapshot.tracks;
    final items = tracks.skip(page.offset).take(page.limit)
        .map((key) => _ref(TrackRef.parse(key))).toList();
    final end = page.offset + items.length;
    return {
      'items': items, 'total': tracks.length, 'offset': page.offset,
      'nextOffset': end < tracks.length && items.isNotEmpty ? end : null,
    };
  }

  Future<Object?> _playlists(PluginCall call, JsonObject args) async {
    call.checkActive();
    final page = _page(args);
    final list = playlists();
    final items = list.skip(page.offset).take(page.limit).map(_playlist).toList();
    final end = page.offset + items.length;
    return {
      'items': items, 'total': list.length, 'offset': page.offset,
      'nextOffset': end < list.length && items.isNotEmpty ? end : null,
    };
  }

  Future<Object?> _entries(PluginCall call, JsonObject args) async {
    final page = _page(args);
    final id = _string(args['id'], 256);
    if (await db.playlist(id) == null) throw const PluginException('playlist_unavailable');
    call.checkActive();
    final entries = await db.playlistEntries(id, offset: page.offset, limit: page.limit + 1);
    call.checkActive();
    return {
      'items': [
        for (final entry in entries.take(page.limit))
          {'entryId': entry.id, 'ref': _ref(TrackRef.parse(entry.key))},
      ],
      'offset': page.offset,
      'nextOffset': entries.length > page.limit ? page.offset + page.limit : null,
    };
  }
}

/// Validate the full source-scoped identity in bounded SQL batches.
Future<void> validatePluginTracks(AppDb db, List<TrackRef> refs,
    {required bool playable, required void Function() checkActive}) async {
    final checked = <TrackRef>{};
    final sources = <String, SourceProfile?>{};
    final blocked = playable ? await db.blacklist() : const <String>{};
    final tracks = await db.tracksByRefs(refs, checkActive: checkActive);
    for (final ref in refs) {
      if (!checked.add(ref)) continue;
      checkActive();
      final track = tracks[ref];
      if (!sources.containsKey(ref.sourceId)) {
        sources[ref.sourceId] = await db.source(ref.sourceId);
      }
      final source = sources[ref.sourceId];
      if (track == null || source == null ||
          (playable && (!source.enabled || track.missing || blocked.contains(ref.key)))) {
        throw const PluginException('track_unavailable');
      }
    }
    checkActive();
}
