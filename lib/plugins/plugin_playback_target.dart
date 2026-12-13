import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/models.dart';
import '../data/app_db.dart';
import '../services/playback.dart';
import 'plugin_host.dart';
import 'plugin_manager.dart';
import 'plugin_service.dart';
import 'plugin_store.dart';

/// Remote projection, deliberately separate from the actual local engine.
class PluginPlaybackState {
  const PluginPlaybackState(this.queue, this.position, this.duration,
      this.playing, this.buffering, this.volume, this.speed);
  final QueueSnapshot queue;
  final Duration position, duration;
  final bool playing, buffering;
  final double volume, speed;

  factory PluginPlaybackState.parse(Object? value) {
    if (value is! Map) throw const PluginException('invalid_argument');
    int integer(String key, int min, int max) {
      final n = value[key];
      if (n is! int || n < min || n > max) throw const PluginException('invalid_argument');
      return n;
    }
    double number(String key, double min, double max) {
      final n = value[key];
      if (n is! num || !n.isFinite || n < min || n > max) throw const PluginException('invalid_argument');
      return n.toDouble();
    }
    bool flag(String key) {
      final n = value[key];
      if (n is! bool) throw const PluginException('invalid_argument');
      return n;
    }
    final raw = value['tracks'];
    if (raw is! List || raw.length > 100) throw const PluginException('invalid_argument');
    final refs = <TrackRef>[];
    for (final item in raw) {
      if (item is! Map || item['sourceId'] is! String || item['id'] is! String) {
        throw const PluginException('invalid_argument');
      }
      final sourceId = item['sourceId'] as String, id = item['id'] as String;
      if (sourceId.isEmpty || sourceId.length > 256 || id.isEmpty || id.length > 16384) {
        throw const PluginException('invalid_argument');
      }
      refs.add(TrackRef(sourceId, id));
    }
    final index = integer('index', 0, refs.isEmpty ? 0 : refs.length - 1);
    final duration = integer('durationMs', 0, 2147483647);
    final position = integer('positionMs', 0, duration);
    final playing = flag('playing'), buffering = flag('buffering');
    final mode = PlaybackMode.values.where((m) => m.name == value['mode']).firstOrNull;
    if (mode == null || (refs.isEmpty && (playing || buffering || duration != 0))) {
      throw const PluginException('invalid_argument');
    }
    return PluginPlaybackState(
      QueueSnapshot(tracks: List.unmodifiable(refs.map((r) => r.key)),
        index: index, positionMs: position,
        repeat: mode == PlaybackMode.singleLoop ? RepeatKind.one : RepeatKind.all,
        shuffle: mode == PlaybackMode.shuffle),
      Duration(milliseconds: position), Duration(milliseconds: duration),
      playing, buffering, number('volume', 0, 100), number('speed', 0.5, 2));
  }
}

/// Foreground UI router. Native media sessions, actual engine state and
/// listening analytics remain connected to the local engine.
class PluginPlaybackTarget extends ChangeNotifier {
  PluginPlaybackTarget(this.local, this.db, this.manager, this.plugins) {
    local.viewState.addListener(_localView);
    local.addListener(_localChanged);
    plugins.addListener(_refresh);
  }
  static const permission = 'player.delegate';
  static const provider = 'player.target';
  final PlaybackCoordinator local;
  final AppDb db;
  final PluginManager manager;
  final PluginService plugins;
  final _view = ValueNotifier<int>(0);
  Listenable get viewState => _view;
  String? _id, _label;
  Object? _session;
  PluginPlaybackState? _state;
  Track? _track;
  Timer? _expiry, _progressTimer;
  final _positionClock = Stopwatch();
  int _localCommands = 0;
  bool _switching = false, _disposed = false, _busy = false;
  int _generation = 0;
  String? _failure;

  bool get remote => _id != null;
  bool get switching => _switching;
  /// Capture this in UI gestures to prevent commands crossing targets.
  int get targetEpoch => _generation;
  bool get available => !remote || (_session != null && _state != null && _failure == null);
  String get targetLabel => remote ? (_label ?? '远程播放') : '本机';
  String get status => !remote ? '本机播放' : _failure ?? (_state == null ? '等待远程状态' : '远程播放');
  QueueSnapshot get snapshot => remote ? (_state?.queue ?? const QueueSnapshot()) : local.snapshot;
  Track? get current => remote ? _track : local.current;
  TrackRef? get currentRef => remote ? _track?.ref : local.currentRef;
  bool get playing => remote ? (_state?.playing ?? false) && available : local.playing;
  bool get buffering => remote ? (_state?.buffering ?? false) && available : local.buffering;
  Duration get position {
    if (!remote) return local.position;
    final state = _state;
    if (state == null) return Duration.zero;
    final ms = state.position.inMilliseconds +
        (_positionClock.elapsedMilliseconds * state.speed).round();
    return Duration(milliseconds: ms.clamp(0, state.duration.inMilliseconds).toInt());
  }
  Duration get duration => remote ? _state?.duration ?? Duration.zero : local.duration;
  double get speed => remote ? _state?.speed ?? 1.0 : local.speed;
  double get volume => remote ? _state?.volume ?? 100.0 : local.volume;
  String? get error => remote ? _failure : local.error;

  List<InstalledPlugin> get candidates => plugins.installed.where((p) =>
      plugins.running(p.id) && p.grantedPermissions.containsAll(
        const {permission, 'player.read', 'library.read'}) &&
      manager.hasHandler(p.id, 'provider', provider)).toList();

  void register(PluginHost host) {
    host.register('player.target.publishState', _publish, permission: permission);
    host.register('player.target.unavailable', (call, args) async {
      _requireOwner(call);
      _invalidate('远程连接不可用', detach: false);
      return true;
    }, permission: permission);
  }
  bool _owns(String id, Object? session) => !_disposed && plugins.enabled &&
      session != null && identical(manager.sessionIdentity(id), session) &&
      candidates.any((p) => p.id == id);
  void _requireOwner(PluginCall call) {
    call.checkActive();
    if (_id != call.session.id || !_owns(call.session.id, _session)) {
      throw const PluginException('permission_denied');
    }
  }
  Future<Object?> _publish(PluginCall call, JsonObject args) async {
    _requireOwner(call);
    final generation = _generation;
    final next = PluginPlaybackState.parse(args);
    Track? track;
    if (next.queue.tracks.isNotEmpty) {
      final currentKey = next.queue.tracks[next.queue.index];
      // Validate every reference on a queue change, refresh the current track
      // on every publication, and never mutate the local library or engine.
      if (!listEquals(_state?.queue.tracks, next.queue.tracks)) {
        for (final key in next.queue.tracks.toSet()) {
          call.checkActive();
          final item = await db.track(TrackRef.parse(key));
          if (item == null || item.missing) throw const PluginException('track_unavailable');
          if (key == currentKey) track = item;
        }
      } else {
        track = await db.track(TrackRef.parse(currentKey));
      }
      if (track == null || track.missing) throw const PluginException('track_unavailable');
    }
    _requireOwner(call);
    if (generation != _generation) throw const PluginException('cancelled');
    final previous = _state;
    final structural = previous == null || _failure != null ||
        previous.queue.index != next.queue.index ||
        previous.queue.playbackMode != next.queue.playbackMode ||
        !listEquals(previous.queue.tracks, next.queue.tracks) ||
        previous.playing != next.playing || previous.buffering != next.buffering ||
        previous.volume != next.volume || previous.speed != next.speed ||
        previous.duration != next.duration;
    _state = next; _track = track; _failure = null;
    _clearProgress();
    if (next.playing && !next.buffering) {
      _positionClock.start();
      _progressTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (!_disposed && available && remote) notifyListeners();
      });
    }
    _armExpiry();
    if (structural) _changed(); else notifyListeners();
    return true;
  }
  void _armExpiry() {
    _expiry?.cancel();
    _expiry = Timer(const Duration(seconds: 20), () {
      _invalidate('远程状态超时', detach: false);
    });
  }
  /// Selection is trusted native UI only, never a guest API.
  Future<void> select(InstalledPlugin plugin) async {
    if (_switching || _busy || _localCommands != 0 || remote || !candidates.contains(plugin)) {
      throw const PluginException('target_unavailable');
    }
    final session = manager.sessionIdentity(plugin.id);
    _switching = true; _changed();
    try {
      final ready = await manager.request(plugin.id, 'provider', provider,
        {'operation': 'activate'}, executionBudget: const Duration(seconds: 5),
        stillValid: () => _owns(plugin.id, session));
      if (ready != true || !_owns(plugin.id, session)) {
        throw const PluginException('target_unavailable');
      }
      await local.pause();
      if (!_owns(plugin.id, session)) throw const PluginException('cancelled');
      _generation++;
      _id = plugin.id; _label = plugin.manifest.name; _session = session;
      _failure = null;
      _armExpiry();
    } finally { _switching = false; _changed(); }
  }
  void selectLocal() {
    if (_switching || _busy) throw const PluginException('busy');
    _generation++;
    _expiry?.cancel();
    _clearProgress();
    _id = null; _label = null; _session = null;
    _state = null; _track = null; _failure = null;
    _changed(); // Never resumes local audio automatically.
  }
  void _refresh() {
    final id = _id;
    if (id != null && _session != null && !_owns(id, _session)) {
      _invalidate('远程插件已停用或授权已撤销', detach: true);
    }
  }
  void _invalidate(String failure, {required bool detach}) {
    if (!remote || _disposed) return;
    _generation++;
    _expiry?.cancel();
    _clearProgress();
    if (detach) _session = null;
    _failure = failure; _state = null; _track = null;
    _changed();
  }
  void _clearProgress() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _positionClock.stop();
    _positionClock.reset();
  }
  void _changed() {
    if (_disposed) return;
    _view.value++;
    notifyListeners();
  }
  void _localView() { if (!remote && !_disposed) _view.value++; }
  void _localChanged() { if (!remote && !_disposed) notifyListeners(); }

  Future<void> _route(String action, Map<String, Object?> args,
      Future<void> Function() runLocal) async {
    if (_switching || _disposed) throw const PluginException('busy');
    final id = _id;
    if (id == null) {
      _localCommands++;
      try { await runLocal(); } finally { _localCommands--; }
      return;
    }
    final session = _session;
    if (_busy || !available || !_owns(id, session)) {
      throw const PluginException('target_unavailable');
    }
    final generation = _generation;
    _busy = true;
    try {
      final result = await manager.request(id, 'provider', provider,
        {'operation': 'command', 'action': action, 'args': args},
        executionBudget: const Duration(seconds: 10),
        stillValid: () => generation == _generation && _owns(id, session));
      if (generation != _generation || !_owns(id, session)) {
        throw const PluginException('cancelled');
      }
      if (result != true) throw const PluginException('target_command_rejected');
    } finally { _busy = false; }
  }
  List<Map<String, Object?>> _refs(List<TrackRef> refs) {
    if (remote && refs.length > 100) throw const PluginException('invalid_argument');
    return refs.map((ref) => <String, Object?>{'sourceId': ref.sourceId, 'id': ref.id}).toList();
  }
  Future<void> play() => _route('play', {}, local.play);
  Future<void> pause() => _route('pause', {}, local.pause);
  Future<void> toggle() => remote ? (playing ? pause() : play()) : _route('toggle', {}, local.toggle);
  Future<void> next() => _route('next', {}, local.next);
  Future<void> previous() => _route('previous', {}, local.previous);
  Future<void> seek(Duration target) => _route('seek', {'positionMs': target.inMilliseconds}, () => local.seek(target));
  Future<void> setSpeed(double value) => _route('speed', {'value': value}, () => local.setSpeed(value));
  Future<void> setVolume(double value) => _route('volume', {'value': value}, () => local.setVolume(value));
  double _audibleVolume = 100;
  Future<void> toggleMute() {
    if (!remote) return _route('toggleMute', {}, local.toggleMute);
    if (volume > 0) { _audibleVolume = volume; return setVolume(0); }
    return setVolume(_audibleVolume);
  }
  Future<void> setPlaybackMode(PlaybackMode mode) => _route('mode', {'mode': mode.name}, () => local.setPlaybackMode(mode));
  Future<void> cyclePlaybackMode() {
    if (!remote) return _route('cycleMode', {}, local.cyclePlaybackMode);
    final modes = PlaybackMode.values;
    return setPlaybackMode(modes[(modes.indexOf(snapshot.playbackMode) + 1) % modes.length]);
  }
  Future<void> setQueue(List<TrackRef> refs, {int start = 0, bool autoplay = true}) =>
    _route('setQueue', remote ? {'tracks': _refs(refs), 'start': start, 'autoplay': autoplay} : {},
      () => local.setQueue(refs, start: start, autoplay: autoplay));
  Future<void> enqueueAll(List<TrackRef> refs) => _route('enqueue', remote ? {'tracks': _refs(refs), 'next': false} : {}, () => local.enqueueAll(refs));
  Future<void> enqueueNextAll(List<TrackRef> refs) => _route('enqueue', remote ? {'tracks': _refs(refs), 'next': true} : {}, () => local.enqueueNextAll(refs));
  Future<void> enqueue(TrackRef ref, {bool next = false}) =>
    _route('enqueue', remote ? {'tracks': _refs([ref]), 'next': next} : {},
      () => local.enqueue(ref, next: next));
  Future<void> jumpTo(int index) => _route('jumpTo', {'index': index}, () => local.jumpTo(index));
  Future<void> removeAt(int index) => _route('removeAt', {'index': index}, () => local.removeAt(index));
  Future<void> clearQueue() => _route('clearQueue', {}, local.clearQueue);
  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    _clearProgress();
    plugins.removeListener(_refresh);
    local.viewState.removeListener(_localView);
    local.removeListener(_localChanged);
    _view.dispose();
    super.dispose();
  }
}
