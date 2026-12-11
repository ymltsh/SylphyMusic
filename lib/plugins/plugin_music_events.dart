import 'package:flutter/foundation.dart';

import '../core/models.dart';
import '../services/playback.dart';
import 'plugin_service.dart';

/// Attach to existing notifiers only while at least one authorized plugin
/// subscribes. No polling, per-position events, extra database reads or
/// changes to the playback coordinator.
class PluginMusicEvents {
  PluginMusicEvents({
    required this.service,
    required this.playback,
    required this.catalog,
  }) {
    service.addListener(_refresh);
    _refresh();
  }

  final PluginService service;
  final PlaybackCoordinator playback;
  final ValueListenable<int> catalog;
  bool _playbackAttached = false;
  bool _catalogAttached = false;
  ({TrackRef? ref, bool playing, bool buffering, bool hasError})? _last;

  void _refresh() {
    final needsPlayer = service.hasSubscribers('player.trackChanged') ||
        service.hasSubscribers('player.stateChanged');
    if (needsPlayer && !_playbackAttached) {
      _last = _snapshot();
      playback.viewState.addListener(_playerChanged);
      _playbackAttached = true;
    } else if (!needsPlayer && _playbackAttached) {
      playback.viewState.removeListener(_playerChanged);
      _playbackAttached = false;
      _last = null;
    }
    final needsCatalog = service.hasSubscribers('library.changed');
    if (needsCatalog && !_catalogAttached) {
      catalog.addListener(_catalogChanged);
      _catalogAttached = true;
    } else if (!needsCatalog && _catalogAttached) {
      catalog.removeListener(_catalogChanged);
      _catalogAttached = false;
    }
  }

  ({TrackRef? ref, bool playing, bool buffering, bool hasError}) _snapshot() => (
    ref: playback.current?.ref,
    playing: playback.playing,
    buffering: playback.buffering,
    hasError: playback.error != null,
  );

  Map<String, Object?>? _ref(TrackRef? ref) =>
      ref == null ? null : {'sourceId': ref.sourceId, 'id': ref.id};

  void _playerChanged() {
    final previous = _last;
    final current = _snapshot();
    _last = current;
    if (previous == current) return;
    if (previous?.ref != current.ref &&
        service.hasSubscribers('player.trackChanged')) {
      service.emit('player.trackChanged', {
        'previous': _ref(previous?.ref), 'current': _ref(current.ref),
      });
    }
    if (service.hasSubscribers('player.stateChanged')) {
      service.emit('player.stateChanged', {
        'current': _ref(current.ref), 'playing': current.playing,
        'buffering': current.buffering, 'hasError': current.hasError,
      });
    }
  }

  void _catalogChanged() {
    service.emit('library.changed', {'revision': catalog.value});
  }

  /// A reload may affect entries without changing playlist metadata. This
  /// is intentionally an invalidation signal, not an exact mutation journal.
  void playlistsInvalidated(int revision) {
    if (service.hasSubscribers('playlists.invalidated')) {
      service.emit('playlists.invalidated', {'revision': revision});
    }
  }

  void dispose() {
    service.removeListener(_refresh);
    if (_playbackAttached) playback.viewState.removeListener(_playerChanged);
    if (_catalogAttached) catalog.removeListener(_catalogChanged);
    _playbackAttached = false;
    _catalogAttached = false;
    _last = null;
  }
}
