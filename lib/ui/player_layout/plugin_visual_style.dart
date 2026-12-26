import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/foundation.dart' show mapEquals,listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;

import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../plugins/plugin_player_styles.dart';
import '../../plugins/plugin_visual_binding.dart';
import '../../plugins/plugin_visual_animation.dart';
import '../../plugins/plugin_visual_structure.dart';
import '../../plugins/plugin_native_action.dart';
import '../../plugins/plugin_playback_target.dart';
import '../cover_art.dart';
import '../plugin_resource_image.dart';
import '../rotating_cover.dart';
import '../plugin_native_actions.dart';
import '../plugin_visual_text.dart';
import '../plugin_surface_visibility.dart';

// Keep the ListenableBuilder element when a surface is temporarily covered
// by an opaque page, without listening to playback ticks while it is hidden.
final _idleVisualUpdates = Listenable.merge(const <Listenable?>[]);

Color visualColor(BuildContext context, Object? value, Color fallback) {
  if (value is int) return Color(value);
  final c = Theme.of(context).colorScheme;
  return switch (value) {
    'primary' => c.primary, 'secondary' => c.secondary,
    'surface' => c.surface, 'onSurface' => c.onSurface,
    'primaryContainer' => c.primaryContainer,
    'secondaryContainer' => c.secondaryContainer,
    'onPrimary' => c.onPrimary, 'transparent' => Colors.transparent,
    _ => fallback,
  };
}

Object? _textValue(Map<String,Object> options,String key,String? state){
  if(state!=null){
    final override=options[state+key[0].toUpperCase()+key.substring(1)];
    if(override!=null)return override;
  }
  return options[key];
}

PluginTextEffects? pluginTextEffects(BuildContext context,Map<String,Object>? options,{String? state}){
  if(options==null)return null;
  Object? value(String key)=>_textValue(options,key,state);
  final raw=value('gradientColors');
  final width=(value('outlineWidth') as num?)?.toDouble()??0;
  if(raw is! List && width<=0)return null;
  final scheme=Theme.of(context).colorScheme;
  return PluginTextEffects(
    gradientColors:raw is List?List<Color>.unmodifiable(raw.map((c)=>visualColor(context,c,scheme.primary))):const [],
    angle:((value('gradientAngle') as num?)?.toDouble()??0)*math.pi/180,
    outlineWidth:width,outlineColor:visualColor(context,value('outlineColor'),scheme.surface));
}

/// Apply shared text properties while keeping the semantic content and actions.
TextStyle applyPluginTextStyle(BuildContext context, TextStyle base,
    Map<String,Object> options, {String? state}) {
  Object? value(String key)=>_textValue(options,key,state);
  double? number(String key) => (value(key) as num?)?.toDouble();
  final fallback = base.color ?? Theme.of(context).colorScheme.onSurface;
  final color = visualColor(context, value('color'), fallback);
  final opacity = number('opacity');
  final shadow = value('shadowColor'), blur = number('shadowBlur'),
      dx = number('shadowOffsetX'), dy = number('shadowOffsetY');
  return base.copyWith(
    color: opacity == null ? color : color.withValues(alpha: color.a * opacity),
    fontSize: number('fontSize'), height: number('lineHeight'),
    letterSpacing: number('letterSpacing'), wordSpacing: number('wordSpacing'),
    fontWeight: number('fontWeight')==null?null:FontWeight.values[(number('fontWeight')!/100).round().clamp(1,9).toInt()-1],
    fontStyle: value('italic')==null?null:value('italic')==true?FontStyle.italic:FontStyle.normal,
    decoration: switch(value('decoration')){
      'none'=>TextDecoration.none,'underline'=>TextDecoration.underline,
      'lineThrough'=>TextDecoration.lineThrough,'overline'=>TextDecoration.overline,_=>null,
    },
    decorationColor:value('decorationColor')==null?null:visualColor(context,value('decorationColor'),color),
    decorationThickness:number('decorationThickness'),
    shadows: shadow == null && blur == null && dx == null && dy == null
        ? null : [Shadow(color: visualColor(context, shadow, color),
            blurRadius: blur ?? 0, offset: Offset(dx ?? 0, dy ?? 0))],
  );
}

/// Shared layer renderer for cover, background and decoration. It owns no
/// playback action and never calls guest code. The native ticker is scoped to
/// a visible layer and paused when playback stops.
class PluginVisualLayers extends StatefulWidget {
  const PluginVisualLayers({
    super.key, required this.style, required this.app, required this.track,
    required this.preview, required this.playing, this.motion = true,
    this.strength = 1, this.speed = 1, this.pluginId,this.instanceId,
  });
  final PluginPlayerStyle style;
  final String? pluginId,instanceId;
  final SylphyApp app;
  final Track? track;
  final bool preview, playing, motion;
  final double strength, speed;
  @override
  State<PluginVisualLayers> createState()=>_PluginVisualLayersState();
}

/// An in-memory, one-use gesture continuation. It never belongs to a guest,
/// provider, persisted instance state, or animation lifecycle callback.
class _DeferredVisualCommand {
  _DeferredVisualCommand(this.name,this.action,this.target,this.session,
      {required this.fromDrag})
      :epoch=target.targetEpoch,queueEpoch=target.queueEpoch,
       ref=target.currentRef,index=target.snapshot.index,length=target.queueLength,
       tracks=List<String>.of(target.snapshot.tracks);
  final String name;
  final bool fromDrag;
  final PluginNativeAction action;
  final PluginPlaybackTarget target;
  final Object session;
  final int epoch,queueEpoch,index,length;
  final TrackRef? ref;
  final List<String> tracks;
  bool claimed=false;
  bool get current=>target.available && !target.switching &&
      epoch==target.targetEpoch && queueEpoch==target.queueEpoch &&
      length==target.queueLength &&
      ref==target.currentRef && index==target.snapshot.index &&
      listEquals(tracks,target.snapshot.tracks);
}

class _PluginVisualLayersState extends State<PluginVisualLayers> {
  Map<String,Object> _values={};
  Object? _session;
  Map<String,Object> _data={};
  Object? _dragOwner;
  Map<String,Object> _drag={};
  _DeferredVisualCommand? _deferred;
  void _cancelDeferred(){_deferred=null;}
  bool _canDefer(_DeferredVisualCommand command){
    final id=widget.pluginId;
    return mounted && _visible && !widget.preview && id!=null &&
        identical(command.session,_session) && identical(_session,_currentSession) &&
        identical(command.target,widget.app.playbackTarget) &&
        command.current && (ModalRoute.isCurrentOf(context)??true) &&
        widget.app.plugins.canNativeAction(id,command.session,command.action);
  }
  void _deferValue(String key,Object value,String name,PluginNativeAction action,bool fromDrag){
    final owner=_session;
    if(fromDrag && _dragOwner==null)return;
    // A real drag can end at the same state value as the preceding gesture.
    // Its release still owns a new one-use authorization; taps with an
    // unchanged state do not create a new continuation.
    if(owner==null || (!fromDrag && _values[key]==value))return;
    final command=_DeferredVisualCommand(name,action,widget.app.playbackTarget,owner,
        fromDrag:fromDrag);
    if(!_canDefer(command)){
      widget.app.diagnostics.record('plugin_visual','continuation_rejected');
      return;
    }
    widget.app.diagnostics.record('plugin_visual','continuation_armed');
    setState((){_values[key]=value;_deferred=command;});
    // Only a transition that actually starts during the gesture-triggered
    // rebuild may claim this authorization. Never leave an armed command.
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(identical(_deferred,command) && !command.claimed){
        _cancelDeferred();
        widget.app.diagnostics.record('plugin_visual','continuation_unclaimed');
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }
  Object? _claimDeferred(String? name,bool releaseOnly){
    final command=_deferred;
    if(command==null || command.claimed || name!=command.name ||
        (releaseOnly && !command.fromDrag) || !_canDefer(command))return null;
    command.claimed=true;
    widget.app.diagnostics.record('plugin_visual','continuation_claimed');
    return command;
  }
  void _settleDeferred(Object? token,bool completed){
    final command=_deferred;
    if(command==null || !identical(command,token))return;
    _cancelDeferred();
    if(completed && _canDefer(command)){
      widget.app.diagnostics.record('plugin_visual','continuation_dispatched');
      unawaited(PluginNativeActions.run(context,widget.app.plugins,
          widget.pluginId!,command.session,command.action));
    }else{
      widget.app.diagnostics.record('plugin_visual',
          completed?'continuation_invalidated':'continuation_cancelled');
    }
  }
  bool _dragChanged(Object owner,Map<String,Object>? values){
    if(!mounted)return false;
    if(values==null){
      if(!identical(_dragOwner,owner))return false;
      setState((){_dragOwner=null;_drag={};});
      return true;
    }
    if(widget.preview || !_visible || _session==null || !identical(_session,_currentSession))return false;
    if(_dragOwner!=null && !identical(_dragOwner,owner))return false;
    if(_dragOwner==null)_cancelDeferred();
    if(!identical(_dragOwner,owner) || !mapEquals(_drag,values)){
      setState((){_dragOwner=owner;_drag=values;});
    }
    return true;
  }
  bool _visible=false,_busy=false,_queued=false,_pending=false;
  Object? _declaration;
  SylphyApp? _listeningApp;
  int _generation=0;
  String _event='open';
  void _syncDataListeners(){
    final app=_visible && !widget.preview && !widget.style.data.isEmpty?widget.app:null;
    if(identical(app,_listeningApp))return;
    _stopDataListeners();
    if(app==null)return;
    _listeningApp=app;
    app.plugins.playerComponentRevision.addListener(_changed);
    app.plugins.uiInvalidations.addListener(_invalidated);
    _declaration=app.plugins.playerComponent(widget.pluginId,widget.style.id);
  }
  void _stopDataListeners(){
    final app=_listeningApp;
    _listeningApp=null;
    if(app==null)return;
    app.plugins.playerComponentRevision.removeListener(_changed);
    app.plugins.uiInvalidations.removeListener(_invalidated);
  }
  void _changed(){
    if(!mounted || widget.style.data.isEmpty)return;
    final declaration=widget.app.plugins.playerComponent(widget.pluginId,widget.style.id);
    if(identical(declaration,_declaration) && identical(_session,_currentSession))return;
    _declaration=declaration;
    setState((){_reset();_schedule('open');});
  }
  void _invalidated(){
    final id=widget.pluginId;
    final update=widget.app.plugins.uiInvalidations.latest;
    if(!mounted || !_visible || widget.preview || widget.style.data.isEmpty ||
        id==null || update?.matches(id,_currentSession,'component',widget.style.id)!=true)return;
    if(_busy){_pending=true;return;}
    if(_queued)return; // The queued open/track request already reads fresh data.
    _schedule('refresh');
  }
  void _schedule(String event){
    _generation++;_busy=false;_pending=false;_event=event;
    if(event!='refresh')_data={};
    if(!_visible || widget.preview || widget.style.data.isEmpty || _queued)return;
    _queued=true;
    WidgetsBinding.instance.addPostFrameCallback((_){
      _queued=false;
      if(mounted && _visible && !widget.preview)unawaited(_load());
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }
  Future<void> _load()async{
    final id=widget.pluginId,instance=widget.instanceId,session=_currentSession;
    if(id==null || instance==null || session==null || _busy || widget.style.data.isEmpty)return;
    final generation=++_generation;
    _busy=true;
    bool valid()=>mounted && _visible && !widget.preview && generation==_generation &&
        identical(session,_currentSession);
    final data=await widget.app.plugins.loadVisualData(pluginId:id,componentId:widget.style.id,
      instanceId:instance,event:_event,isCurrent:valid,
      parameters:{for(final field in widget.style.parameterFields)field.key:widget.style.parameterValue(field)});
    if(!valid())return;
    setState((){_busy=false;if(data!=null)_data=data;});
    if(_pending)_schedule('refresh');
  }
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    final visible=pluginSurfaceVisible(context);
    if(_visible!=visible){_cancelDeferred();_visible=visible;_dragOwner=null;_drag={};_syncDataListeners();_schedule('open');}
  }
  @override
  void dispose(){_cancelDeferred();_generation++;_stopDataListeners();super.dispose();}
  Object? get _currentSession=>widget.pluginId==null?null:
      widget.app.plugins.uiSession(widget.pluginId!);
  void _reset() {
    _cancelDeferred();
    _values=Map.of(widget.style.state);
    _dragOwner=null;_drag={};
    _session=_currentSession;
  }
  @override
  void initState(){super.initState();_reset();}
  @override
  void didUpdateWidget(covariant PluginVisualLayers old){
    super.didUpdateWidget(old);
    _syncDataListeners();
    if(old.pluginId!=widget.pluginId || old.style.id!=widget.style.id ||
        !identical(old.app,widget.app) || !mapEquals(old.style.state,widget.style.state) ||
        !identical(_session,_currentSession)){_reset();_schedule('open');}
    else if(old.preview!=widget.preview || old.instanceId!=widget.instanceId){_cancelDeferred();_dragOwner=null;_drag={};_schedule('open');}
    else if(old.track?.ref!=widget.track?.ref &&
        widget.app.plugins.canRefreshComponentOnTrack(widget.pluginId,widget.style.id))_schedule('trackChanged');
    else if(!mapEquals(old.style.parameterValues,widget.style.parameterValues))_schedule('refresh');
  }
  @override
  Widget build(BuildContext context){
    if(!identical(_session,_currentSession)){_reset();_schedule('open');}
    final session=_session;
    return _PluginVisualRenderer(
      style:widget.style,app:widget.app,track:widget.track,preview:widget.preview,
      playing:widget.playing,motion:widget.motion,strength:widget.strength,
      speed:widget.speed,pluginId:widget.pluginId,session:session,
      values:Map.unmodifiable(_values),data:Map.unmodifiable(_data),
      drag:Map.unmodifiable(_drag),dragChanged:_dragChanged,
      deferValue:_deferValue,cancelDeferred:_cancelDeferred,
      claimDeferred:_claimDeferred,settleDeferred:_settleDeferred,
      setValue:(key,value){
        if(!mounted || widget.preview || session==null ||
            !identical(session,_currentSession) || !identical(session,_session) ||
            !(ModalRoute.isCurrentOf(context)??true))return;
        if(_values[key]==value)return;
        setState(()=>_values[key]=value);
      },
    );
  }
}

class _PluginVisualRenderer extends StatelessWidget {
  const _PluginVisualRenderer({required this.style,required this.app,required this.track,
    required this.preview,required this.playing,required this.motion,required this.strength,
    required this.speed,required this.pluginId,required this.session,
    required this.values,required this.setValue,required this.data,
    required this.drag,required this.dragChanged,required this.deferValue,
    required this.cancelDeferred,required this.claimDeferred,required this.settleDeferred});
  final PluginPlayerStyle style;
  final SylphyApp app;
  final Track? track;
  final String? pluginId;
  final Object? session;
  final bool preview,playing,motion;
  final double strength,speed;
  final Map<String,Object> values,data,drag;
  final bool Function(Object,Map<String,Object>?) dragChanged;
  final void Function(String,Object) setValue;
  final void Function(String,Object,String,PluginNativeAction,bool) deferValue;
  final VoidCallback cancelDeferred;
  final Object? Function(String?,bool) claimDeferred;
  final void Function(Object?,bool) settleDeferred;
  bool get interactive=>style.target==PlayerStyleTarget.component && !preview && session!=null;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !interactive,
    child: LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth, height = bounds.maxHeight;
      if (!width.isFinite || !height.isFinite || width <= 0 || height <= 0) {
        return const SizedBox.shrink();
      }
      // TickerMode stops hidden clocks without switching their configuration
      // to disabled (which would reset phase and remount animated children).
      final animate = motion && !preview;
      return _layers(context, style.layers, width, height, animate,
        {...data,...style.parameterScope,...drag,for(final entry in values.entries) 'state.${entry.key}':entry.value},clip: Clip.hardEdge);
    }),
  );

  Widget _layers(BuildContext context, List<PluginVisualLayer> nodes,
      double width, double height, bool animate, Map<String,Object> scope,
      {Clip clip = Clip.none}) => Stack(
    fit: StackFit.expand,
    clipBehavior: clip,
    children: [
      for (final (i, layer) in nodes.indexed)
        Positioned(
          key: ValueKey((style.id, i, layer.kind)),
          left: layer.x * width, top: layer.y * height,
          width: layer.width * width, height: layer.height * height,
          child: _mediaLayer(context, layer, layer.width * width, layer.height * height, animate,scope),
        ),
    ],
  );

  bool get canReadQueue => !preview && pluginId!=null && session!=null &&
      app.plugins.canReadVisualQueue(pluginId!,session!);

  Widget _mediaLayer(BuildContext context,PluginVisualLayer l,double w,double h,
      bool animate,Map<String,Object> scope) {
    final source=l.media;
    if(source==null)return _layer(context,l,w,h,animate,scope);
    final target=app.playbackTarget;
    return ListenableBuilder(
      listenable:preview || !pluginSurfaceVisible(context)?_idleVisualUpdates:
          Listenable.merge([target.viewState,if(source.index.usesPlayback)target,app.plugins]),
      builder:(context,_) {
        if(preview || !pluginSurfaceVisible(context) || !canReadQueue ||
            !target.available || target.switching) {
          return _layer(context,l,w,h,animate,scope,selectedMedia:true);
        }
        final raw=source.index.evaluate((name)=>_lookup(name,w,h,scope));
        final snap=target.snapshot;
        final index=raw is num && raw.isFinite && raw.abs()<=9007199254740991
            ? raw.truncate()+(source.relative?snap.index:0):null;
        if(index==null || index<0 || index>=target.queueLength) {
          return _layer(context,l,w,h,animate,scope,selectedMedia:true);
        }
        // Local queue identity is the actual reference at the requested index.
        // Remote pages carry an epoch and target generation. Current remote
        // media may be republished without a new queue revision.
        // Becoming the current entry must not replace the queue-media
        // subtree or release its decoded artwork. Published metadata is
        // an update to that same entry, not a different widget identity.
        final current = target.current;
        final published = index == snap.index && current != null &&
                current.ref == target.currentRef
            ? current
            : null;
        final key = (target, target.targetEpoch, target.queueEpoch, index,
            target.remote ? null : snap.tracks[index]);
        return _VisualQueueMedia(
          key: ValueKey(key), target: target, index: index,
          published: published,
          builder:(context,media)=>_layer(context,l,w,h,animate,scope,
              selectedMedia:true,media:media));
      });
  }

  Object? _lookup(String name, double w, double h, Map<String,Object> scope) {
    if(scope.containsKey(name))return scope[name];
    final target = app.playbackTarget;
    final duration = target.duration.inMilliseconds;
    return switch (name) {
      'interaction.dragging'=>false,
      'interaction.dx'=>0.0,
      'interaction.dy'=>0.0,
      'interaction.progress'=>duration>0?(target.position.inMilliseconds/duration).clamp(0.0,1.0):null,
      'interaction.volume'=>(target.volume/100).clamp(0.0,1.0),
      'queue.index' => canReadQueue && target.available && target.queueLength>0?target.snapshot.index:null,
      'queue.length' => canReadQueue && target.available?target.queueLength:null,
      'playback.playing' => target.playing,
      'playback.hasDuration' => duration > 0,
      'playback.positionMs' => target.position.inMilliseconds,
      'playback.durationMs' => duration > 0 ? duration : null,
      'playback.progress' => duration > 0
          ? (target.position.inMilliseconds / duration).clamp(0.0, 1.0) : null,
      'playback.speed' => target.speed,
      'playback.volume' => target.volume,
      'layout.width' => w, 'layout.height' => h,
      _ => null,
    };
  }

  double _bound(PluginVisualLayer l, String key, double fallback, double w, double h,
      Map<String,Object> scope) {
    final value = l.bindings[key]?.evaluate((name) => _lookup(name,w,h,scope));
    if (value is! num || !value.isFinite) return fallback;
    final range = visualBoundRanges[key]!;
    return value.clamp(range.$1,range.$2).toDouble();
  }

  String _time(Duration value) {
    final seconds = math.max(0,value.inSeconds);
    final hours = seconds ~/ 3600;
    final minutes = (seconds ~/ 60) % 60;
    final tail = (seconds % 60).toString().padLeft(2,'0');
    return hours > 0 ? '$hours:${minutes.toString().padLeft(2,'0')}:$tail' : '$minutes:$tail';
  }

  Widget _layer(BuildContext context, PluginVisualLayer l, double w, double h, bool animate,
      Map<String,Object> scope,{bool selectedMedia=false,Track? media}) {
    final displayTrack=selectedMedia?media:track;
    final side = math.min(w,h);
    final colors = l.colors.map((v) => visualColor(context,v,Colors.transparent)).toList();
    final radius = BorderRadius.circular(side*l.radius);
    final shape = l.kind == 'ellipse' || l.kind == 'ring';
    final Gradient? gradient = colors.length <= 1 ? null : l.radial
        ? RadialGradient(colors: colors)
        : LinearGradient(colors: colors, transform: GradientRotation(l.angle * math.pi / 180));
    Widget child;
    if (l.kind == 'group') {
      final repeat=l.repeat;
      Widget copies(){
        if(repeat==null)return _layers(context,l.children,w,h,animate,scope);
        final rows=repeat.source==null?null:scope[repeat.source] as List<Map<String,Object>>?;
        final raw=repeat.source!=null?(rows?.length??0):repeat.count!.evaluate((name)=>_lookup(name,w,h,scope));
        final count=raw is num && raw.isFinite
            ? raw.clamp(0,repeat.limit).floor() : 0;
        return Stack(fit:StackFit.expand,clipBehavior:Clip.none,children:[
          for(var i=0;i<count;i++) KeyedSubtree(key:ValueKey(i),
            child:_layers(context,l.children,w,h,animate,{
              for(final e in scope.entries)if(!e.key.startsWith('repeat.item.'))e.key:e.value,
              if(rows!=null)for(final e in rows[i].entries)'repeat.item.${e.key}':e.value,
              'repeat.index':i,'repeat.count':count,
              'repeat.fraction':count<=1?0.0:i/(count-1),
            })),
        ]);
      }
      final content=repeat?.count?.usesPlayback==true && !preview
          ? ListenableBuilder(
              listenable:pluginSurfaceVisible(context)?app.playbackTarget:_idleVisualUpdates,
              builder:(_,_)=>copies())
          : copies();
      child = l.circular ? ClipOval(child: content)
          : l.radius > 0 ? ClipRRect(borderRadius: radius, child: content) : content;
    } else if (l.kind == 'artwork') {
      final current = displayTrack;
      final art = current == null
          ? ColoredBox(color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Center(child: Icon(Icons.album_outlined)))
          : FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge,
              child: SizedBox.square(dimension: math.max(w,h),
                child: CoverArt(app:app,track:current,size:math.max(w,h),borderRadius:0)));
      child = l.circular ? ClipOval(child: art)
          : ClipRRect(borderRadius: radius, child: art);
    } else if (l.kind == 'text') {
      String value() => switch (l.bind) {
        'track.title' => displayTrack?.title ?? '',
        'track.artist' => displayTrack?.artist ?? '',
        'track.album' => displayTrack?.album ?? '',
        'playback.positionText' => _time(app.playbackTarget.position),
        'playback.durationText' => app.playbackTarget.duration > Duration.zero
            ? _time(app.playbackTarget.duration) : '—',
        _ => (scope[l.bind] as String?) ?? l.text ?? '',
      };
      final align = switch (l.textAlign) {
        'left' => TextAlign.left, 'right' => TextAlign.right,
        'start' => TextAlign.start, 'end' => TextAlign.end, _ => TextAlign.center,
      };
      final alignment = switch (align) {
        TextAlign.left => Alignment.centerLeft,
        TextAlign.right => Alignment.centerRight,
        TextAlign.start => AlignmentDirectional.centerStart,
        TextAlign.end => AlignmentDirectional.centerEnd,
        _ => Alignment.center,
      };
      Widget label() => Align(alignment: alignment, child: PluginVisualText(value(),
        effects:pluginTextEffects(context,l.textStyle),
        style: applyPluginTextStyle(context, TextStyle(fontSize: 20, color: colors.first), l.textStyle),
        textAlign: align, maxLines: l.maxLines, overflow: TextOverflow.ellipsis));
      child = (l.bind?.startsWith('playback.') ?? false) && !preview
          ? ListenableBuilder(
              listenable: pluginSurfaceVisible(context)?app.playbackTarget:_idleVisualUpdates,
              builder: (_, _) => label())
          : label();
    } else if (l.kind == 'image') {
      final id = pluginId;
      final session = id == null ? null : app.plugins.uiSession(id);
      final pixels = math.max(w, h) * MediaQuery.devicePixelRatioOf(context);
      final decodeSide = pixels <= 256 ? 256 : pixels <= 512 ? 512 : pixels <= 1024 ? 1024 : 2048;
      final fit = switch (l.fit) {
        'cover' => BoxFit.cover, 'fill' => BoxFit.fill, _ => BoxFit.contain,
      };
      final image = id == null || session == null || l.asset == null
          ? const SizedBox.expand()
          : PluginResourceImage.asset(service: app.plugins, pluginId: id,
              session: session, assetPath: l.asset!, width: w, height: h,
              fit: fit, decodeSide: decodeSide);
      child = l.circular ? ClipOval(child: image) : ClipRRect(borderRadius: radius, child: image);
    } else if (l.kind == 'path') {
      child = CustomPaint(painter: _VisualPathPainter(l, colors, gradient,
          visualColor(context, l.strokeColor, colors.first)));
    } else if (l.kind == 'ring') {
      child = const SizedBox.expand(); // ring painter receives the resolved progress below
    } else {
      child = DecoratedBox(decoration: BoxDecoration(
        shape: shape ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: shape ? null : radius,
        color: gradient == null ? colors.first : null,
        gradient: gradient,
      ));
    }
    final content = child;
    final live = !preview && pluginSurfaceVisible(context);
    Widget hitTarget(Widget content){
      Widget passive()=>l.kind=='group'?content:IgnorePointer(child:content);
      if(l.gestures.isEmpty || !interactive)return passive();
      final id=pluginId,owner=session;
      if(id==null || owner==null)return passive();
      bool canRun(VisualTap gesture) {
        final action = gesture.nativeAction??gesture.deferred?.action;
        return action == null || app.plugins.canNativeAction(id, owner, action);
      }
      VisualTap? allowed(VisualTap? gesture) =>
          gesture != null && gesture.leaves.any(canRun) ? gesture : null;
      final tap=allowed(l.onTap),long=allowed(l.onLongPress),drag=allowed(l.onDrag);
      if(tap==null && long==null && drag==null)return passive();
      bool current()=>context.mounted && (ModalRoute.isCurrentOf(context)??true) &&
          identical(app.plugins.uiSession(id),owner);
      Map<String,Object> coordinates(_VisualGestureSample sample)=>{
        'gesture.x':(sample.local.dx/w).clamp(0.0,1.0),
        'gesture.y':(sample.local.dy/h).clamp(0.0,1.0),
        'gesture.dx':sample.delta.dx,
        'gesture.dy':sample.delta.dy,
        'gesture.velocityX':sample.velocity.dx,
        'gesture.velocityY':sample.velocity.dy,
      };
      Object? Function(String) lookup(_VisualGestureSample sample) {
        // Preview data is output, not feedback into the same drag expression.
        final eventScope={for(final e in scope.entries)
          if(!e.key.startsWith('interaction.'))e.key:e.value,...coordinates(sample)};
        return (name)=>_lookup(name,w,h,eventScope);
      }
      void run(VisualTap gesture,_VisualGestureSample sample,{bool fromDrag=false}){
        if(!current())return;
        final read=lookup(sample);
        final selected=gesture.resolve(read);
        if(selected==null || !canRun(selected)){
          app.diagnostics.record('plugin_visual','gesture_no_authorized_action');
          return;
        }
        cancelDeferred();
        final value=selected.value?.evaluate(read);
        final action=selected.nativeAction;
        if(action!=null){
          if(selected.value!=null && (value is! num || !value.isFinite))return;
          final request=selected.value==null?action:PluginNativeAction(action.kind,action.id,
              value:(value as num).clamp(0.0,1.0).toDouble());
          unawaited(PluginNativeActions.run(context,app.plugins,id,owner,request));
        }else if(value!=null){
          final after=selected.deferred;
          if(after==null){setValue(selected.key!,value);return;}
          final argument=after.value?.evaluate(read);
          if(after.value!=null && (argument is! num || !argument.isFinite))return;
          final request=after.value==null?after.action:PluginNativeAction(
              after.action.kind,after.action.id,value:(argument as num).clamp(0.0,1.0).toDouble());
          deferValue(selected.key!,value,after.transition,request,fromDrag);
        }
      }
      Map<String,Object>? previewAt(_VisualGestureSample sample){
        if(!current() || drag==null || !drag.leaves.any(canRun))return null;
        final read=lookup(sample);
        final candidate=drag.resolve(read);
        final selected=candidate!=null && canRun(candidate)?candidate:null;
        final action=selected?.nativeAction;
        final value=selected?.value==null?action?.value:selected!.value!.evaluate(read);
        final coord=coordinates(sample);
        return {'interaction.dragging':true,
          'interaction.x':coord['gesture.x']!,
          'interaction.y':coord['gesture.y']!,
          'interaction.dx':sample.delta.dx,
          'interaction.dy':sample.delta.dy,
          if(value is num && value.isFinite)...{
            'interaction.value':value,
            if(action?.kind==PluginNativeActionKind.seek)'interaction.progress':value.clamp(0.0,1.0),
            if(action?.kind==PluginNativeActionKind.volume)'interaction.volume':value.clamp(0.0,1.0),
          }};
      }
      final center=_VisualGestureSample(Offset(w/2,h/2));
      return Semantics(
        button:tap!=null,label:tap?.label??long?.label??drag?.label,
        onTap:tap==null?null:()=>run(tap,center),
        onLongPress:long==null?null:()=>run(long,center),
        child:_VisualGestureSurface(
          target:app.playbackTarget,session:owner,axis:l.dragAxis,
          enabled:drag!=null,previewAt:previewAt,previewChanged:dragChanged,
          onCommit:drag==null?null:(position)=>run(drag,position,fromDrag:true),
          onTapUp:tap==null?null:(details)=>run(tap,_VisualGestureSample(details.localPosition)),
          onLongPressStart:long==null?null:(details)=>run(long,_VisualGestureSample(details.localPosition)),
          child:content));
    }

    Curve curveFor(String name) => switch (name) {
      'easeIn' => Curves.easeIn, 'easeOut' => Curves.easeOut,
      'easeInOut' => Curves.easeInOut, 'easeInOutCubic' => Curves.easeInOutCubic,
      'easeInCubic' => Curves.easeInCubic, 'easeOutCubic' => Curves.easeOutCubic,
      _ => Curves.linear,
    };
    Widget decorated(Widget content, {double? phase,
        Map<String,double> transitioned=const {}}) {
      double property(String key,double fallback) {
        final bound = transitioned[key] ?? _bound(l,key,fallback,w,h,scope);
        if (phase == null) return bound;
        final animation = l.animation!;
        final curve = curveFor(animation.curve);
        return animation.sample(key,phase,curve.transform) ?? bound;
      }
      if (l.kind == 'ring') {
        content = CustomPaint(painter: _RingPainter(colors.first,l.stroke,
            property('progress',l.progress)));
      }
      final opacity = property('opacity',l.opacity);
      final alpha = l.kind == 'group' || (l.kind == 'artwork' && style.target == PlayerStyleTarget.cover)
          ? opacity : opacity * strength;
      final anchor = Alignment(l.anchorX * 2 - 1,l.anchorY * 2 - 1);
      final rotation = property('rotation',l.rotation);
      final scaled = Transform.scale(
        scaleX: property('scaleX',l.scaleX),scaleY: property('scaleY',l.scaleY),
        alignment: anchor, child: Opacity(opacity: alpha.clamp(0.0,1.0).toDouble(),
          child: hitTarget(content)));
      final rotated = Transform.rotate(angle: rotation*math.pi/180,
          alignment: anchor, child: scaled);
      return Transform.translate(
        offset: Offset(property('translateX',l.translateX)*w,property('translateY',l.translateY)*h),
        child: rotated);
    }
    void lifecycle(VisualTap? action) {
      if(action==null || !interactive || !context.mounted ||
          !pluginSurfaceVisible(context) || !(ModalRoute.isCurrentOf(context)??true) ||
          !identical(app.plugins.uiSession(pluginId!),session))return;
      final read=(String name)=>_lookup(name,w,h,scope);
      final selected=action.resolve(read);
      final value=selected?.value?.evaluate(read);
      if(selected?.key!=null && value!=null)setValue(selected!.key!,value);
    }
    // Retarget existing Flutter tweens from their current values. During a
    // recognized drag the selected bindings are immediate; release can ease
    // back to the next bound value. No guest execution on animation ticks.
    Widget withTransitions(Widget content, {double? phase}) {
      final entries=l.transitions.entries.toList(growable:false);
      double fallback(String key)=>switch(key){
        'opacity'=>l.opacity,'rotation'=>l.rotation,'scaleX'=>l.scaleX,
        'scaleY'=>l.scaleY,'translateX'=>l.translateX,'translateY'=>l.translateY,
        'progress'=>l.progress,_=>0.0,
      };
      Widget buildAt(int index,Map<String,double> values,Widget content){
        if(index==entries.length)return decorated(content,phase:phase,transitioned:values);
        final entry=entries[index],key=entry.key,spec=entry.value;
        final target=preview?fallback(key):_bound(l,key,fallback(key),w,h,scope);
        final enabled=animate && live && scope['interaction.dragging']!=true;
        return _VisualPropertyTransition(
          key:ValueKey('transition:$key'),
          target:target,
          active:live && scope['interaction.dragging']!=true,
          duration:Duration(milliseconds:enabled?(spec.durationMs/speed).round():0),
          curve:curveFor(spec.curve),child:content,
          onStart:()=>lifecycle(spec.onStart),
          onComplete:()=>lifecycle(spec.onComplete),
          onCancel:()=>lifecycle(spec.onCancel),
          claim:(releaseOnly)=>claimDeferred(spec.id,releaseOnly),settle:settleDeferred,
          builder:(value,child)=>buildAt(index+1,{...values,key:value},child),
        );
      }
      return buildAt(0,const {},content);
    }
    Widget active(Widget content) {
      final visible = l.bindings['visible']?.evaluate((name)=>_lookup(name,w,h,scope));
      if (visible == false) return const SizedBox.shrink();
      final animation = l.animation;
      final isPlaying = app.playbackTarget.playing;
      if (animation != null) {
        return _VisualTimeline(
          animation: animation,speed:speed,enabled:animate,
          running: animation.trigger == 'visible' || isPlaying,
          child:content,
          builder:(content,phase)=>withTransitions(content,phase:phase));
      }
      content = withTransitions(content);
      final period = Duration(milliseconds: (l.period * 1000 / speed).round());
      final anchor = Alignment(l.anchorX * 2 - 1,l.anchorY * 2 - 1);
      if (l.motion == 'rotate') {
        return RotatingCover(enabled:animate,playing:isPlaying,period:period,alignment:anchor,child:content);
      }
      if (l.motion == 'pulse') {
        return _PulseLayer(enabled:animate && isPlaying,period:period,child:content);
      }
      return content;
    }
    // Put the gesture inside the visibility gate; a hidden node cannot act.
    Widget render(Widget content) {
      final visible=l.bindings['visible']?.evaluate((name)=>_lookup(name,w,h,scope));
      return visible==false ? const SizedBox.shrink() : active(content);
    }
    return !preview && (l.bindings.values.any((e)=>e.usesPlayback) ||
        l.motion != 'none' || l.animation?.trigger == 'playing')
        ? ListenableBuilder(listenable:live?app.playbackTarget:_idleVisualUpdates,
            child:content,builder:(_,child)=>render(child!))
        : render(content);
  }
}

/// A layer requests only its selected entry. Its identity is the
/// target/queue/index key above, not whether the entry is currently playing.
/// Keep the same image subtree while authoritative current metadata arrives.
class _VisualQueueMedia extends StatefulWidget {
  const _VisualQueueMedia({
    super.key,
    required this.target,
    required this.index,
    required this.published,
    required this.builder,
  });
  final PluginPlaybackTarget target;
  final int index;
  final Track? published;
  final Widget Function(BuildContext, Track?) builder;
  @override
  State<_VisualQueueMedia> createState() => _VisualQueueMediaState();
}

class _VisualQueueMediaState extends State<_VisualQueueMedia> {
  late Track? _published = widget.published;
  late final Future<Track?> _entry = _published != null
      ? Future<Track?>.value(_published)
      : widget.target.queueEntry(widget.index);

  @override
  void didUpdateWidget(covariant _VisualQueueMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the last published metadata when the same entry leaves the
    // current position. A new entry/revision gets a fresh keyed state.
    if (widget.published != null) _published = widget.published;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Track?>(
    future: _entry,
    builder: (context, snapshot) =>
        widget.builder(context, _published ?? snapshot.data),
  );
}

/// Lifecycle of a bound property. Initial mount is not a transition.
/// No periodic guest calls; callbacks are delivered outside build.
class _VisualPropertyTransition extends StatefulWidget {
  const _VisualPropertyTransition({super.key,required this.target,required this.active,
    required this.duration,required this.curve,required this.child,
    required this.builder,required this.onStart,required this.onComplete,
    required this.onCancel,required this.claim,required this.settle});
  final double target;
  final bool active;
  final Duration duration;
  final Curve curve;
  final Widget child;
  final Widget Function(double,Widget) builder;
  final VoidCallback onStart,onComplete,onCancel;
  final Object? Function(bool releaseOnly) claim;
  final void Function(Object?,bool) settle;
  @override
  State<_VisualPropertyTransition> createState()=>_VisualPropertyTransitionState();
}
class _VisualPropertyTransitionState extends State<_VisualPropertyTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  late double _from, _to;
  Curve _curve = Curves.linear;
  int _generation = 0;
  bool _running = false;
  Object? _token;

  double get _value => _from + (_to - _from) * _curve.transform(_clock.value);

  @override
  void initState() {
    super.initState();
    _from = _to = widget.target;
    _clock = AnimationController(vsync: this, value: 1)
      ..addStatusListener(_status);
  }

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.completed && _running) {
      _finish(_generation);
    }
  }

  void _cancelToken() {
    final token = _token;
    _token = null;
    if (token != null) widget.settle(token, false);
  }

  void _post(VoidCallback callback, int generation) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation) callback();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _snap(double target) {
    _clock.stop();
    _from = _to = target;
    _curve = Curves.linear;
    // Keep the same AnimatedBuilder and its child subtree. A drag sample
    // must not remount image leases, queue lookups, or gesture recognizers.
    _clock.value = 1;
  }

  @override
  void didUpdateWidget(covariant _VisualPropertyTransition old) {
    super.didUpdateWidget(old);
    if (!widget.active) {
      final cancelled = _running;
      if (old.active || cancelled || _token != null) {
        _running = false;
        final generation = ++_generation;
        _cancelToken();
        if (cancelled) _post(widget.onCancel, generation);
      }
      _snap(widget.target);
      return;
    }
    // A short drag can begin and end between two Flutter builds. Its
    // release is still a real gesture, but this transition never observed
    // active=false. Only an idle, explicitly named transition may consume
    // that release with zero remaining distance; never attach to an
    // unrelated running animation.
    final unchanged = old.active && old.target == widget.target;
    Object? releaseToken;
    if (unchanged) {
      if (_running || _token != null) return;
      releaseToken = widget.claim(true);
      if (releaseToken == null) return;
    }
    final from = _value;
    final cancelled = _running;
    _clock.stop();
    _running = false;
    _cancelToken();
    // A release at the exact destination has no remaining visual distance.
    // It can still complete the explicitly authorized gesture continuation.
    final token = releaseToken ?? widget.claim(false);
    if (!old.active && old.target == widget.target && token == null) return;
    _token = token;
    final generation = ++_generation;
    _running = true;
    _from = from;
    _to = widget.target;
    _curve = widget.curve;
    final immediate = widget.duration == Duration.zero || from == _to;
    _post(() {
      if (cancelled) widget.onCancel();
      widget.onStart();
      if (immediate) _finish(generation);
    }, generation);
    if (immediate) {
      // Complete after the start callback, not from a synchronous status
      // notification while the widget tree is still being updated.
      _running = false;
      _snap(_to);
      _running = true;
    } else {
      _clock.duration = widget.duration;
      _clock.forward(from: 0);
    }
  }

  void _finish(int generation) {
    if (!mounted || generation != _generation || !_running) return;
    _running = false;
    _post(() {
      final token = _token;
      _token = null;
      if (token != null) widget.settle(token, true);
      widget.onComplete();
    }, generation);
  }

  @override
  void dispose() {
    _cancelToken();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    child: widget.child,
    builder: (_, child) => widget.builder(_value, child!),
  );
}

/// Local preview only: never send remote commands until a successful release.
/// Capture the target/track identity when the gesture is recognized.
class _VisualGestureSample {
  const _VisualGestureSample(this.local, {this.delta=Offset.zero,
    this.velocity=Offset.zero});
  final Offset local, delta, velocity;
}

class _VisualGestureSurface extends StatefulWidget {
  const _VisualGestureSurface({required this.target,required this.session,
    required this.axis,required this.enabled,required this.previewAt,
    required this.previewChanged,required this.onCommit,required this.onTapUp,
    required this.onLongPressStart,required this.child});
  final PluginPlaybackTarget target;
  final Object session;
  final String axis;
  final bool enabled;
  final Map<String,Object>? Function(_VisualGestureSample) previewAt;
  final bool Function(Object,Map<String,Object>?) previewChanged;
  final void Function(_VisualGestureSample)? onCommit;
  final GestureTapUpCallback? onTapUp;
  final GestureLongPressStartCallback? onLongPressStart;
  final Widget child;
  @override
  State<_VisualGestureSurface> createState()=>_VisualGestureSurfaceState();
}
class _VisualGestureSurfaceState extends State<_VisualGestureSurface>{
  Object? _owner;
  int? _epoch;
  TrackRef? _track;
  Offset _origin=Offset.zero;
  _VisualGestureSample? _lastSample;
  PluginPlaybackTarget? _target;
  bool _valid()=>_owner!=null && widget.enabled && identical(_target,widget.target) &&
      _epoch==widget.target.targetEpoch && _track==widget.target.currentRef &&
      widget.target.available && !widget.target.switching;
  void _targetChanged(){if(!_valid())_cancel();}
  void _cancel({bool deferred=false}){
    final owner=_owner;
    if(owner==null)return;
    _owner=null;
    _lastSample=null;
    _target?.removeListener(_targetChanged);
    _target=null;
    final notify=widget.previewChanged;
    if(deferred){
      WidgetsBinding.instance.addPostFrameCallback((_)=>notify(owner,null));
      WidgetsBinding.instance.ensureVisualUpdate();
    }else{notify(owner,null);}
  }
  void _start(DragStartDetails details){
    _cancel();
    if(!widget.enabled || !widget.target.available || widget.target.switching)return;
    _owner=Object();
    _target=widget.target;
    _epoch=widget.target.targetEpoch;
    _track=widget.target.currentRef;
    _target!.addListener(_targetChanged);
    _origin=details.globalPosition;
    _update(_VisualGestureSample(details.localPosition));
  }
  void _update(_VisualGestureSample point){
    if(!_valid()){_cancel();return;}
    final data=widget.previewAt(point);
    if(data==null){_cancel();return;}
    if(!widget.previewChanged(_owner!,data)){_cancel();return;}
    _lastSample=point;
  }
  void _end(DragEndDetails details){
    // Release carries velocity; position is the last accepted pointer
    // sample, in the same coordinate system as the visible drag preview.
    // Do not depend on a final coordinate from a transformed hit target.
    final last=_lastSample;
    if(last==null){_cancel();return;}
    final sample=_VisualGestureSample(last.local,
        delta:last.delta,velocity:details.velocity.pixelsPerSecond);
    final data=_valid()?widget.previewAt(sample):null;
    if(data!=null && widget.previewChanged(_owner!,data)){
      widget.onCommit?.call(sample);
    }
    _cancel();
  }
  @override
  void didUpdateWidget(covariant _VisualGestureSurface old){
    super.didUpdateWidget(old);
    if(!identical(old.session,widget.session)||old.axis!=widget.axis||!_valid())_cancel(deferred:true);
  }
  @override
  void dispose(){_cancel(deferred:true);super.dispose();}
  @override
  Widget build(BuildContext context){
    final horizontal=widget.enabled && widget.axis=='horizontal';
    final vertical=widget.enabled && widget.axis=='vertical';
    return GestureDetector(excludeFromSemantics:true,behavior:HitTestBehavior.opaque,
      dragStartBehavior:DragStartBehavior.down,
      onTapUp:widget.onTapUp,onLongPressStart:widget.onLongPressStart,
      onHorizontalDragStart:horizontal?_start:null,
      onHorizontalDragUpdate:horizontal?(d)=>_update(_VisualGestureSample(d.localPosition,delta:d.globalPosition-_origin)):null,
      onHorizontalDragEnd:horizontal?_end:null,
      onHorizontalDragCancel:horizontal?()=>_cancel():null,
      onVerticalDragStart:vertical?_start:null,
      onVerticalDragUpdate:vertical?(d)=>_update(_VisualGestureSample(d.localPosition,delta:d.globalPosition-_origin)):null,
      onVerticalDragEnd:vertical?_end:null,
      onVerticalDragCancel:vertical?()=>_cancel():null,
      child:widget.child);
  }
}

/// A single clock per animated node; multiple properties sample the same
/// normalized phase. Pausing retains the phase, including the return leg.
class _VisualTimeline extends StatefulWidget {
  const _VisualTimeline({required this.animation,required this.speed,
    required this.enabled,required this.running,required this.child,required this.builder});
  final VisualAnimation animation;
  final double speed;
  final bool enabled,running;
  final Widget child;
  final Widget Function(Widget,double?) builder;
  @override
  State<_VisualTimeline> createState()=>_VisualTimelineState();
}
class _VisualTimelineState extends State<_VisualTimeline> with SingleTickerProviderStateMixin {
  late final _clock=AnimationController(vsync:this,duration:_duration,
      animationBehavior:AnimationBehavior.preserve);
  Duration get _duration=>Duration(milliseconds:math.max(1,
      (widget.animation.durationMs*(widget.animation.repeat=='pingPong'?2:1)/widget.speed).round()));
  void _sync() {
    if (!widget.enabled || !widget.running || !TickerMode.of(context)) {
      _clock.stop();
      return;
    }
    if (_clock.isAnimating) return;
    if (widget.animation.repeat=='once') {
      if (_clock.value < 1) _clock.forward();
    } else {
      _clock.repeat();
    }
  }
  @override
  void didChangeDependencies(){super.didChangeDependencies();_sync();}
  @override
  void didUpdateWidget(covariant _VisualTimeline old){
    super.didUpdateWidget(old);
    if (old.animation.signature != widget.animation.signature) {
      _clock.stop();
      _clock.value=0;
      _clock.duration=_duration;
    } else if (old.speed != widget.speed) {
      _clock.stop();
      _clock.duration=_duration;
    }
    _sync();
  }
  @override
  void dispose(){_clock.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AnimatedBuilder(
    animation:_clock,child:widget.child,
    builder:(_,child){
      if (!widget.enabled) return widget.builder(child!,null);
      final value=_clock.value;
      final phase=widget.animation.repeat=='pingPong'
          ? (value<=.5?value*2:(1-value)*2) : value;
      return widget.builder(child!,phase);
    });
}

class _VisualPathPainter extends CustomPainter {
  const _VisualPathPainter(this.layer, this.colors, this.gradient, this.strokeColor);
  final PluginVisualLayer layer;
  final List<Color> colors;
  final Gradient? gradient;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final command in layer.path) {
      double x(int i) => (command[i] as double) * size.width;
      double y(int i) => (command[i] as double) * size.height;
      switch (command.first) {
        case 'M': path.moveTo(x(1), y(2));
        case 'L': path.lineTo(x(1), y(2));
        case 'Q': path.quadraticBezierTo(x(1), y(2), x(3), y(4));
        case 'C': path.cubicTo(x(1), y(2), x(3), y(4), x(5), y(6));
        case 'A': path.arcToPoint(Offset(x(6), y(7)),
          radius: Radius.elliptical(x(1), y(2)), rotation: command[3] as double,
          largeArc: command[4] == 1, clockwise: command[5] == 1);
        case 'Z': path.close();
      }
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (layer.pathPaint != 'stroke') {
      final fill = Paint()..color = colors.first;
      if (gradient != null) fill.shader = gradient!.createShader(Offset.zero & size);
      canvas.drawPath(path, fill);
    }
    if (layer.pathPaint != 'fill') {
      canvas.drawPath(path, Paint()..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = layer.stroke * size.shortestSide
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VisualPathPainter oldDelegate) =>
      oldDelegate.layer != layer || oldDelegate.gradient != gradient ||
      oldDelegate.strokeColor != strokeColor || oldDelegate.colors.first != colors.first;
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color,this.stroke,this.progress);
  final Color color;
  final double stroke, progress;
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.shortestSide * stroke;
    if (width <= 0) return;
    final bounds = (Offset.zero & size).deflate(width/2);
    final paint = Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=width;
    if (progress >= 1) { canvas.drawOval(bounds,paint); }
    else if (progress > 0) { canvas.drawArc(bounds,-math.pi/2,2*math.pi*progress,false,paint); }
  }
  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.stroke != stroke || old.progress != progress;
}

class _PulseLayer extends StatefulWidget {
  const _PulseLayer({required this.enabled,required this.period,required this.child});
  final bool enabled;
  final Duration period;
  final Widget child;
  @override
  State<_PulseLayer> createState() => _PulseLayerState();
}
class _PulseLayerState extends State<_PulseLayer> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync:this,duration:widget.period);
  void sync() {
    if (widget.enabled && TickerMode.of(context)) {
      if (!controller.isAnimating) controller.repeat(reverse:true);
    } else {
      controller.stop();
      // Muted tickers are a temporary visibility change, not an explicit
      // disable. Preserve the phase while a full page covers this surface.
      if (!widget.enabled) controller.value = 1;
    }
  }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); sync(); }
  @override
  void didUpdateWidget(_PulseLayer old) {
    super.didUpdateWidget(old);
    if (old.period != widget.period) { controller.stop(); controller.duration=widget.period; }
    sync();
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin:.45,end:1).animate(controller), child:widget.child);
}
