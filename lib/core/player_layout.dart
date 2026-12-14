import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

part 'player_layout_properties.dart';

/// A free-form player scene. All frames are normalised to the whole canvas;
/// there are no cover / lyric / control regions any more.
enum PlayerPart {
  cover,
  title,
  artist,
  lyrics,
  progress,
  quickActions,
  controls,
  queue,
  favorite,
  decoration,
  plugin,
  audioInfo,
}

enum PlayerProgressStyle { classic, wave, segmented, one, hyper }

enum PlayerBackground { album, gradient, solid }

/// The shape and rendering of an individual cover element, not a global switch.
enum PlayerCoverStyle { rounded, vinyl, immersive }

/// The edge where an immersive cover fades into the canvas behind it.
/// [CoverFadeDirection.all] feathers all four edges, leaving the center clear.
enum CoverFadeDirection { right, left, bottom, top, all }

const partLabels = {
  PlayerPart.cover: '专辑封面',
  PlayerPart.title: '歌曲标题',
  PlayerPart.artist: '歌手 / 专辑',
  PlayerPart.lyrics: '歌词预览',
  PlayerPart.progress: '进度条',
  PlayerPart.quickActions: '快捷操作区',
  PlayerPart.controls: '播放控制',
  PlayerPart.queue: '播放队列',
  PlayerPart.favorite: '收藏',
  PlayerPart.decoration: '装饰色块',
  PlayerPart.plugin: '插件组件',
  PlayerPart.audioInfo: '音质信息',
};

class PlayerElement {
  const PlayerElement({
    required this.id,
    required this.type,
    required this.frame,
    this.pluginId,
    this.componentId,
    this.wideFrame,
    this.locked = false,
    this.hidden = false,
    this.fontSize = 22,
    this.opacity = 1,
    this.radius = 24,
    this.playWidth = 64,
    this.playHeight = 64,
    this.controlSpacing = 12,
    this.quickActionSpacing,
    this.progressStyle = PlayerProgressStyle.classic,
    this.progressThickness = 2,
    this.waveAmplitude = 4,
    this.waveLength = 24,
    this.lyricLineHeight = 1.5,
    this.lyricFontWeight,
    this.align = 'center',
    this.color,
    this.buttonColor,
    this.lyricFollowSystemColor = false,
    this.coverStyle = PlayerCoverStyle.vinyl,
    this.coverRotation = true,
    this.coverFadeStart = .5,
    this.coverFadeDirection = CoverFadeDirection.bottom,
    this.visualStyle,
    this.visualStrength = 1,
    this.visualSpeed = 1,
    this.visualValues = const {},
  });
  final String id;
  final PlayerPart type;
  final String? pluginId, componentId;

  /// Normalized free-canvas rectangle. Rounded and vinyl covers are square;
  /// immersive covers use the entire rectangle without aspect-ratio clamping.
  final Rect frame;
  final Rect? wideFrame;
  final bool locked, hidden;
  final double fontSize, opacity, radius, playWidth, playHeight, controlSpacing;
  final double? quickActionSpacing;
  final PlayerProgressStyle progressStyle;
  final double progressThickness, waveAmplitude, waveLength;
  final double lyricLineHeight;
  final FontWeight? lyricFontWeight;
  final String align;
  final int? color, buttonColor;

  /// Shared system black/white color mode when no explicit color is set.
  final bool lyricFollowSystemColor;
  final PlayerCoverStyle coverStyle;
  final bool coverRotation;
  final double coverFadeStart;
  final CoverFadeDirection coverFadeDirection;
  final String? visualStyle;
  final double visualStrength, visualSpeed;
  final Map<String,Object> visualValues;

  PlayerElement copyWith({
    Rect? frame,
    Rect? wideFrame,
    bool? locked,
    bool? hidden,
    double? fontSize,
    double? opacity,
    double? radius,
    double? playWidth,
    double? playHeight,
    double? controlSpacing,
    double? quickActionSpacing,
    bool clearQuickActionSpacing = false,
    PlayerProgressStyle? progressStyle,
    double? progressThickness,
    double? waveAmplitude,
    double? waveLength,
    double? lyricLineHeight,
    FontWeight? lyricFontWeight,
    bool clearLyricFontWeight = false,
    String? align,
    int? color,
    bool clearColor = false,
    int? buttonColor,
    bool clearButtonColor = false,
    bool? lyricFollowSystemColor,
    PlayerCoverStyle? coverStyle,
    bool? coverRotation,
    double? coverFadeStart,
    CoverFadeDirection? coverFadeDirection,
    String? visualStyle,
    bool clearVisualStyle = false,
    double? visualStrength,
    double? visualSpeed,
    Map<String,Object>? visualValues,
  }) => PlayerElement(
    id: id,
    type: type,
    pluginId: pluginId, componentId: componentId,
    frame: frame ?? this.frame,
    wideFrame: wideFrame ?? this.wideFrame,
    locked: locked ?? this.locked,
    hidden: hidden ?? this.hidden,
    fontSize: fontSize ?? this.fontSize,
    opacity: opacity ?? this.opacity,
    radius: radius ?? this.radius,
    playWidth: playWidth ?? this.playWidth,
    playHeight: playHeight ?? this.playHeight,
    controlSpacing: controlSpacing ?? this.controlSpacing,
    quickActionSpacing: clearQuickActionSpacing
        ? null
        : quickActionSpacing ?? this.quickActionSpacing,
    progressStyle: progressStyle ?? this.progressStyle,
    progressThickness: progressThickness ?? this.progressThickness,
    waveAmplitude: waveAmplitude ?? this.waveAmplitude,
    waveLength: waveLength ?? this.waveLength,
    lyricLineHeight: lyricLineHeight ?? this.lyricLineHeight,
    lyricFontWeight: clearLyricFontWeight
        ? null
        : lyricFontWeight ?? this.lyricFontWeight,
    align: align ?? this.align,
    color: clearColor ? null : color ?? this.color,
    buttonColor: clearButtonColor ? null : buttonColor ?? this.buttonColor,
    lyricFollowSystemColor:
        lyricFollowSystemColor ?? this.lyricFollowSystemColor,
    coverStyle: coverStyle ?? this.coverStyle,
    coverRotation: coverRotation ?? this.coverRotation,
    coverFadeStart: coverFadeStart ?? this.coverFadeStart,
    coverFadeDirection: coverFadeDirection ?? this.coverFadeDirection,
    visualStyle: clearVisualStyle ? null : visualStyle ?? this.visualStyle,
    visualStrength: visualStrength ?? this.visualStrength,
    visualSpeed: visualSpeed ?? this.visualSpeed,
    visualValues: clearVisualStyle ? const {} : visualValues ?? this.visualValues,
  );

  bool get square => type == PlayerPart.cover && coverStyle != PlayerCoverStyle.immersive;

  /// Minimum geometry is shared by rendering, drag, resize and inspector.
  Size get minimumSize => switch (type) {
    PlayerPart.cover when square => const Size(48, 48),
    PlayerPart.controls => Size(208, math.max(48.0, playHeight)),
    PlayerPart.progress => const Size(120, 64),
    PlayerPart.audioInfo => const Size(100, 24),
    PlayerPart.quickActions => const Size(96, 48),
    PlayerPart.lyrics => const Size(80, 48),
    PlayerPart.queue || PlayerPart.favorite => const Size(48, 48),
    _ => const Size(24, 24),
  };

  static PlayerElement create({
    required String id, required PlayerPart type, required Rect frame, Rect? wideFrame,
    String? pluginId, String? componentId,
  }) => PlayerElement(
    id: id, type: type, frame: frame, wideFrame: wideFrame,
    pluginId: pluginId, componentId: componentId,
    fontSize: switch (type) {
      PlayerPart.artist => 14,
      PlayerPart.audioInfo => 12,
      PlayerPart.lyrics => 20,
      _ => 22,
    },
    lyricFollowSystemColor: type == PlayerPart.lyrics,
    lyricFontWeight: switch (type) {
      PlayerPart.title => FontWeight.w700,
      PlayerPart.artist => FontWeight.w400,
      _ => null,
    },
  );

  Map<String, Object?> toJson() => {
    'id': id, 'type': type.name,
    if (type == PlayerPart.plugin) ...{'pluginId': pluginId, 'componentId': componentId},
    'frame': _frameJson(frame),
    if (wideFrame != null) 'wideFrame': _frameJson(wideFrame!),
    'locked': locked, 'hidden': hidden,
    if (visualStyle != null) 'visualStyle': {
      'ref': visualStyle, 'strength': visualStrength, 'speed': visualSpeed,
      if (visualValues.isNotEmpty) 'values': visualValues,
    },
    if (type == PlayerPart.plugin) 'componentVisual': {
      'strength': visualStrength, 'speed': visualSpeed,
      if (visualValues.isNotEmpty) 'values': visualValues,
    },
    'style': {
      for (final property in playerProperties(type)) property.key: property.read(this),
    },
  };

  static PlayerElement fromJson(Object? value) {
    final json = _map(value);
    final type = _enum(PlayerPart.values, json['type']);
    String? pluginId, componentId;
    if (type == PlayerPart.plugin) {
      pluginId = _string(json['pluginId'], 96);
      componentId = _string(json['componentId'], 64);
      if (!RegExp(r'^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$').hasMatch(pluginId) ||
          !RegExp(r'^[A-Za-z0-9_.-]{1,64}$').hasMatch(componentId)) {
        throw const FormatException('插件组件标识无效');
      }
    } else if (json.containsKey('pluginId') || json.containsKey('componentId')) {
      throw const FormatException('原生组件不能绑定插件');
    }
    final style = Map<String, dynamic>.of(_map(json['style']));
    // v1.1.6 saved this v5 progress flag before audio quality became
    // independent. Ignore only this retired boolean, not arbitrary fields.
    if (type == PlayerPart.progress && style.containsKey('showAudioInfo')) {
      if (style['showAudioInfo'] is! bool) {
        throw const FormatException('无效开关');
      }
      style.remove('showAudioInfo');
    }
    final properties = playerProperties(type);
    if (style.keys.any((key) => !properties.any((property) => property.key == key))) {
      throw const FormatException('不支持的组件属性');
    }
    final locked = json['locked'], hidden = json['hidden'];
    if (locked is! bool || hidden is! bool) {
      throw const FormatException('无效组件状态');
    }
    var element = PlayerElement.create(
      id: _string(json['id'], 80), type: type,
      pluginId: pluginId, componentId: componentId,
      frame: _readFrame(json['frame']),
      wideFrame: json['wideFrame'] == null ? null : _readFrame(json['wideFrame']),
    ).copyWith(locked: locked, hidden: hidden);
    for (final property in properties) {
      if (!style.containsKey(property.key)) {
        throw const FormatException('缺少组件属性');
      }
      element = property.write(element, style[property.key]);
    }
    final visual = json['visualStyle'];
    if (visual != null) {
      if (!const {PlayerPart.cover, PlayerPart.progress, PlayerPart.controls,
          PlayerPart.decoration, PlayerPart.title, PlayerPart.artist,
          PlayerPart.audioInfo, PlayerPart.lyrics}.contains(type)) {
        throw const FormatException('此组件不支持插件样式');
      }
      final v = _map(visual);
      element = element.copyWith(
        visualStyle: _visualRef(v['ref']),
        visualStrength: _number(v['strength'] ?? 1, 0, 1),
        visualSpeed: _number(v['speed'] ?? 1, .25, 4),
        visualValues: _visualValues(v['values']),
      );
    }
    final componentVisual = json['componentVisual'];
    if (componentVisual != null) {
      if (type != PlayerPart.plugin) {
        throw const FormatException('此组件不支持独立视觉参数');
      }
      final v = _map(componentVisual);
      element = element.copyWith(
        visualStrength: _number(v['strength'] ?? 1, 0, 1),
        visualSpeed: _number(v['speed'] ?? 1, .25, 4),
        visualValues: _visualValues(v['values']),
      );
    }
    return element;
  }
}

class PlayerLayout {
  PlayerLayout({
    required this.id,
    required this.name,
    required List<PlayerElement> elements,
    this.background = PlayerBackground.solid,
    this.backgroundOpacity = .65,
    this.backgroundVisualStyle,
    this.backgroundVisualSpeed = 1,
    this.backgroundVisualValues = const {},
  }) : elements = List.unmodifiable(elements);
  final String id, name;
  final List<PlayerElement> elements;
  final double backgroundOpacity;
  final PlayerBackground background;
  final String? backgroundVisualStyle;
  final double backgroundVisualSpeed;
  final Map<String,Object> backgroundVisualValues;

  /// Breaking layout format: former templates must be recreated by the user.
  static const version = 6;
  static const maxElements = 33;
  static const wideBreakpoint = 850.0;

  PlayerLayout copyWith({
    String? id,
    String? name,
    List<PlayerElement>? elements,
    PlayerBackground? background,
    double? backgroundOpacity,
    String? backgroundVisualStyle,
    bool clearBackgroundVisualStyle = false,
    double? backgroundVisualSpeed,
    Map<String,Object>? backgroundVisualValues,
  }) => PlayerLayout(
    id: id ?? this.id,
    name: name ?? this.name,
    elements: elements ?? this.elements,
    background: background ?? this.background,
    backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
    backgroundVisualStyle: clearBackgroundVisualStyle ? null : backgroundVisualStyle ?? this.backgroundVisualStyle,
    backgroundVisualSpeed: backgroundVisualSpeed ?? this.backgroundVisualSpeed,
    backgroundVisualValues: clearBackgroundVisualStyle ? const {} : backgroundVisualValues ?? this.backgroundVisualValues,
  );

  Map<String, Object?> toJson() => {
    'version': version,
    'id': id,
    'name': name,
    'background': background.name,
    'backgroundOpacity': backgroundOpacity,
    if (backgroundVisualStyle != null) 'backgroundVisualStyle': {
      'ref': backgroundVisualStyle, 'speed': backgroundVisualSpeed,
      if (backgroundVisualValues.isNotEmpty) 'values': backgroundVisualValues,
    },
    'elements': elements.map((e) => e.toJson()).toList(),
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static PlayerLayout decode(String source) {
    if (utf8.encode(source).length > 128 * 1024) {
      throw const FormatException('布局文件过大');
    }
    return fromJson(jsonDecode(source));
  }

  static PlayerLayout fromJson(Object? value) {
    final json = _map(value);
    if (json['version'] != version) {
      throw const FormatException('只支持新版 v6 播放页布局');
    }
    final raw = json['elements'];
    if (raw is! List || raw.length > maxElements) {
      throw const FormatException('最多支持 33 个组件');
    }
    final elements = raw.map(PlayerElement.fromJson).toList();
    if (elements.map((e) => e.id).toSet().length != elements.length) {
      throw const FormatException('组件 ID 重复');
    }
    if (elements.where((e) => e.type == PlayerPart.quickActions).length > 1) {
      throw const FormatException('快捷操作区只能有一个');
    }
    final visual = json['backgroundVisualStyle'] == null ? null : _map(json['backgroundVisualStyle']);
    return PlayerLayout(
      id: _string(json['id'], 80),
      name: _string(json['name'], 60),
      elements: elements,
      background: _enum(PlayerBackground.values, json['background'] ?? 'solid'),
      backgroundOpacity: _number(json['backgroundOpacity'] ?? .65, .1, 1),
      backgroundVisualStyle: visual == null ? null : _visualRef(visual['ref']),
      backgroundVisualSpeed: visual == null ? 1 : _number(visual['speed'] ?? 1, .25, 4),
      backgroundVisualValues: _visualValues(visual?['values']),
    );
  }

  /// The concrete frame for the current width. Wide screens may use a separate
  /// composition, but both formats are free-form full-canvas rectangles.
  Rect frameFor(PlayerElement e, Size size) =>
      size.width > wideBreakpoint ? e.wideFrame ?? e.frame : e.frame;

  Rect rawBounds(PlayerElement e, Size size) {
    final frame = frameFor(e, size);
    return Rect.fromLTWH(
      frame.left * size.width,
      frame.top * size.height,
      frame.width * size.width,
      frame.height * size.height,
    );
  }

  Rect bounds(PlayerElement e, Size size) => constrainPlayerBounds(e, rawBounds(e, size), size);

  /// No action strip is drawn after the user removes (or hides) it.
  Rect actionBounds(Size size) {
    final actions = elements
        .where((e) => e.type == PlayerPart.quickActions && !e.hidden)
        .firstOrNull;
    return actions == null ? Rect.zero : bounds(actions, size);
  }
}

PlayerLayout playerTemplate({bool lyrics = false}) => PlayerLayout(
  id: lyrics ? 'builtin-lyrics' : 'builtin-cover',
  name: lyrics ? '歌词优先' : '唱片播放',
  elements: [
    PlayerElement(
      id: 'cover',
      type: PlayerPart.cover,
      radius: 28,
      frame: lyrics
          ? const Rect.fromLTWH(.25, .035, .30, .22)
          : const Rect.fromLTWH(.11, .04, .78, .36),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.06, .10, .20, .36)
          : const Rect.fromLTWH(.06, .10, .30, .46),
    ),
    PlayerElement(
      id: 'title',
      type: PlayerPart.title,
      fontSize: 22,
      frame: lyrics
          ? const Rect.fromLTWH(.58, .055, .34, .065)
          : const Rect.fromLTWH(.08, .455, .84, .065),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.30, .14, .24, .07)
          : const Rect.fromLTWH(.06, .61, .30, .07),
    ),
    PlayerElement(
      id: 'artist',
      type: PlayerPart.artist,
      fontSize: 14,
      frame: lyrics
          ? const Rect.fromLTWH(.58, .13, .34, .045)
          : const Rect.fromLTWH(.08, .525, .84, .04),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.30, .22, .24, .045)
          : const Rect.fromLTWH(.06, .69, .30, .045),
    ),
    PlayerElement(
      id: 'lyrics',
      type: PlayerPart.lyrics,
      fontSize: 20,
      lyricFollowSystemColor: true,
      frame: lyrics
          ? const Rect.fromLTWH(.06, .235, .88, .415)
          : const Rect.fromLTWH(.08, .575, .84, .075),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.55, .14, .40, .56)
          : const Rect.fromLTWH(.55, .16, .40, .56),
    ),
    PlayerElement(
      id: 'quick-actions',
      type: PlayerPart.quickActions,
      frame: const Rect.fromLTWH(.08, .66, .84, .075),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.09, .73, .40, .06)
          : const Rect.fromLTWH(.07, .75, .40, .06),
    ),
    PlayerElement(
      id: 'progress',
      type: PlayerPart.progress,
      frame: const Rect.fromLTWH(.08, .74, .84, .08),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.08, .80, .42, .08)
          : const Rect.fromLTWH(.06, .82, .42, .08),
    ),
    const PlayerElement(
      id: 'audio-info',
      type: PlayerPart.audioInfo,
      fontSize: 12,
      frame: Rect.fromLTWH(.08, .845, .84, .035),
      wideFrame: Rect.fromLTWH(.55, .74, .40, .045),
    ),
    PlayerElement(
      id: 'controls',
      type: PlayerPart.controls,
      frame: const Rect.fromLTWH(.06, .89, .88, .10),
      wideFrame: lyrics
          ? const Rect.fromLTWH(.08, .89, .42, .10)
          : const Rect.fromLTWH(.06, .90, .42, .09),
    ),
  ],
);

Map<String, dynamic> _map(Object? value) {
  if (value is! Map<String, dynamic>) throw const FormatException('无效布局对象');
  return value;
}

String _string(Object? v, int max) {
  if (v is! String || v.trim().isEmpty || v.length > max) {
    throw const FormatException('无效名称');
  }
  return v.trim();
}

double _number(Object? v, double min, double max) {
  if (v is! num || !v.isFinite || v < min || v > max) {
    throw const FormatException('布局数值超出范围');
  }
  return v.toDouble();
}

T _enum<T extends Enum>(List<T> values, Object? v) => values.firstWhere(
  (e) => e.name == v,
  orElse: () => throw const FormatException('不支持的组件或样式'),
);

Map<String, Object?> _frameJson(Rect rect) => {
  'x': rect.left,
  'y': rect.top,
  'width': rect.width,
  'height': rect.height,
};

Rect _readFrame(Object? value) {
  final f = _map(value);
  final x = _number(f['x'], 0, 1), y = _number(f['y'], 0, 1);
  final w = _number(f['width'], .01, 1), h = _number(f['height'], .01, 1);
  if (x + w > 1.000001 || y + h > 1.000001) {
    throw const FormatException('组件超出画布');
  }
  return Rect.fromLTWH(x, y, w, h);
}


String _visualRef(Object? raw) {
  if (raw is! String || raw.length > 161 ||
      !RegExp(r'^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+/[A-Za-z0-9_.-]{1,64}$').hasMatch(raw)) {
    throw const FormatException('插件样式标识无效');
  }
  return raw;
}

Map<String,Object> _visualValues(Object? raw) {
  if (raw == null) return const {};
  final map = _map(raw), values = <String,Object>{};
  for (final entry in map.entries) {
    final value = entry.value;
    if (entry.key.length > 80 || !RegExp(r'^[A-Za-z0-9_.]+$').hasMatch(entry.key) ||
        !(value is bool || value is num && value.isFinite || value is String && value.length <= 2048)) {
      throw const FormatException('插件样式参数无效');
    }
    values[entry.key] = value as Object;
  }
  return Map.unmodifiable(values);
}
