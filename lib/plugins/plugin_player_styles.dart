import 'plugin_package_archive.dart';
import 'plugin_failures.dart';
import 'plugin_visual_binding.dart';
import 'plugin_visual_animation.dart';
import 'plugin_visual_structure.dart';
import 'plugin_visual_data.dart';
import 'plugin_configuration.dart';

/// Static, validated visual contributions. No guest code runs in a paint or
/// animation callback. All values are JSON and belong to the approved package.
enum PlayerStyleTarget { cover, background, progress, controls, decoration, component, text }

class PluginVisualLayer {
  const PluginVisualLayer({
    required this.kind, required this.x, required this.y, required this.width,
    required this.height, required this.colors, required this.opacity,
    required this.radius, required this.stroke, required this.angle,
    required this.motion, required this.period, required this.radial,
    required this.rotation,
    required this.circular,
    this.asset, this.media, this.fit = 'contain', this.path = const [],
    this.pathPaint = 'fill', this.strokeColor,
    this.children = const [], this.anchorX = .5, this.anchorY = .5,
    this.scaleX = 1, this.scaleY = 1,
    this.text, this.bind, this.textStyle = const {},
    this.textAlign = 'center', this.maxLines = 2,
    this.bindings = const {}, this.translateX = 0, this.translateY = 0, this.progress = 1,
    this.animation, this.transitions = const {}, this.repeat,
    this.onTap, this.onLongPress, this.onDrag,
    this.dragAxis='horizontal',
  });
  final String kind, motion;
  final double x, y, width, height, opacity, radius, stroke, angle, period, rotation;
  final List<Object> colors;
  final bool radial, circular;
  final String? asset;
  final VisualMediaSource? media;
  final String fit, pathPaint;
  final List<List<Object>> path;
  final Object? strokeColor;
  final List<PluginVisualLayer> children;
  final double anchorX, anchorY, scaleX, scaleY;
  final String? text, bind;
  final Map<String,Object> textStyle;
  final String textAlign;
  final int maxLines;
  final Map<String,VisualExpression> bindings;
  final VisualAnimation? animation;
  final Map<String, VisualTransition> transitions;
  final VisualRepeat? repeat;
  final VisualTap? onTap,onLongPress,onDrag;
  final String dragAxis;
  Iterable<VisualTap> get gestures sync* {
    if(onTap!=null)yield onTap!;
    if(onLongPress!=null)yield onLongPress!;
    if(onDrag!=null)yield onDrag!;
  }
  bool get usesQueue => media!=null || bindings.values.any((e)=>e.usesQueue) ||
      repeat?.count?.usesQueue==true || gestures.any((g)=>g.usesQueue) ||
      transitions.values.any((t)=>t.events.any((e)=>e.usesQueue));
  final double translateX, translateY, progress;
  bool get usesPlayback => bindings.values.any((e) => e.usesPlayback) ||
      (bind?.startsWith('playback.') ?? false);
  Iterable<PluginVisualLayer> get descendants sync* {
    yield this;
    for (final child in children) {
      yield* child.descendants;
    }
  }

  factory PluginVisualLayer.parse(Object? raw, {int depth = 0,
      Map<String,bool> scope = const {}, Set<String> textScope=const {},
      Map<String,Map<String,String>> collections=const {}}) {
    if (depth > 16) throw const FormatException('视觉图层嵌套过深');
    final m = _object(raw);
    _keys(m, {'kind','x','y','width','height','colors','opacity','radius',
      'stroke','angle','motion','period','radial','circular','rotation',
      'asset','media','fit','path','pathPaint','strokeColor','children','anchorX','anchorY','scaleX','scaleY',
      'text','bind','textStyle','textAlign','maxLines','bindings','translateX','translateY','progress','animation','transitions','repeat','onTap','onLongPress','onDrag','dragAxis'});
    final kind = _choice(m['kind'], {'rect','ellipse','ring','artwork','image','path','group','text'}, 'rect');
    final x = _number(m['x'], 0, 1, 0);
    final y = _number(m['y'], 0, 1, 0);
    final w = _number(m['width'], .001, 1, 1);
    final h = _number(m['height'], .001, 1, 1);
    if (x + w > 1.000001 || y + h > 1.000001) {
      throw const FormatException('样式图层超出范围');
    }
    final rawColors = m['colors'] ?? ['primary'];
    if (rawColors is! List || rawColors.isEmpty || rawColors.length > 8) {
      throw const FormatException('样式颜色无效');
    }
    String? asset;
    if (kind == 'image') {
      final value = m['asset'];
      if (value is! String || !isPluginAssetPath(value) ||
          !RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false).hasMatch(value)) {
        throw const FormatException('图片资源无效');
      }
      asset = value;
    } else if (m.containsKey('asset') || m.containsKey('fit')) {
      throw const FormatException('非图片图层不能引用图片');
    }
    final commands = kind == 'path' ? _parseVisualPath(m['path']) : const <List<Object>>[];
    if (kind != 'path' && (m.containsKey('path') || m.containsKey('pathPaint') ||
        m.containsKey('strokeColor'))) {
      throw const FormatException('非路径图层不能声明路径');
    }
    final repeat = m['repeat'] == null ? null : VisualRepeat.parse(m['repeat'],scope,collections);
    if (repeat != null && kind != 'group') throw const FormatException('重复模板必须是图层组');
    final row=collections[repeat?.source]??const <String,String>{};
    final childScope = repeat == null ? scope : <String,bool>{
      for(final e in scope.entries)if(!e.key.startsWith('repeat.item.'))e.key:e.value,
      'repeat.index':false,'repeat.count':false,'repeat.fraction':false,
      for(final e in row.entries)if(e.value!='string')'repeat.item.${e.key}':e.value=='boolean'};
    final childText=repeat==null?textScope:{
      for(final key in textScope)if(!key.startsWith('repeat.item.'))key,
      for(final e in row.entries)if(e.value=='string')'repeat.item.${e.key}'};
    final rawChildren = m['children'];
    var children = const <PluginVisualLayer>[];
    if (kind == 'group') {
      if (rawChildren is! List || rawChildren.isEmpty || rawChildren.length > 128) {
        throw const FormatException('图层组缺少有效子节点');
      }
      children = List.unmodifiable(rawChildren.indexed.map(
        (entry) => pluginFormatAt('children[${entry.$1}]', () =>
          PluginVisualLayer.parse(entry.$2, depth: depth + 1, scope: childScope,
            textScope:childText,collections:collections))));
    } else if (rawChildren != null) {
      throw const FormatException('非组图层不能声明子节点');
    }
    String? text, bind;
    var textStyle = const <String,Object>{};
    if (kind == 'text') {
      final rawText = m['text'], rawBind = m['bind'];
      if ((rawText == null) == (rawBind == null) ||
          (rawText != null && (rawText is! String || rawText.length > 4096)) ||
          (rawBind != null && !visualTextSources.contains(rawBind) && !textScope.contains(rawBind))) {
        throw const FormatException('文字图层内容或绑定无效');
      }
      text = rawText as String?;
      bind = rawBind as String?;
      textStyle = _parseTextOptions(m['textStyle'] ?? const {}, states: false);
    } else if (['text','bind','textStyle','textAlign','maxLines'].any(m.containsKey)) {
      throw const FormatException('非文字图层不能声明文字属性');
    }
    final media = m['media']==null?null:VisualMediaSource.parse(m['media'],scope);
    if (media!=null && kind!='artwork' &&
        !(kind=='text' && const {'track.title','track.artist','track.album'}.contains(bind))) {
      throw const FormatException('媒体来源需要封面或曲目文字图层');
    }
    final rawMaxLines = m['maxLines'] ?? 2;
    if (rawMaxLines is! int || rawMaxLines < 1 || rawMaxLines > 20) {
      throw const FormatException('文字行数无效');
    }
    if (kind != 'ring' && m.containsKey('progress')) {
      throw const FormatException('只有圆环支持进度');
    }
    final bindings = parseVisualBindings(m['bindings'], kind, scope: scope);
    final onTap = m['onTap'] == null ? null : VisualTap.parse(m['onTap'],scope);
    final onLongPress=m['onLongPress']==null?null:VisualTap.parse(m['onLongPress'],scope);
    final onDrag=m['onDrag']==null?null:VisualTap.parse(m['onDrag'],scope);
    final dragAxis=_choice(m['dragAxis'],{'horizontal','vertical'},'horizontal');
    if(onDrag==null && m.containsKey('dragAxis'))throw const FormatException('缺少拖动动作');
    final animation = m['animation'] == null ? null : VisualAnimation.parse(m['animation'],kind);
    final motion = _choice(m['motion'], {'none','rotate','pulse'}, 'none');
    if (animation != null && (motion != 'none' ||
        animation.tracks.keys.any(bindings.containsKey))) {
      throw const FormatException('同一属性不能同时绑定数据与关键帧，关键帧不能与预设动画混用');
    }
    final transitions = parseVisualTransitions(m['transitions'], bindings,
      declared: m.containsKey('transitions'),scope:scope,
      legacyRotation: animation == null &&
          bindings['rotation']?.isDiscretePlaybackValue == true);
    return PluginVisualLayer(
      animation: animation, transitions: transitions, bindings: bindings, repeat: repeat, onTap: onTap,
      onLongPress:onLongPress,onDrag:onDrag,dragAxis:dragAxis,
      translateX: _number(m['translateX'], -4, 4, 0),
      translateY: _number(m['translateY'], -4, 4, 0),
      progress: _number(m['progress'], 0, 1, 1),
      text: text, bind: bind, textStyle: textStyle,
      textAlign: _choice(m['textAlign'], {'left','center','right','start','end'}, 'center'),
      maxLines: rawMaxLines,
      asset: asset, media: media, fit: _choice(m['fit'], {'contain','cover','fill'}, 'contain'),
      path: commands, pathPaint: _choice(m['pathPaint'], {'fill','stroke','both'}, 'fill'),
      strokeColor: m['strokeColor'] == null ? null : _color(m['strokeColor']),
      children: children,
      anchorX: _number(m['anchorX'], 0, 1, .5),
      anchorY: _number(m['anchorY'], 0, 1, .5),
      scaleX: _number(m['scaleX'], .01, 4, 1),
      scaleY: _number(m['scaleY'], .01, 4, 1),
      kind: kind, x: x, y: y, width: w, height: h,
      colors: List.unmodifiable(rawColors.map(_color)),
      opacity: _number(m['opacity'], 0, 1, 1),
      radius: _number(m['radius'], 0, .5, 0),
      stroke: _number(m['stroke'], .001, .5, .01),
      angle: _number(m['angle'], -360, 360, 0),
      rotation: _number(m['rotation'], -360, 360, 0),
      motion: motion,
      period: _number(m['period'], 1, 120, 20),
      radial: _bool(m['radial'], false),
      circular: _bool(m['circular'], false),
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind, 'x': x, 'y': y, 'width': width, 'height': height,
    'colors': colors, 'opacity': opacity, 'radius': radius, 'stroke': stroke,
    'angle': angle, 'rotation': rotation, 'motion': motion, 'period': period, 'radial': radial,
    'circular': circular, 'anchorX': anchorX, 'anchorY': anchorY,
    'scaleX': scaleX, 'scaleY': scaleY,
    'translateX': translateX, 'translateY': translateY,
    if (kind == 'ring') 'progress': progress,
    if (bindings.isNotEmpty) 'bindings': bindings.map((k,v) => MapEntry(k,v.toJson())),
    if (animation != null) 'animation': animation!.toJson(),
    if (transitions.isNotEmpty || bindings['rotation']?.isDiscretePlaybackValue == true)
      'transitions': transitions.map((k,v) => MapEntry(k,v.toJson())),
    if (repeat != null) 'repeat': repeat!.toJson(),
    if (onTap != null) 'onTap': onTap!.toJson(),
    if(onLongPress!=null)'onLongPress':onLongPress!.toJson(),
    if(onDrag!=null)...{'onDrag':onDrag!.toJson(),'dragAxis':dragAxis},
    if (asset != null) ...{'asset': asset, 'fit': fit},
    if (media != null) 'media': media!.toJson(),
    if (kind == 'path') ...{'path': path, 'pathPaint': pathPaint,
      if (strokeColor != null) 'strokeColor': strokeColor},
    if (kind == 'group') 'children': children.map((child) => child.toJson()).toList(),
    if (kind == 'text') ...{
      if (text != null) 'text': text, if (bind != null) 'bind': bind,
      if (textStyle.isNotEmpty) 'textStyle': textStyle,
      'textAlign': textAlign, 'maxLines': maxLines,
    },
  };
}

/// Normalized coordinates relative to this node. A segment budget protects
/// native path construction; it is not a limit on package asset declarations.
List<List<Object>> _parseVisualPath(Object? raw) {
  if (raw is! List || raw.isEmpty || raw.length > 4096) {
    throw const FormatException('路径指令无效');
  }
  const arity = {'M': 2, 'L': 2, 'Q': 4, 'C': 6, 'A': 7, 'Z': 0};
  final result = <List<Object>>[];
  for (final command in raw) {
    if (command is! List || command.isEmpty || command.first is! String) {
      throw const FormatException('路径指令无效');
    }
    final op = command.first as String;
    if (arity[op] != command.length - 1 || (result.isEmpty && op != 'M')) {
      throw const FormatException('路径指令无效');
    }
    final values = <Object>[op];
    for (var i = 1; i < command.length; i++) {
      final v = command[i];
      if (v is! num || !v.isFinite ||
          v.abs() > (op == 'A' && i == 3 ? 360 : 16) ||
          (op == 'A' && (i == 1 || i == 2) && v <= 0) ||
          (op == 'A' && (i == 4 || i == 5) && v != 0 && v != 1)) {
        throw const FormatException('路径坐标无效');
      }
      values.add(v.toDouble());
    }
    result.add(List.unmodifiable(values));
  }
  return List.unmodifiable(result);
}

class PluginStyleParameter {
  const PluginStyleParameter(this.path,this.label,this.value,{this.min,this.max});
  final String path,label;
  final Object value;
  final double? min,max;
  bool get isColor => min == null;
}
const _layerRanges = <String,(double,double)>{
  'opacity':(0,1),'radius':(0,.5),'stroke':(.001,.5),
  'angle':(-360,360),'rotation':(-360,360),'period':(1,120),
  'anchorX':(0,1),'anchorY':(0,1),'scaleX':(.01,4),'scaleY':(.01,4),
  'translateX':(-4,4),'translateY':(-4,4),'progress':(0,1),
};
const _optionRanges = <String,(double,double)>{
  'thickness':(1,12),'thumbRadius':(0,12),'amplitude':(0,8),
  'wavelength':(12,64),'segmentLength':(2,48),'segmentGap':(1,24),
  'radius':(0,64),'iconScale':(.3,.8),
};
const _optionColors = {'activeColor','inactiveColor','thumbColor','fill','foreground'};

/// Shared text properties with optional state overrides.
const _textRanges = <String,(double,double)>{
  'fontSize': (6,160), 'lineHeight': (.8,3), 'letterSpacing': (-4,20),
  'wordSpacing': (-4,30), 'opacity': (0,1), 'shadowBlur': (0,40),
  'shadowOffsetX': (-32,32), 'shadowOffsetY': (-32,32),
  'fontWeight': (100,900), 'decorationThickness': (.1,5),
  'gradientAngle': (-360,360), 'outlineWidth': (0,8),
};
const _textColors = {'color','shadowColor','decorationColor','outlineColor'};
const _textOther = {'italic','decoration','gradientColors'};
const _textStates = ['active','past','future'];
String _stateKey(String state, String key) =>
    state + key[0].toUpperCase() + key.substring(1);
final _textStateRanges = <String,(double,double)>{
  ..._textRanges,
  'transitionMs': (0,2000),
  for (final state in _textStates)
    for (final entry in _textRanges.entries) _stateKey(state, entry.key): entry.value,
};
final _textStateColors = <String>{
  ..._textColors,
  for (final state in _textStates)
    for (final key in _textColors) _stateKey(state, key),
};
Map<String,Object> _parseTextOptions(Object? raw, {required bool states}) {
  final input = _object(raw);
  final ranges = states ? _textStateRanges : _textRanges;
  final colors = states ? _textStateColors : _textColors;
  final other={..._textOther,if(states) for(final state in _textStates)
    for(final key in _textOther)_stateKey(state,key)};
  _keys(input, {...ranges.keys, ...colors,...other});
  Object extra(String key,Object? raw){
    if(key=='italic'||key.endsWith('Italic'))return _bool(raw,false);
    if(key=='decoration'||key.endsWith('Decoration'))return _choice(raw,
      {'none','underline','lineThrough','overline'},'none');
    if(raw is! List || raw.length<2 || raw.length>8)throw const FormatException('文字渐变颜色无效');
    return List<Object>.unmodifiable(raw.map(_color));
  }
  return Map.unmodifiable({
    for (final entry in ranges.entries)
      if (input.containsKey(entry.key))
        entry.key: _number(input[entry.key], entry.value.$1, entry.value.$2, entry.value.$1),
    for (final key in colors)
      if (input.containsKey(key)) key: _color(input[key]),
    for(final key in other)
      if(input.containsKey(key)) key:extra(key,input[key]),
  });
}

class PluginPlayerStyle {
  const PluginPlayerStyle({
    required this.id, required this.label, required this.target,
    required this.layers, required this.options, required this.editable,
    this.state = const {},this.data=VisualDataSchema.empty,
    this.parameterFields=const [],this.parameterValues=const {},
  });
  final String id, label;
  final PlayerStyleTarget target;
  final List<PluginVisualLayer> layers;
  final Map<String, Object> options;
  final Map<String,String> editable;
  final Map<String,Object> state;
  final VisualDataSchema data;
  final List<PluginConfigField> parameterFields;
  final Map<String,Object> parameterValues;
  Object parameterValue(PluginConfigField field)=>parameterValues[field.key]??field.initial;
  Map<String,Object> get parameterScope=>{
    for(final field in parameterFields) 'params.${field.key}':parameterValue(field),
    for(final field in parameterFields)if(field.type=='select')
      'params.${field.key}.index':field.options.keys.toList().indexOf(parameterValue(field) as String),
  };
  String? text(String key) => options[key] as String?;
  double? number(String key) => options[key] as double?;
  Object? color(String key) => options[key];

  Map<String, Object?> toJson() => {
    'label': label, 'target': target.name,
    if (layers.isNotEmpty) 'layers': layers.map((l) => l.toJson()).toList(),
    if (options.isNotEmpty) 'options': options,
    if (editable.isNotEmpty) 'editable': editable,
    if (state.isNotEmpty) 'state': state,
    if(!data.isEmpty)'data':data.toJson(),
    if(parameterFields.isNotEmpty)'parameters':parameterFields.map((field)=>field.toJson()).toList(),
  };

  factory PluginPlayerStyle.parse(String id, Object? raw) {
    final m = _object(raw);
    _keys(m, {'label','target','layers','options','editable','state','data','parameters'});
    final label = m['label'];
    if (label is! String || label.trim().isEmpty || label.length > 80) {
      throw const FormatException('样式名称无效');
    }
    final target = PlayerStyleTarget.values.where((v) => v.name == m['target']).firstOrNull;
    if (target == null) throw const FormatException('样式目标无效');
    final rawLayers = m['layers'] ?? const [];
    // A bound on live native painting/animation work, not on package entries.
    if (rawLayers is! List || rawLayers.length > 128) {
      throw const FormatException('样式图层过多');
    }
    final state = parseVisualState(m['state']);
    if (state.isNotEmpty && target != PlayerStyleTarget.component) {
      throw const FormatException('只有独立组件拥有实例状态');
    }
    final data=VisualDataSchema.parse(m['data']);
    if(!data.isEmpty && target!=PlayerStyleTarget.component)throw const FormatException('只有独立组件拥有数据 Provider');
    final parameters=PluginConfigField.parseList(m['parameters']);
    if(parameters.any((field)=>!VisualDataSchema.name(field.key))){
      throw const FormatException('视觉参数名称或数量无效');
    }
    if(parameters.isNotEmpty && const {PlayerStyleTarget.progress,PlayerStyleTarget.controls,PlayerStyleTarget.text}.contains(target)){
      throw const FormatException('具名绑定参数需要图层样式');
    }
    final scope = {...data.numericScope,for(final entry in state.entries) 'state.${entry.key}':entry.value is bool,
      for(final field in parameters)if(field.type=='boolean'||field.type=='integer')'params.${field.key}':field.type=='boolean',
      for(final field in parameters)if(field.type=='select')'params.${field.key}.index':false};
    final textScope={...data.textScope,for(final field in parameters)
      if(field.type=='text'||field.type=='select')'params.${field.key}'};
    final layers = rawLayers.indexed.map((entry) =>
        pluginFormatAt('layers[${entry.$1}]', () => PluginVisualLayer.parse(
          entry.$2,scope:scope,textScope:textScope,collections:data.collections))).toList();
    final nodes = layers.expand((layer) => layer.descendants).toList();
    if (target != PlayerStyleTarget.component && nodes.any((l)=>l.gestures.isNotEmpty)) {
      throw const FormatException('原生样式不能拦截交互');
    }
    // A continuation must identify exactly one transition in this instance.
    final named=<String>{};
    void checkNames(PluginVisualLayer layer,{bool repeated=false}){
      for(final transition in layer.transitions.values){
        final id=transition.id;
        if(id!=null && (repeated || !named.add(id))){
          throw const FormatException('具名过渡必须在实例内唯一且不可重复展开');
        }
      }
      for(final child in layer.children){
        checkNames(child,repeated:repeated || (layer.repeat?.limit??1)>1);
      }
    }
    for(final layer in layers){checkNames(layer);}
    for(final node in nodes){
      for(final gesture in node.gestures.expand((g)=>g.leaves)){
        final after=gesture.deferred;
        if(after!=null && !named.contains(after.transition)){
          throw const FormatException('延迟动作引用未知过渡');
        }
      }
    }
    // Count the maximum expanded workload, not merely the templates.
    var count=0,paths=0,expressions=0,frames=0;
    void budget(PluginVisualLayer layer) {
      count++;
      paths+=layer.path.length;
      expressions+=layer.bindings.values.fold<int>(0,(n,e)=>n+e.cost)
          +(layer.repeat?.count?.cost??0)+(layer.media?.index.cost??0)+
          layer.gestures.fold<int>(0,(n,g)=>n+g.cost)+
          layer.transitions.values.fold<int>(0,(n,t)=>n+t.events.fold<int>(0,(m,e)=>m+e.cost));
      frames+=layer.animation?.cost??0;
      if(count>128 || paths>4096 || expressions>4096 || frames>4096) {
        throw const FormatException('样式绘制预算不足');
      }
      for(var i=0;i<(layer.repeat?.limit??1);i++) {
        for(final child in layer.children) { budget(child); }
      }
    }
    for(final layer in layers) { budget(layer); }
    if ((target == PlayerStyleTarget.cover ||
         target == PlayerStyleTarget.background ||
         target == PlayerStyleTarget.decoration ||
         target == PlayerStyleTarget.component) && layers.isEmpty) {
      throw const FormatException('样式缺少图层');
    }
    if (target == PlayerStyleTarget.cover &&
        !nodes.any((l) => l.kind == 'artwork')) {
      throw const FormatException('封面样式缺少封面图层');
    }
    if (target == PlayerStyleTarget.progress || target == PlayerStyleTarget.controls ||
        target == PlayerStyleTarget.text) {
      if (layers.isNotEmpty) throw const FormatException('控件样式使用原生绘制参数');
    }
    final input = _object(m['options'] ?? const <String,Object?>{});
    final options = <String,Object>{};
    switch (target) {
      case PlayerStyleTarget.progress:
        _keys(input, {'track','activeColor','inactiveColor','thumbColor',
          'thickness','thumbRadius','amplitude','wavelength','segmentLength','segmentGap'});
        if (input.containsKey('track')) options['track'] = _choice(input['track'],
          {'classic','wave','segmented','one','hyper'}, 'classic');
        for (final k in ['activeColor','inactiveColor','thumbColor']) {
          if (input.containsKey(k)) options[k] = _color(input[k]);
        }
        for (final (k,min,max) in [
          ('thickness',1.0,12.0),('thumbRadius',0.0,12.0),
          ('amplitude',0.0,8.0),('wavelength',12.0,64.0),
          ('segmentLength',2.0,48.0),('segmentGap',1.0,24.0),
        ]) {
          if (input.containsKey(k)) options[k] = _number(input[k],min,max,min);
        }
      case PlayerStyleTarget.controls:
        _keys(input, {'fill','foreground','radius','iconScale','icons'});
        for (final k in ['fill','foreground']) {
          if (input.containsKey(k)) options[k] = _color(input[k]);
        }
        if (input.containsKey('radius')) options['radius'] = _number(input['radius'],0,64,24);
        if (input.containsKey('iconScale')) options['iconScale'] = _number(input['iconScale'],.3,.8,.56);
        if (input.containsKey('icons')) options['icons'] = _choice(input['icons'],
          {'rounded','outlined','sharp'}, 'rounded');
      case PlayerStyleTarget.text:
        options.addAll(_parseTextOptions(input, states: true));
      case PlayerStyleTarget.cover:
      case PlayerStyleTarget.background:
      case PlayerStyleTarget.decoration:
      case PlayerStyleTarget.component:
        _keys(input, const {});
    }
    final editable = <String,String>{};
    for (final entry in _object(m['editable'] ?? const <String,Object?>{}).entries) {
      final label = entry.value;
      if (label is! String || label.trim().isEmpty || label.length > 80) {
        throw const FormatException('样式参数名称无效');
      }
      editable[entry.key] = label;
    }
    final result = PluginPlayerStyle(id:id,label:label,target:target,
      layers:List.unmodifiable(layers),options:Map.unmodifiable(options),
      editable:Map.unmodifiable(editable),state:state,data:data,parameterFields:parameters);
    for (final entry in editable.entries) {
      if (result._parameter(entry.key, entry.value) == null) {
        throw const FormatException('样式参数绑定无效');
      }
    }
    return result;
  }

  PluginStyleParameter? _parameter(String path,String label) {
    final parts = path.split('.');
    if(parts.length==3 && parts[0]=='options' && target==PlayerStyleTarget.text &&
        (parts[1]=='gradientColors'||parts[1].endsWith('GradientColors'))){
      final colors=options[parts[1]],index=int.tryParse(parts[2]);
      if(colors is List && index!=null && index>=0 && index<colors.length){
        return PluginStyleParameter(path,label,colors[index] as Object);
      }
    }
    if (parts.length == 2 && parts[0] == 'options') {
      final value = options[parts[1]];
      if (value == null) return null;
      final range = _optionRanges[parts[1]] ??
          (target == PlayerStyleTarget.text ? _textStateRanges[parts[1]] : null);
      if (range != null) return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
      if (_optionColors.contains(parts[1]) ||
          (target == PlayerStyleTarget.text && _textStateColors.contains(parts[1]))) {
        return PluginStyleParameter(path,label,value);
      }
    }
    if (parts.length >= 3 && parts[0] == 'layers') {
      var list = layers;
      var offset = 1;
      PluginVisualLayer? layer;
      while (true) {
        if (offset >= parts.length - 1) return null;
        final index = int.tryParse(parts[offset]);
        if (index == null || index < 0 || index >= list.length) return null;
        layer = list[index];
        offset++;
        if (parts[offset] != 'children') break;
        list = layer.children;
        offset++;
      }
      if (layer == null || offset >= parts.length) return null;
      if (parts.length == offset + 1) {
        final range = _layerRanges[parts[offset]];
        final value = layer.toJson()[parts[offset]];
        if (range != null && value is num) {
          return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
        }
        if (parts[offset] == 'strokeColor' && value != null) {
          return PluginStyleParameter(path,label,value);
        }
      } else if(parts.length==offset+3 && parts[offset]=='textStyle' && parts[offset+1]=='gradientColors' && layer.kind=='text'){
        final colors=layer.textStyle['gradientColors'],index=int.tryParse(parts[offset+2]);
        if(colors is List && index!=null && index>=0 && index<colors.length){
          return PluginStyleParameter(path,label,colors[index] as Object);
        }
      } else if (parts.length == offset + 2 && parts[offset] == 'textStyle' && layer.kind == 'text') {
        final key = parts[offset + 1];
        final value = layer.textStyle[key];
        if (value == null) return null;
        final range = _textRanges[key];
        if (range != null) return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
        if (_textColors.contains(key)) return PluginStyleParameter(path,label,value);
      } else if (parts.length == offset + 2 && parts[offset] == 'colors') {
        final i = int.tryParse(parts[offset + 1]);
        if (i != null && i >= 0 && i < layer.colors.length) {
          return PluginStyleParameter(path,label,layer.colors[i]);
        }
      }
    }
    return null;
  }
  List<PluginStyleParameter> get parameters => [
    for (final entry in editable.entries) _parameter(entry.key,entry.value)!,
  ];

  // Weak keys follow the layout override map lifetime. A snapshot comparison
  // also handles callers that mutate a map in place. No unbounded strong cache.
  static final _resolved=Expando<({PluginPlayerStyle declaration,Map<String,Object> values,PluginPlayerStyle result})>();
  PluginPlayerStyle resolve(Map<String,Object> values) {
    if (values.isEmpty || (editable.isEmpty && parameterFields.isEmpty)) return this;
    final cached=_resolved[values];
    if(cached!=null && identical(cached.declaration,this) && cached.values.length==values.length &&
        values.entries.every((e)=>cached.values[e.key]==e.value))return cached.result;
    final result=_resolve(values);
    _resolved[values]=(declaration:this,values:Map.unmodifiable(values),result:result);
    return result;
  }

  PluginPlayerStyle _resolve(Map<String,Object> values) {
    final json = toJson();
    Map<String,Object> mutableOptions(Map<String,Object> input)=>{
      for(final e in input.entries)e.key:e.value is List?List<Object>.of((e.value as List).cast<Object>()):e.value};
    Map<String,Object?> mutableLayer(PluginVisualLayer layer) {
      final json = layer.toJson();
      json['colors'] = List<Object>.of(layer.colors);
      if (layer.textStyle.isNotEmpty) json['textStyle'] = mutableOptions(layer.textStyle);
      if (layer.children.isNotEmpty) {
        json['children'] = layer.children.map(mutableLayer).toList();
      }
      return json;
    }
    final layerJson = layers.map(mutableLayer).toList();
    final optionJson = mutableOptions(options);
    for (final parameter in parameters) {
      final value = values[parameter.path];
      if (value == null) continue;
      Object checked;
      try {
        checked = parameter.isColor ? _color(value)
            : _number(value,parameter.min!,parameter.max!,parameter.min!);
      } on FormatException {
        continue; // A plugin update may invalidate an old override.
      }
      final parts = parameter.path.split('.');
      if (parts[0] == 'options') {
        if(parts.length==3){(optionJson[parts[1]] as List<Object>)[int.parse(parts[2])]=checked;}
        else {optionJson[parts[1]] = checked;}
      } else {
        var offset = 1;
        var layer = layerJson[int.parse(parts[offset++])];
        while (parts[offset] == 'children') {
          layer = (layer['children'] as List<Map<String,Object?>>)[int.parse(parts[offset + 1])];
          offset += 2;
        }
        if (parts[offset] == 'colors') {
          (layer['colors'] as List<Object>)[int.parse(parts[offset + 1])] = checked;
        } else if (parts[offset] == 'textStyle') {
          final textStyle=layer['textStyle'] as Map<String,Object>;
          if(parts.length==offset+3){(textStyle[parts[offset+1]] as List<Object>)[int.parse(parts[offset+2])]=checked;}
          else{textStyle[parts[offset+1]]=checked;}
        } else {
          layer[parts[offset]] = checked;
        }
      }
    }
    json['layers'] = layerJson;
    json['options'] = optionJson;
    // Imported/stale overrides must never make the surface fail to build.
    PluginPlayerStyle resolved;
    try { resolved=PluginPlayerStyle.parse(id,json); }
    on FormatException { resolved=this; }
    final named=<String,Object>{};
    for(final field in parameterFields){
      final value=values['params.${field.key}'];
      if(field.accepts(value))named[field.key]=value!;
    }
    return PluginPlayerStyle(id:resolved.id,label:resolved.label,target:resolved.target,
      layers:resolved.layers,options:resolved.options,editable:resolved.editable,state:resolved.state,
      data:resolved.data,parameterFields:resolved.parameterFields,parameterValues:Map.unmodifiable(named));
  }
}

Map<String, PluginPlayerStyle> parsePlayerStyles(Object? raw, Set<String> permissions) {
  if (raw == null) return const {};
  final m = _object(raw);
  if (m.isNotEmpty && !permissions.contains('player.styles')) {
    throw const FormatException('播放页样式需要 player.styles 权限');
  }
  final styles = <String,PluginPlayerStyle>{};
  for (final entry in m.entries) {
    if (!RegExp(r'^[A-Za-z0-9_.-]{1,64}$').hasMatch(entry.key)) {
      throw const FormatException('样式标识无效');
    }
    final style = pluginFormatAt(entry.key, () =>
        PluginPlayerStyle.parse(entry.key, entry.value));
    if (style.layers.expand((l)=>l.descendants).any((l)=>l.media!=null || l.usesQueue) &&
        !permissions.contains('player.read')) {
      throw const FormatException('队列媒体绑定需要 player.read 权限');
    }
    if (style.target == PlayerStyleTarget.component) {
      throw const FormatException('独立视觉组件请使用 playerComponents');
    }
    styles[entry.key] = style;
  }
  return Map.unmodifiable(styles);
}

Map<String,Object?> _object(Object? raw) {
  if (raw is! Map || raw.keys.any((k) => k is! String)) {
    throw const FormatException('样式对象无效');
  }
  return Map<String,Object?>.from(raw);
}
void _keys(Map<String,Object?> m, Set<String> allowed) {
  if (m.keys.any((k) => !allowed.contains(k))) {
    throw const FormatException('未知样式属性');
  }
}
double _number(Object? raw, double min, double max, double fallback) {
  if (raw == null) return fallback;
  if (raw is! num || !raw.isFinite || raw < min || raw > max) {
    throw const FormatException('样式数值无效');
  }
  return raw.toDouble();
}
String _choice(Object? raw, Set<String> choices, String fallback) {
  if (raw == null) return fallback;
  if (raw is! String || !choices.contains(raw)) {
    throw const FormatException('样式选项无效');
  }
  return raw;
}
bool _bool(Object? raw, bool fallback) {
  if (raw == null) return fallback;
  if (raw is! bool) throw const FormatException('样式开关无效');
  return raw;
}
Object _color(Object? raw) {
  if (raw is int && raw >= 0 && raw <= 0xffffffff) return raw;
  if (raw is String && const {'primary','secondary','surface','onSurface',
    'primaryContainer','secondaryContainer','onPrimary','transparent'}.contains(raw)) return raw;
  throw const FormatException('样式颜色无效');
}
