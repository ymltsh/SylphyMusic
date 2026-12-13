/// Static, validated visual contributions. No guest code runs in a paint or
/// animation callback. All values are JSON and belong to the approved package.
enum PlayerStyleTarget { cover, background, progress, controls, decoration }

class PluginVisualLayer {
  const PluginVisualLayer({
    required this.kind, required this.x, required this.y, required this.width,
    required this.height, required this.colors, required this.opacity,
    required this.radius, required this.stroke, required this.angle,
    required this.motion, required this.period, required this.radial,
    required this.circular,
  });
  final String kind, motion;
  final double x, y, width, height, opacity, radius, stroke, angle, period;
  final List<Object> colors;
  final bool radial, circular;

  factory PluginVisualLayer.parse(Object? raw) {
    final m = _object(raw);
    _keys(m, {'kind','x','y','width','height','colors','opacity','radius',
      'stroke','angle','motion','period','radial','circular'});
    final kind = _choice(m['kind'], {'rect','ellipse','ring','artwork'}, 'rect');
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
    return PluginVisualLayer(
      kind: kind, x: x, y: y, width: w, height: h,
      colors: List.unmodifiable(rawColors.map(_color)),
      opacity: _number(m['opacity'], 0, 1, 1),
      radius: _number(m['radius'], 0, .5, 0),
      stroke: _number(m['stroke'], .001, .5, .01),
      angle: _number(m['angle'], -360, 360, 0),
      motion: _choice(m['motion'], {'none','rotate','pulse'}, 'none'),
      period: _number(m['period'], 1, 120, 20),
      radial: _bool(m['radial'], false),
      circular: _bool(m['circular'], false),
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind, 'x': x, 'y': y, 'width': width, 'height': height,
    'colors': colors, 'opacity': opacity, 'radius': radius, 'stroke': stroke,
    'angle': angle, 'motion': motion, 'period': period, 'radial': radial,
    'circular': circular,
  };
}

class PluginPlayerStyle {
  const PluginPlayerStyle({
    required this.id, required this.label, required this.target,
    required this.layers, required this.options,
  });
  final String id, label;
  final PlayerStyleTarget target;
  final List<PluginVisualLayer> layers;
  final Map<String, Object> options;
  String? text(String key) => options[key] as String?;
  double? number(String key) => options[key] as double?;
  Object? color(String key) => options[key];

  Map<String, Object?> toJson() => {
    'label': label, 'target': target.name,
    if (layers.isNotEmpty) 'layers': layers.map((l) => l.toJson()).toList(),
    if (options.isNotEmpty) 'options': options,
  };

  factory PluginPlayerStyle.parse(String id, Object? raw) {
    final m = _object(raw);
    _keys(m, {'label','target','layers','options'});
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
         target == PlayerStyleTarget.decoration) && layers.isEmpty) {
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
        _keys(input, const {});
    }
    return PluginPlayerStyle(id:id,label:label,target:target,
      layers:List.unmodifiable(layers),options:Map.unmodifiable(options));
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
    styles[entry.key] = PluginPlayerStyle.parse(entry.key, entry.value);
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
