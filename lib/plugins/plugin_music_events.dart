import 'dart:async';
import 'package:flutter/foundation.dart';

import '../core/models.dart';
import '../services/playback.dart';
import '../services/listening_events.dart';
import 'plugin_service.dart';

/// Attach to existing notifiers only while at least one authorized plugin
/// subscribes. No polling, per-position events, extra database reads or
/// changes to the playback coordinator.
class PluginMusicEvents {
  PluginMusicEvents({
    required this.service,
    required this.playback,
    required this.catalog,
    this.history,
  }) {
    service.addListener(_refresh);
    _refresh();
  }

  final PluginService service;
  final PlaybackCoordinator playback;
  final ValueListenable<int> catalog;
  final Listenable? history;
  StreamSubscription<ListeningBoundary>? _boundaries;
  StreamSubscription<({TrackRef ref,int positionMs})>? _seeks;
  bool _historyAttached = false;
  int _historyRevision = 0;
  bool _playbackAttached = false;
  bool _catalogAttached = false;
  ({TrackRef? ref, bool playing, bool buffering, bool hasError})? _last;
  QueueSnapshot? _lastQueue;
  ({num volume, num speed})? _lastParameters;

  void _refresh() {
    final needsPlayer = service.hasSubscribers('player.trackChanged') ||
        service.hasSubscribers('player.stateChanged') ||
        service.hasSubscribers('player.queueChanged') ||
        service.hasSubscribers('player.parametersChanged');
    if (needsPlayer && !_playbackAttached) {
      _last = _snapshot();
      _lastQueue = playback.snapshot;
      _lastParameters = (volume: playback.volume, speed: playback.speed);
      playback.viewState.addListener(_playerChanged);
      _playbackAttached = true;
    } else if (!needsPlayer && _playbackAttached) {
      playback.viewState.removeListener(_playerChanged);
      _playbackAttached = false;
      _last = null;
      _lastQueue = null;
      _lastParameters = null;
    }
    if (service.hasSubscribers('player.boundary')) {
      _boundaries ??= playback.listeningBoundaries.listen((boundary) {
        service.emit('player.boundary', {'ref': _ref(boundary.track), 'kind': boundary.kind.name});
      });
    } else if (_boundaries != null) {
      unawaited(_boundaries!.cancel());
      _boundaries = null;
    }
    if(service.hasSubscribers('player.seeked')){
      _seeks??=playback.seekEvents.listen((e)=>service.emit('player.seeked',{'ref':_ref(e.ref),'positionMs':e.positionMs}));
    }else if(_seeks!=null){unawaited(_seeks!.cancel());_seeks=null;}
    final needsHistory = history != null && service.hasSubscribers('history.changed');
    if (needsHistory && !_historyAttached) {
      history!.addListener(_historyChanged);
      _historyAttached = true;
    } else if (!needsHistory && _historyAttached) {
      history?.removeListener(_historyChanged);
      _historyAttached = false;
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
    final queue = playback.snapshot;
    final priorQueue = _lastQueue;
    _lastQueue = queue;
    if (service.hasSubscribers('player.queueChanged') &&
        (priorQueue == null || priorQueue.index != queue.index ||
         priorQueue.shuffle != queue.shuffle || priorQueue.repeat != queue.repeat ||
         !listEquals(priorQueue.tracks, queue.tracks) ||
         !listEquals(priorQueue.order, queue.order))) {
      service.emit('player.queueChanged', {
        'index': queue.index, 'queueLength': queue.tracks.length,
        'shuffle': queue.shuffle, 'repeat': queue.repeat.name,
      });
    }
    final parameters = (volume: playback.volume, speed: playback.speed);
    if (_lastParameters != parameters && service.hasSubscribers('player.parametersChanged')) {
      service.emit('player.parametersChanged', {
        'volume': parameters.volume, 'speed': parameters.speed,
      });
    }
    _lastParameters = parameters;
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

  void _historyChanged() {
    service.emit('history.changed', {'revision': ++_historyRevision});
  }

  void sourcesInvalidated(int revision) {
    if (service.hasSubscribers('sources.changed')) service.emit('sources.changed', {'revision': revision});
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
    if (service.hasSubscribers('favorites.invalidated')) {
      service.emit('favorites.invalidated', {'revision': revision});
    }
  }

  void dispose() {
    service.removeListener(_refresh);
    if(_seeks!=null)unawaited(_seeks!.cancel());
    _seeks=null;
    if (_historyAttached) history?.removeListener(_historyChanged);
    _historyAttached = false;
    if (_boundaries != null) unawaited(_boundaries!.cancel());
    _boundaries = null;
    if (_playbackAttached) playback.viewState.removeListener(_playerChanged);
    if (_catalogAttached) catalog.removeListener(_catalogChanged);
    _playbackAttached = false;
    _catalogAttached = false;
    _last = null;
    _lastQueue = null;
    _lastParameters = null;
  }
}
