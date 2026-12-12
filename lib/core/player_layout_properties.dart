part of 'player_layout.dart';

enum PlayerPropertyKind { number, spacing, flag, choice, color }
enum PlayerPropertyGroup {
  appearance('外观'), typography('文字'), content('组件样式');
  const PlayerPropertyGroup(this.label);
  final String label;
}

class PlayerProperty {
  PlayerProperty({
    required this.key, required this.label, required this.group,
    required this.kind, required this.read, required this.apply,
    this.min = 0, this.max = 1, this.steps,
    this.choices = const {}, this.unit = '',
    bool Function(PlayerElement)? visible,
  }) : visible = visible ?? _always;
  final String key, label, unit;
  final PlayerPropertyGroup group;
  final PlayerPropertyKind kind;
  final Object? Function(PlayerElement) read;
  final PlayerElement Function(PlayerElement, Object?) apply;
  final bool Function(PlayerElement) visible;
  final double min,max;
  final int? steps;
  final Map<Object,String> choices;
  static bool _always(PlayerElement _) => true;
  PlayerElement write(PlayerElement e, Object? value) {
    switch (kind) {
      case PlayerPropertyKind.number:
        value = _number(value,min,max);
      case PlayerPropertyKind.spacing:
        if (value != null) value = _number(value,min,max);
      case PlayerPropertyKind.flag:
        if (value is! bool) throw const FormatException('无效开关');
      case PlayerPropertyKind.choice:
        if (!choices.containsKey(value)) throw const FormatException('无效样式选项');
      case PlayerPropertyKind.color:
        if (!choices.containsKey(value) &&
            (value is! int || value < 0 || value > 0xffffffff)) {
          throw const FormatException('无效颜色');
        }
    }
    return apply(e,value);
  }
  String format(double value) => value.toStringAsFixed(unit == ' dp' ? 0 : 2) + unit;
}

PlayerProperty _numeric(String key,String label,PlayerPropertyGroup group,
    double min,double max,int steps,
    double Function(PlayerElement) read,
    PlayerElement Function(PlayerElement,double) apply,
    {String unit=' dp',bool Function(PlayerElement)? visible}) => PlayerProperty(
  key:key,label:label,group:group,kind:PlayerPropertyKind.number,
  min:min,max:max,steps:steps,unit:unit,read:read,
  apply:(e,v)=>apply(e,v as double),visible:visible,
);

const _appearance = PlayerPropertyGroup.appearance;
const _text = PlayerPropertyGroup.typography;
const _content = PlayerPropertyGroup.content;
final _opacity = _numeric('opacity','透明度',_appearance,.1,1,90,
    (e)=>e.opacity,(e,v)=>e.copyWith(opacity:v),unit:'');
final _radius = _numeric('radius','圆角',_appearance,0,64,64,
    (e)=>e.radius,(e,v)=>e.copyWith(radius:v),
    visible:(e)=>e.type != PlayerPart.cover || e.coverStyle == PlayerCoverStyle.rounded);
final _color = PlayerProperty(
  key:'color',label:'颜色',group:_appearance,kind:PlayerPropertyKind.color,
  choices:const {'theme':'主题','system':'系统黑白'},
  read:(e)=>e.color ?? (e.lyricFollowSystemColor ? 'system' : 'theme'),
  apply:(e,v)=>e.copyWith(color:v is int ? v:null,clearColor:v is! int,
      lyricFollowSystemColor:v=='system'),
);
final _buttonColor = PlayerProperty(
  key:'buttonFill',label:'播放键填充',group:_appearance,kind:PlayerPropertyKind.color,
  choices:const {'theme':'主题',0:'透明'},
  read:(e)=>e.buttonColor ?? 'theme',
  apply:(e,v)=>e.copyWith(buttonColor:v is int?v:null,clearButtonColor:v is! int),
);
final _fontSize = _numeric('fontSize','字号',_text,12,40,28,
    (e)=>e.fontSize,(e,v)=>e.copyWith(fontSize:v));
final _fontWeight = PlayerProperty(
  key:'fontWeight',label:'字重',group:_text,kind:PlayerPropertyKind.choice,
  choices:const {'default':'默认',100:'极细',200:'特细',300:'细',400:'常规',
    500:'中等',600:'半粗',700:'粗',800:'特粗',900:'最粗'},
  read:(e)=>e.lyricFontWeight?.value ?? 'default',
  apply:(e,v)=>e.copyWith(
    lyricFontWeight:FontWeight.values.where((w)=>w.value==v).firstOrNull,
    clearLyricFontWeight:v=='default'),
);
final _alignment = PlayerProperty(
  key:'align',label:'对齐',group:_text,kind:PlayerPropertyKind.choice,
  choices:const {'left':'靠左','center':'居中','right':'靠右'},
  read:(e)=>e.align,apply:(e,v)=>e.copyWith(align:v as String),
);
final _lineHeight = _numeric('lineHeight','行距',_text,1,2.5,30,
    (e)=>e.lyricLineHeight,(e,v)=>e.copyWith(lyricLineHeight:v),unit:'×');
final _spacing = PlayerProperty(
  key:'spacing',label:'按钮间距',group:_content,kind:PlayerPropertyKind.spacing,
  min:0,max:64,steps:64,unit:' dp',
  read:(e)=>e.type==PlayerPart.controls?(e.controlSpacing<0?null:e.controlSpacing):e.quickActionSpacing,
  apply:(e,v)=>e.type==PlayerPart.controls
      ? e.copyWith(controlSpacing:(v as double?) ?? -1)
      : e.copyWith(quickActionSpacing:v as double?,clearQuickActionSpacing:v==null),
);
final _playWidth = _numeric('buttonWidth','播放键宽',_content,56,96,40,
    (e)=>e.playWidth,(e,v)=>e.copyWith(playWidth:v));
final _playHeight = _numeric('buttonHeight','播放键高',_content,48,96,48,
    (e)=>e.playHeight,(e,v)=>e.copyWith(playHeight:v));
final _coverStyle = PlayerProperty(
  key:'coverStyle',label:'封面样式',group:_content,kind:PlayerPropertyKind.choice,
  choices:const {'rounded':'圆角封面','vinyl':'黑胶唱片','immersive':'沉浸封面'},
  read:(e)=>e.coverStyle.name,
  apply:(e,v)=>e.copyWith(coverStyle:_enum(PlayerCoverStyle.values,v)),
);
final _rotation = PlayerProperty(
  key:'rotation',label:'唱片旋转',group:_content,kind:PlayerPropertyKind.flag,
  read:(e)=>e.coverRotation,apply:(e,v)=>e.copyWith(coverRotation:v as bool),
  visible:(e)=>e.coverStyle==PlayerCoverStyle.vinyl,
);
final _fadeStart = _numeric('fadeStart','渐隐范围',_content,0,.95,95,
    (e)=>e.coverFadeStart,(e,v)=>e.copyWith(coverFadeStart:v),unit:'',
    visible:(e)=>e.coverStyle==PlayerCoverStyle.immersive);
final _fadeDirection = PlayerProperty(
  key:'fadeDirection',label:'渐隐方向',group:_content,kind:PlayerPropertyKind.choice,
  choices:const {'right':'向右','left':'向左','bottom':'向下','top':'向上','all':'四周羽化'},
  read:(e)=>e.coverFadeDirection.name,
  apply:(e,v)=>e.copyWith(coverFadeDirection:_enum(CoverFadeDirection.values,v)),
  visible:(e)=>e.coverStyle==PlayerCoverStyle.immersive,
);
final _progressStyle = PlayerProperty(
  key:'progressStyle',label:'进度条样式',group:_content,kind:PlayerPropertyKind.choice,
  choices:const {'classic':'经典','wave':'波浪','segmented':'分段','one':'One','hyper':'Hyper'},
  read:(e)=>e.progressStyle.name,
  apply:(e,v)=>e.copyWith(progressStyle:_enum(PlayerProgressStyle.values,v)),
);
final _showAudioInfo = PlayerProperty(
  key:'showAudioInfo',label:'进度时间中间显示音质',group:_content,
  kind:PlayerPropertyKind.flag,
  read:(e)=>e.progressShowAudioInfo,
  apply:(e,v)=>e.copyWith(progressShowAudioInfo:v as bool),
);
final _thickness = _numeric('thickness','轨道粗细',_content,1,8,14,
    (e)=>e.progressThickness,(e,v)=>e.copyWith(progressThickness:v));
final _amplitude = _numeric('waveAmplitude','波浪振幅',_content,0,8,16,
    (e)=>e.waveAmplitude,(e,v)=>e.copyWith(waveAmplitude:v),
    visible:(e)=>e.progressStyle==PlayerProgressStyle.wave || e.progressStyle==PlayerProgressStyle.one);
final _wavelength = _numeric('waveLength','波浪长度',_content,12,64,52,
    (e)=>e.waveLength,(e,v)=>e.copyWith(waveLength:v),
    visible:(e)=>e.progressStyle==PlayerProgressStyle.wave || e.progressStyle==PlayerProgressStyle.one);

final _schema = <PlayerPart,List<PlayerProperty>>{
  PlayerPart.cover: [_opacity,_radius,_coverStyle,_rotation,_fadeStart,_fadeDirection],
  PlayerPart.title: [_opacity,_color,_fontSize,_fontWeight,_alignment],
  PlayerPart.artist: [_opacity,_color,_fontSize,_fontWeight,_alignment],
  PlayerPart.audioInfo: [_opacity,_color,_fontSize,_fontWeight,_alignment],
  PlayerPart.lyrics: [_opacity,_color,_fontSize,_fontWeight,_alignment,_lineHeight],
  PlayerPart.progress: [_opacity,_color,_progressStyle,_showAudioInfo,_thickness,_amplitude,_wavelength],
  PlayerPart.quickActions: [_opacity,_color,_spacing],
  PlayerPart.controls: [_opacity,_color,_buttonColor,_radius,_spacing,_playWidth,_playHeight],
  PlayerPart.queue: [_opacity,_color],
  PlayerPart.favorite: [_opacity,_color],
  PlayerPart.decoration: [_opacity,_color,_radius],
  PlayerPart.plugin: [_opacity,_color,_radius,_fontSize,_fontWeight,_alignment,_lineHeight],
};
List<PlayerProperty> playerProperties(PlayerPart type) => List.unmodifiable(_schema[type]!);

/// Free-canvas constraint, independent of neighboring elements or layer order.
Rect constrainPlayerBounds(PlayerElement e, Rect raw, Size canvas) {
  final min = e.minimumSize;
  if (e.square) {
    final maxSide = math.min(canvas.width,canvas.height);
    final side = math.min(maxSide,math.max(min.width,math.min(raw.width,raw.height)));
    return Rect.fromLTWH(
      (raw.center.dx-side/2).clamp(0.0,math.max(0.0,canvas.width-side)),
      (raw.center.dy-side/2).clamp(0.0,math.max(0.0,canvas.height-side)),
      side,side,
    );
  }
  final width = math.min(canvas.width,math.max(min.width,raw.width));
  final height = math.min(canvas.height,math.max(min.height,raw.height));
  return Rect.fromLTWH(
    raw.left.clamp(0.0,math.max(0.0,canvas.width-width)),
    raw.top.clamp(0.0,math.max(0.0,canvas.height-height)),
    width,height,
  );
}
