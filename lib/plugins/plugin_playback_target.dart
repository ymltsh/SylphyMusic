import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:synchronized/synchronized.dart';

import '../core/root_contract.dart';
import '../core/models.dart';
import '../data/app_db.dart';
import '../services/playback.dart';
import 'plugin_host.dart';
import 'plugin_manager.dart';
import 'plugin_service.dart';
import 'plugin_native_action.dart';
import 'plugin_store.dart';

/// Provider-defined media, not a registered library source.
class PluginMediaDescription {
  const PluginMediaDescription(this.id,this.title,this.artist,this.album,
      this.durationMs,this.ref,this.artworkResource,this.lyrics);
  final String id,title,artist,album;
  final int durationMs;
  final TrackRef? ref;
  final String? artworkResource,lyrics;
  static TrackRef parseRef(Object? raw){
    if(raw is! Map || raw['sourceId'] is! String || raw['id'] is! String)throw const PluginException('invalid_argument');
    final source=raw['sourceId'] as String,id=raw['id'] as String;
    if(source.isEmpty || id.isEmpty || source.length>256 || id.length>16384)throw const PluginException('invalid_argument');
    return TrackRef(source,id);
  }
  factory PluginMediaDescription.parse(Object? raw,{int durationMs=0}){
    if(raw is! Map)throw const PluginException('invalid_argument');
    String? string(String key,{bool required=false}){
      final value=raw[key];
      if(value==null&&!required)return null;
      if(value is! String || (required&&value.isEmpty))throw const PluginException('invalid_argument');
      return value;
    }
    final duration=raw['durationMs']??durationMs;
    final artwork=string('artworkResource');
    if(duration is! int || duration<0 || duration>9007199254740991 ||
        (artwork!=null&&!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(artwork)))throw const PluginException('invalid_argument');
    return PluginMediaDescription(string('id',required:true)!,string('title')??'',string('artist')??'',
      string('album')??'',duration,raw['ref']==null?null:parseRef(raw['ref']),artwork,string('lyrics'));
  }
}

/// Remote projection, deliberately separate from the actual local engine.
class PluginPlaybackState {
  const PluginPlaybackState(this.queue, this.position, this.duration,
      this.playing, this.buffering, this.volume, this.speed,{required this.queueLength,this.queueRevision,this.media});
  final QueueSnapshot queue;
  final int queueLength;
  final String? queueRevision;
  final PluginMediaDescription? media;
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
    final raw=value['tracks'];
    if(raw!=null&&raw is! List)throw const PluginException('invalid_argument');
    final refs=raw is List?raw.map(PluginMediaDescription.parseRef).toList():<TrackRef>[];
    final total=value['queueLength']??refs.length;
    final revision=value['queueRevision'];
    if(total is! int || total<0 || total>9007199254740991 ||
       (raw!=null&&total!=refs.length) ||
       (raw==null&&total>0&&(revision is! String||revision.isEmpty)) ||
       (revision!=null&&revision is! String))throw const PluginException('invalid_argument');
    final index=integer('index',0,total==0?0:total-1);
    final duration=integer('durationMs',0,9007199254740991);
    final position=integer('positionMs',0,duration);
    final playing=flag('playing'),buffering=flag('buffering');
    final media=value['media']==null?null:PluginMediaDescription.parse(value['media'],durationMs:duration);
    final mode = PlaybackMode.values.where((m) => m.name == value['mode']).firstOrNull;
    if (mode == null || (media==null && refs.isEmpty && (playing || buffering || duration != 0))) {
      throw const PluginException('invalid_argument');
    }
    return PluginPlaybackState(
      QueueSnapshot(tracks: List.unmodifiable(refs.map((r) => r.key)),
        index: index, positionMs: position,
        repeat: mode == PlaybackMode.singleLoop ? RepeatKind.one : RepeatKind.all,
        shuffle: mode == PlaybackMode.shuffle),
      Duration(milliseconds: position), Duration(milliseconds: duration),
      playing, buffering, number('volume', 0, 100), number('speed', 0.5, 2),
      queueLength:total,queueRevision:raw==null?revision as String?:null,media:media);
  }
}

/// Foreground UI router. Native media sessions, actual engine state and
/// listening analytics remain connected to the local engine.
@rootModule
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
  int _queueEpoch=0,_commandSerial=0;
  ({String id,int generation,List<Map<String,Object?>> tracks})? _commandBatch;
  final _queuePages=<int,Future<List<Track?>>>{};
  static const _pageSize=50;
  int get queueEpoch=>_queueEpoch;
  int get queueLength=>remote?(_state?.queueLength??0):local.snapshot.tracks.length;
  bool get hasMediaOrQueue=>queueLength>0 || current!=null;
  String get _displayNamespace=>'plugin-display:$_id:$_generation';
  TrackRef? get currentLibraryRef=>current?.libraryRef;
  ({String pluginId,Object session,String resource})? displayArtwork(Track track){
    final id=_id,session=_session,resource=track.displayArtworkResource;
    if(id==null||session==null||resource==null||!track.displayOnly||track.ref.sourceId!=_displayNamespace||!_owns(id,session))return null;
    return (pluginId:id,session:session,resource:resource);
  }
  void _clearQueuePages(){_queueEpoch++;_queuePages.clear();}
  Timer? _expiry, _progressTimer;
  final _positionClock = Stopwatch();
  int _localCommands = 0;
  final Lock _remoteLevelWrites = Lock();
  bool _switching = false, _disposed = false, _busy = false;
  int _generation = 0;
  String? _failure;

  String? get selectedPluginId=>_id;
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
      plugins.running(p.id) && p.grantedPermissions.contains(permission) &&
      manager.hasHandler(p.id, 'provider', provider)).toList();

  /// Self-managed targets use their own native gesture; do not contribute a
  /// duplicate generic picker entry. Selection and ownership stay unchanged.
  List<InstalledPlugin> get pickerCandidates => candidates
      .where((p) => p.manifest.playerTargetPicker).toList();

  bool get showPicker => pickerCandidates.isNotEmpty;

  void register(PluginHost host) {
    plugins.playbackControlAction=(action)=>switch(action.kind){
      PluginNativeActionKind.play=>play(),
      PluginNativeActionKind.pause=>pause(),
      PluginNativeActionKind.toggle=>toggle(),
      PluginNativeActionKind.next=>next(),
      PluginNativeActionKind.previous=>previous(),
      PluginNativeActionKind.seek=>duration>Duration.zero
          ? seek(Duration(milliseconds:(duration.inMilliseconds*action.value!).round()))
          : Future<void>.error(const PluginException('target_unavailable')),
      PluginNativeActionKind.volume=>setVolume(action.value!*100),
      _=>Future<void>.error(const PluginException('invalid_argument')),
    };
    plugins.canPlaybackTargetAction=(id,session,local)=>_owns(id,session) &&
      (local?(_id==id && identical(_session,session)):(!_switching && !_busy && _localCommands==0 && _id!=id));
    plugins.playbackTargetAction=(id,session,local)async{
      if(!_owns(id,session))throw const PluginException('target_unavailable');
      if(local){
        if(_id!=id || !identical(_session,session))throw const PluginException('permission_denied');
        selectLocal();
      }else{
        await select(candidates.firstWhere((p)=>p.id==id));
      }
    };
    host.register('player.target.status',(call,args)async{
      call.checkActive();
      final selected=_id==call.session.id&&_owns(call.session.id,_session);
      return {'selected':selected,'available':selected&&available};
    },permission:permission);
    host.register('player.target.publishState', _publish, permission: permission);
    host.register('player.target.commandTracks',(call,args)async{
      _requireOwner(call);
      final batch=_commandBatch,offset=args['offset']??0,limit=args['limit']??100;
      if(batch==null || batch.id!=args['id'] || batch.generation!=_generation ||
          offset is! int || offset<0 || offset>batch.tracks.length ||
          limit is! int || limit<1 || limit>100)throw const PluginException('invalid_argument');
      var end=math.min(offset+limit,batch.tracks.length);
      while(true){
        final result={'items':batch.tracks.sublist(offset,end),'total':batch.tracks.length,
          'nextOffset':end<batch.tracks.length?end:null};
        try{manager.codec.encode({'ok':true,'value':result});return result;}
        catch(_){if(end<=offset+1)rethrow;end=offset+((end-offset)~/2);}
      }
    },permission:permission);
    host.register('player.target.unavailable', (call, args) async {
      _requireOwner(call);
      final release=args['release']??false;
      if(release is! bool)throw const PluginException('invalid_argument');
      if(release){_resetLocal();}else{_invalidate('播放目标不可用', detach: false);}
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
    final validity=args['validForMs'];
    if(validity!=null && (validity is! int || validity<=0 || validity>9007199254740991))throw const PluginException('invalid_argument');
    final next = PluginPlaybackState.parse(args);
    Track? track;
    final allowLibrary=call.session.permissions.contains('library.read');
    if(next.media!=null){
      track=await _resolveMedia(next.media!,allowLibrary:allowLibrary,namespace:_displayNamespace);
    }else if(next.queue.tracks.isNotEmpty){
      if(!allowLibrary)throw const PluginException('permission_denied');
      track=await _localTrack(TrackRef.parse(next.queue.tracks[next.queue.index]));
      if(track==null)throw const PluginException('track_unavailable');
    }
    _requireOwner(call);
    if (generation != _generation) throw const PluginException('cancelled');
    final previous = _state;
    final queueChanged=previous==null||previous.queueLength!=next.queueLength||
      previous.queueRevision!=next.queueRevision||!listEquals(previous.queue.tracks,next.queue.tracks);
    if(queueChanged)_clearQueuePages();
    final trackChanged=_track?.ref!=track?.ref||_track?.title!=track?.title||
      _track?.artist!=track?.artist||_track?.album!=track?.album||
      _track?.displayArtworkResource!=track?.displayArtworkResource||_track?.displayLyrics!=track?.displayLyrics||
      _track?.artworkVersion!=track?.artworkVersion;
    final structural = previous == null || _failure != null ||
        previous.queue.index != next.queue.index ||
        previous.queue.playbackMode != next.queue.playbackMode ||
        queueChanged || trackChanged ||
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
    _armExpiry(args['validForMs']);
    if (structural) _changed(); else notifyListeners();
    return true;
  }
  Future<Track?> _localTrack(TrackRef ref)async{
    final track=await db.track(ref);
    if(track==null||track.missing||(await db.source(ref.sourceId))?.enabled!=true)return null;
    return track;
  }
  Future<Track> _resolveMedia(PluginMediaDescription media,{required bool allowLibrary,required String namespace})async{
    if(allowLibrary&&media.ref!=null){
      final track=await _localTrack(media.ref!);
      if(track!=null)return track;
    }
    return Track(ref:TrackRef(namespace,media.id),title:media.title,artist:media.artist,album:media.album,
      durationMs:media.durationMs,coverId:media.artworkResource??'',displayOnly:true,
      displayArtworkResource:media.artworkResource,displayLyrics:media.lyrics);
  }

  /// Read visible queue pages, not the complete external queue.
  Future<Track?> queueEntry(int index)async{
    if(index<0||index>=queueLength)return null;
    final state=_state;
    if(!remote)return _localTrack(TrackRef.parse(local.snapshot.tracks[index]));
    if(state==null)return null;
    if(index==state.queue.index&&_track!=null)return _track;
    final epoch=_queueEpoch;
    final offset=index~/_pageSize*_pageSize;
    var page=_queuePages.remove(offset);
    page??=_loadQueuePage(state,offset,epoch);
    _queuePages[offset]=page;
    while(_queuePages.length>4)_queuePages.remove(_queuePages.keys.first);
    final rows=await page;
    final i=index-offset;
    return epoch==_queueEpoch&&i<rows.length?rows[i]:null;
  }
  Future<List<Track?>> _loadQueuePage(PluginPlaybackState state,int offset,int epoch)async{
    final id=_id,session=_session,generation=_generation,namespace=_displayNamespace;
    if(id==null||session==null)return const [];
    bool valid()=>epoch==_queueEpoch&&generation==_generation&&_owns(id,session);
    final limit=math.min(_pageSize,state.queueLength-offset);
    final allowLibrary=candidates.any((p)=>p.id==id&&p.grantedPermissions.contains('library.read'));
    try{
      final rows=<Track?>[];
      if(state.queueRevision==null){
        if(!allowLibrary)return const [];
        for(final key in state.queue.tracks.skip(offset).take(limit)){
          if(!valid())return const [];
          rows.add(await _localTrack(TrackRef.parse(key)));
        }
      }else{
        while(rows.length<limit){
          if(!valid())return const [];
          final remaining=limit-rows.length;
          final raw=await manager.request(id,'provider',provider,
            {'operation':'queue','offset':offset+rows.length,'limit':remaining,'revision':state.queueRevision},
            stillValid:valid);
          if(!valid()||raw is! List||raw.length>remaining)return const [];
          if(raw.isEmpty)break;
          for(final item in raw){
            if(!valid())return const [];
            rows.add(await _resolveMedia(PluginMediaDescription.parse(item),allowLibrary:allowLibrary,namespace:namespace));
          }
        }
      }
      return valid()?rows:const [];
    }catch(_){return const [];}
  }

  void _armExpiry(Object? validity) {
    _expiry?.cancel();
    _expiry=null;
    if(validity is int){
      _expiry=Timer(Duration(milliseconds:validity),()=>_invalidate('播放目标状态已过期',detach:false));
    }
  }
  void _selectionEvent(String? id,Object? session,bool selected){
    if(id==null || !_owns(id,session) || !manager.hasHandler(id,'event','player.target.changed'))return;
    unawaited(manager.request(id,'event','player.target.changed',{'selected':selected},
      stillValid:()=>_owns(id,session)).then<void>((_) {},onError:(Object _,StackTrace __){}));
  }
  /// Selection is trusted native UI only, never a guest API.
  Future<void> select(InstalledPlugin plugin) async {
    if (_switching || _busy || _localCommands != 0 || _id==plugin.id || !candidates.contains(plugin)) {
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
      if(!remote)await local.pause();
      if (!_owns(plugin.id, session)) throw const PluginException('cancelled');
      final previousId=_id,previousSession=_session;
      _generation++;
      _expiry?.cancel();_clearProgress();
      _state=null;_track=null;_clearQueuePages();
      _id = plugin.id; _label = plugin.manifest.name; _session = session;
      _failure = null;
      _selectionEvent(previousId,previousSession,false);
      _selectionEvent(_id,_session,true);
    } finally { _switching = false; _changed(); }
  }
  void selectLocal() {
    // A user can leave during an in-flight external command. Its completion
    // is rejected by the generation check; external side effects cannot be undone.
    if (_switching) throw const PluginException('busy');
    _resetLocal();
  }
  void _resetLocal(){
    final previousId=_id,previousSession=_session;
    _generation++;
    _expiry?.cancel();
    _clearProgress();
    _id = null; _label = null; _session = null;
    _state = null; _track = null; _failure = null;_clearQueuePages();_commandBatch=null;
    _changed(); // Never resumes local audio automatically.
    _selectionEvent(previousId,previousSession,false);
  }
  void _refresh() {
    final id = _id;
    if (id != null && _session != null && !_owns(id, _session)) {
      _resetLocal();
    }
  }
  void _invalidate(String failure, {required bool detach}) {
    if (!remote || _disposed) return;
    _generation++;
    _expiry?.cancel();
    _clearProgress();
    if (detach) _session = null;
    _failure = failure; _state = null; _track = null;_clearQueuePages();_commandBatch=null;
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
      // Keep ordinary commands inline. If the user selects more than the
      // actual bridge can carry, expose one temporary paged command input.
      var wireArgs=args;
      final tracks=args['tracks'];
      if(tracks is List<Map<String,Object?>>){
        try{manager.codec.encode({'kind':'provider','name':provider,'payload':{'operation':'command','action':action,'args':args}});}
        catch(_){
          final batchId='$_generation:${++_commandSerial}';
          _commandBatch=(id:batchId,generation:generation,tracks:tracks);
          wireArgs={...args}..remove('tracks');
          wireArgs['trackBatch']={'id':batchId,'total':tracks.length};
        }
      }
      final result = await manager.request(id, 'provider', provider,
        {'operation': 'command', 'action': action, 'args': wireArgs},
        executionBudget: const Duration(seconds: 10),
        stillValid: () => generation == _generation && _owns(id, session));
      if (generation != _generation || !_owns(id, session)) {
        throw const PluginException('cancelled');
      }
      if (result != true) throw const PluginException('target_command_rejected');
    } finally { _commandBatch=null;_busy = false; }
  }
  List<Map<String, Object?>> _refs(List<TrackRef> refs) {
    return refs.map((ref) => <String, Object?>{'sourceId': ref.sourceId, 'id': ref.id}).toList();
  }
  Future<void> play() => _route('play', {}, local.play);
  Future<void> pause() => _route('pause', {}, local.pause);
  Future<void> toggle() => remote ? (playing ? pause() : play()) : _route('toggle', {}, local.toggle);
  Future<void> next() => _route('next', {}, local.next);
  Future<void> previous() => _route('previous', {}, local.previous);
  Future<void> seek(Duration target) => _route('seek', {'positionMs': target.inMilliseconds}, () => local.seek(target));
  // Remote providers accept one command at a time. Preserve the release order
  // without letting a queued adjustment cross to a different playback device.
  Future<void> _routeLevel(
    String action,
    double value,
    Future<void> Function() runLocal,
  ) {
    if (!remote) return _route(action, {'value': value}, runLocal);
    final epoch = targetEpoch;
    return _remoteLevelWrites.synchronized(() async {
      if (epoch != targetEpoch || _disposed) return;
      await _route(action, {'value': value}, runLocal);
    });
  }

  Future<void> setSpeed(double value) =>
      _routeLevel('speed', value, () => local.setSpeed(value));
  Future<void> setVolume(double value) =>
      _routeLevel('volume', value, () => local.setVolume(value));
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
  Map<String,Object?> _queueIndexArgs(int index)=>{'index':index,
    if(remote&&_state?.queueRevision!=null)'revision':_state!.queueRevision};
  Future<void> jumpTo(int index) => _route('jumpTo', _queueIndexArgs(index), () => local.jumpTo(index));
  Future<void> removeAt(int index) => _route('removeAt', _queueIndexArgs(index), () => local.removeAt(index));
  Future<void> clearQueue() => _route('clearQueue', {}, local.clearQueue);
  @override
  void dispose() {
    _disposed = true;_clearQueuePages();_commandBatch=null;
    _expiry?.cancel();
    _clearProgress();
    plugins.playbackTargetAction=null;plugins.canPlaybackTargetAction=null;
    plugins.playbackControlAction=null;
    plugins.removeListener(_refresh);
    local.viewState.removeListener(_localView);
    local.removeListener(_localChanged);
    _view.dispose();
    super.dispose();
  }
}
