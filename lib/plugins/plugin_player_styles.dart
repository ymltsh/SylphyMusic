import 'plugin_package_archive.dart';

/// Static, validated visual contributions. No guest code runs in a paint or
/// animation callback. All values are JSON and belong to the approved package.
enum PlayerStyleTarget { cover, background, progress, controls, decoration, component }

class PluginVisualLayer {
  const PluginVisualLayer({
    required this.kind, required this.x, required this.y, required this.width,
    required this.height, required this.colors, required this.opacity,
    required this.radius, required this.stroke, required this.angle,
    required this.motion, required this.period, required this.radial,
    required this.rotation,
    required this.circular,
    this.asset, this.fit = 'contain', this.path = const [],
    this.pathPaint = 'fill', this.strokeColor,
  });
  final String kind, motion;
  final double x, y, width, height, opacity, radius, stroke, angle, period, rotation;
  final List<Object> colors;
  final bool radial, circular;
  final String? asset;
  final String fit, pathPaint;
  final List<List<Object>> path;
  final Object? strokeColor;

  factory PluginVisualLayer.parse(Object? raw) {
    final m = _object(raw);
    _keys(m, {'kind','x','y','width','height','colors','opacity','radius',
      'stroke','angle','motion','period','radial','circular','rotation',
      'asset','fit','path','pathPaint','strokeColor'});
    final kind = _choice(m['kind'], {'rect','ellipse','ring','artwork','image','path'}, 'rect');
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
          !RegExp(r'\.(png|jpe?g|webp) x: x, y: y, width: w, height: h,
      colors: List.unmodifiable(rawColors.map(_color)),
      opacity: _number(m['opacity'], 0, 1, 1),
      radius: _number(m['radius'], 0, .5, 0),
      stroke: _number(m['stroke'], .001, .5, .01),
      angle: _number(m['angle'], -360, 360, 0),
      rotation: _number(m['rotation'], -360, 360, 0),
      motion: _choice(m['motion'], {'none','rotate','pulse'}, 'none'),
      period: _number(m['period'], 1, 120, 20),
      radial: _bool(m['radial'], false),
      circular: _bool(m['circular'], false),
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind, 'x': x, 'y': y, 'width': width, 'height': height,
    'colors': colors, 'opacity': opacity, 'radius': radius, 'stroke': stroke,
    'angle': angle, 'rotation': rotation, 'motion': motion, 'period': period, 'radial': radial,
    'circular': circular,
    if (asset != null) ...{'asset': asset, 'fit': fit},
    if (kind == 'path') ...{'path': path, 'pathPaint': pathPaint,
      if (strokeColor != null) 'strokeColor': strokeColor},
  };
}

/// Normalized coordinates relative to this node. A segment budget protects
/// native path construction; it is not a limit on package asset declarations.
List<List<Object>> _parseVisualPath(Object? raw) {
  if (raw is! List || raw.isEmpty || raw.length > 4096) {
    throw const FormatException('路径指令无效');
  }
  const arity = {'M': 2, 'L': 2, 'Q': 4, 'C': 6, 'Z': 0};
  final result = <List<Object>>[];
  for (final command in raw) {
    if (command is! List || command.isEmpty || command.first is! String) {
      throw const FormatException('路径指令无效');
    }
    final op = command.first as String;
    if (arity[op] != command.length - 1 ||
        (result.isEmpty && op != 'M')) {
      throw const FormatException('路径指令无效');
    }
    final values = <Object>[op];
    for (final v in command.skip(1)) {
      if (v is! num || !v.isFinite || v.abs() > 16) {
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
};
const _optionRanges = <String,(double,double)>{
  'thickness':(1,12),'thumbRadius':(0,12),'amplitude':(0,8),
  'wavelength':(12,64),'segmentLength':(2,48),'segmentGap':(1,24),
  'radius':(0,64),'iconScale':(.3,.8),
};
const _optionColors = {'activeColor','inactiveColor','thumbColor','fill','foreground'};

class PluginPlayerStyle {
  const PluginPlayerStyle({
    required this.id, required this.label, required this.target,
    required this.layers, required this.options, required this.editable,
  });
  final String id, label;
  final PlayerStyleTarget target;
  final List<PluginVisualLayer> layers;
  final Map<String, Object> options;
  final Map<String,String> editable;
  String? text(String key) => options[key] as String?;
  double? number(String key) => options[key] as double?;
  Object? color(String key) => options[key];

  Map<String, Object?> toJson() => {
    'label': label, 'target': target.name,
    if (layers.isNotEmpty) 'layers': layers.map((l) => l.toJson()).toList(),
    if (options.isNotEmpty) 'options': options,
    if (editable.isNotEmpty) 'editable': editable,
  };

  factory PluginPlayerStyle.parse(String id, Object? raw) {
    final m = _object(raw);
    _keys(m, {'label','target','layers','options','editable'});
    final label = m['label'];
    if (label is! String || label.trim().isEmpty || label.length > 80) {
      throw const FormatException('样式名称无效');
    }
    final target = PlayerStyleTarget.values.where((v) => v.name == m['target']).firstOrNull;
    if (target == null) throw const FormatException('样式目标无效');
    final rawLayers = m['layers'] ?? const [];
    // A bound on live native painting/animation work, not on package entries.
    if (rawLayers is! List || rawLayers.length > 24) {
      throw const FormatException('样式图层过多');
    }
    final layers = rawLayers.map(PluginVisualLayer.parse).toList();
    if (layers.fold<int>(0, (n, layer) => n + layer.path.length) > 4096) {
      throw const FormatException('样式路径绘制预算不足');
    }
    if ((target == PlayerStyleTarget.cover ||
         target == PlayerStyleTarget.background ||
         target == PlayerStyleTarget.decoration ||
         target == PlayerStyleTarget.component) && layers.isEmpty) {
      throw const FormatException('样式缺少图层');
    }
    if (layers.where((l) => l.kind == 'artwork').length > 1) {
      throw const FormatException('每个样式只使用一个封面资源图层');
    }
    if (target == PlayerStyleTarget.cover &&
        !layers.any((l) => l.kind == 'artwork')) {
      throw const FormatException('封面样式缺少封面图层');
    }
    if (target == PlayerStyleTarget.progress || target == PlayerStyleTarget.controls) {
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
      editable:Map.unmodifiable(editable));
    for (final entry in editable.entries) {
      if (result._parameter(entry.key, entry.value) == null) {
        throw const FormatException('样式参数绑定无效');
      }
    }
    return result;
  }

  PluginStyleParameter? _parameter(String path,String label) {
    final parts = path.split('.');
    if (parts.length == 2 && parts[0] == 'options') {
      final value = options[parts[1]];
      if (value == null) return null;
      final range = _optionRanges[parts[1]];
      if (range != null) return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
      if (_optionColors.contains(parts[1])) return PluginStyleParameter(path,label,value);
    }
    if ((parts.length == 3 || parts.length == 4) && parts[0] == 'layers') {
      final index = int.tryParse(parts[1]);
      if (index == null || index < 0 || index >= layers.length) return null;
      final layer = layers[index];
      if (parts.length == 3) {
        final range = _layerRanges[parts[2]], value = layer.toJson()[parts[2]];
        if (range != null && value is num) {
          return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
        }
      } else if (parts[2] == 'colors') {
        final i = int.tryParse(parts[3]);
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

  PluginPlayerStyle resolve(Map<String,Object> values) {
    if (values.isEmpty || editable.isEmpty) return this;
    final json = toJson();
    final layerJson = layers.map((l) => l.toJson()).toList();
    for (final layer in layerJson) {
      layer['colors'] = List<Object>.of(layer['colors'] as List<Object>);
    }
    final optionJson = Map<String,Object>.of(options);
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
        optionJson[parts[1]] = checked;
      } else {
        final layer = layerJson[int.parse(parts[1])];
        if (parts.length == 4) {
          (layer['colors'] as List<Object>)[int.parse(parts[3])] = checked;
        } else {
          layer[parts[2]] = checked;
        }
      }
    }
    json['layers'] = layerJson;
    json['options'] = optionJson;
    return PluginPlayerStyle.parse(id,json);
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
    final style = PluginPlayerStyle.parse(entry.key, entry.value);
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
, caseSensitive: false).hasMatch(value)) {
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
    return PluginVisualLayer(
      asset: asset, fit: _choice(m['fit'], {'contain','cover','fill'}, 'contain'),
      path: commands, pathPaint: _choice(m['pathPaint'], {'fill','stroke','both'}, 'fill'),
      strokeColor: m['strokeColor'] == null ? null : _color(m['strokeColor']),
      kind: kind, x: x, y: y, width: w, height: h,
      colors: List.unmodifiable(rawColors.map(_color)),
      opacity: _number(m['opacity'], 0, 1, 1),
      radius: _number(m['radius'], 0, .5, 0),
      stroke: _number(m['stroke'], .001, .5, .01),
      angle: _number(m['angle'], -360, 360, 0),
      rotation: _number(m['rotation'], -360, 360, 0),
      motion: _choice(m['motion'], {'none','rotate','pulse'}, 'none'),
      period: _number(m['period'], 1, 120, 20),
      radial: _bool(m['radial'], false),
      circular: _bool(m['circular'], false),
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind, 'x': x, 'y': y, 'width': width, 'height': height,
    'colors': colors, 'opacity': opacity, 'radius': radius, 'stroke': stroke,
    'angle': angle, 'rotation': rotation, 'motion': motion, 'period': period, 'radial': radial,
    'circular': circular,
  };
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
};
const _optionRanges = <String,(double,double)>{
  'thickness':(1,12),'thumbRadius':(0,12),'amplitude':(0,8),
  'wavelength':(12,64),'segmentLength':(2,48),'segmentGap':(1,24),
  'radius':(0,64),'iconScale':(.3,.8),
};
const _optionColors = {'activeColor','inactiveColor','thumbColor','fill','foreground'};

class PluginPlayerStyle {
  const PluginPlayerStyle({
    required this.id, required this.label, required this.target,
    required this.layers, required this.options, required this.editable,
  });
  final String id, label;
  final PlayerStyleTarget target;
  final List<PluginVisualLayer> layers;
  final Map<String, Object> options;
  final Map<String,String> editable;
  String? text(String key) => options[key] as String?;
  double? number(String key) => options[key] as double?;
  Object? color(String key) => options[key];

  Map<String, Object?> toJson() => {
    'label': label, 'target': target.name,
    if (layers.isNotEmpty) 'layers': layers.map((l) => l.toJson()).toList(),
    if (options.isNotEmpty) 'options': options,
    if (editable.isNotEmpty) 'editable': editable,
  };

  factory PluginPlayerStyle.parse(String id, Object? raw) {
    final m = _object(raw);
    _keys(m, {'label','target','layers','options','editable'});
    final label = m['label'];
    if (label is! String || label.trim().isEmpty || label.length > 80) {
      throw const FormatException('样式名称无效');
    }
    final target = PlayerStyleTarget.values.where((v) => v.name == m['target']).firstOrNull;
    if (target == null) throw const FormatException('样式目标无效');
    final rawLayers = m['layers'] ?? const [];
    // A bound on live native painting/animation work, not on package entries.
    if (rawLayers is! List || rawLayers.length > 24) {
      throw const FormatException('样式图层过多');
    }
    final layers = rawLayers.map(PluginVisualLayer.parse).toList();
    if ((target == PlayerStyleTarget.cover ||
         target == PlayerStyleTarget.background ||
         target == PlayerStyleTarget.decoration ||
         target == PlayerStyleTarget.component) && layers.isEmpty) {
      throw const FormatException('样式缺少图层');
    }
    if (layers.where((l) => l.kind == 'artwork').length > 1) {
      throw const FormatException('每个样式只使用一个封面资源图层');
    }
    if (target == PlayerStyleTarget.cover &&
        !layers.any((l) => l.kind == 'artwork')) {
      throw const FormatException('封面样式缺少封面图层');
    }
    if (target == PlayerStyleTarget.progress || target == PlayerStyleTarget.controls) {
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
      editable:Map.unmodifiable(editable));
    for (final entry in editable.entries) {
      if (result._parameter(entry.key, entry.value) == null) {
        throw const FormatException('样式参数绑定无效');
      }
    }
    return result;
  }

  PluginStyleParameter? _parameter(String path,String label) {
    final parts = path.split('.');
    if (parts.length == 2 && parts[0] == 'options') {
      final value = options[parts[1]];
      if (value == null) return null;
      final range = _optionRanges[parts[1]];
      if (range != null) return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
      if (_optionColors.contains(parts[1])) return PluginStyleParameter(path,label,value);
    }
    if ((parts.length == 3 || parts.length == 4) && parts[0] == 'layers') {
      final index = int.tryParse(parts[1]);
      if (index == null || index < 0 || index >= layers.length) return null;
      final layer = layers[index];
      if (parts.length == 3) {
        final range = _layerRanges[parts[2]], value = layer.toJson()[parts[2]];
        if (range != null && value is num) {
          return PluginStyleParameter(path,label,value,min:range.$1,max:range.$2);
        }
      } else if (parts[2] == 'colors') {
        final i = int.tryParse(parts[3]);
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

  PluginPlayerStyle resolve(Map<String,Object> values) {
    if (values.isEmpty || editable.isEmpty) return this;
    final json = toJson();
    final layerJson = layers.map((l) => l.toJson()).toList();
    for (final layer in layerJson) {
      layer['colors'] = List<Object>.of(layer['colors'] as List<Object>);
    }
    final optionJson = Map<String,Object>.of(options);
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
        optionJson[parts[1]] = checked;
      } else {
        final layer = layerJson[int.parse(parts[1])];
        if (parts.length == 4) {
          (layer['colors'] as List<Object>)[int.parse(parts[3])] = checked;
        } else {
          layer[parts[2]] = checked;
        }
      }
    }
    json['layers'] = layerJson;
    json['options'] = optionJson;
    return PluginPlayerStyle.parse(id,json);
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
    final style = PluginPlayerStyle.parse(entry.key, entry.value);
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
