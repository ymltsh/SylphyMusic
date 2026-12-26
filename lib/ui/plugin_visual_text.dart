import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// Paint-only text effects. Keep native Text layout and semantics, with
/// identical typography for the optional stroke and shadow passes.
@immutable
class PluginTextEffects {
  const PluginTextEffects({this.gradientColors=const [],this.angle=0,
    this.outlineColor,this.outlineWidth=0});
  final List<Color> gradientColors;
  final double angle,outlineWidth;
  final Color? outlineColor;
  bool get gradient=>gradientColors.length>=2;
  bool get outline=>outlineWidth>0 && outlineColor!=null;
  @override
  bool operator ==(Object other)=>other is PluginTextEffects &&
      listEquals(gradientColors,other.gradientColors) && angle==other.angle &&
      outlineColor==other.outlineColor && outlineWidth==other.outlineWidth;
  @override
  int get hashCode=>Object.hash(Object.hashAll(gradientColors),angle,outlineColor,outlineWidth);
}

class PluginVisualText extends StatelessWidget {
  const PluginVisualText(this.text,{super.key,this.style,this.effects,
    this.maxLines,this.textAlign,this.textScaler,this.locale,this.softWrap,
    this.overflow});
  final String text;
  final TextStyle? style;
  final PluginTextEffects? effects;
  final int? maxLines;
  final TextAlign? textAlign;
  final TextScaler? textScaler;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;

  Widget _text(TextStyle? value)=>Text(text,style:value,maxLines:maxLines,
      textAlign:textAlign,textScaler:textScaler,locale:locale,
      softWrap:softWrap,overflow:overflow);

  @override
  Widget build(BuildContext context){
    final effect=effects;
    if(effect==null || (!effect.gradient && !effect.outline))return _text(style);
    final base=DefaultTextStyle.of(context).style.merge(style);
    final alpha=base.color?.a??1.0;
    final noShadow=base.copyWith(shadows:const []);
    Widget layer(TextStyle value)=>Positioned.fill(child:ExcludeSemantics(
      child:IgnorePointer(child:_text(value))));
    final fill=effect.gradient
        ? ShaderMask(blendMode:BlendMode.srcIn,
            shaderCallback:(bounds)=>LinearGradient(
              colors:effect.gradientColors.map((c)=>c.withValues(alpha:c.a*alpha)).toList(),
              transform:GradientRotation(effect.angle)).createShader(bounds),
            child:_text(noShadow.copyWith(color:Colors.white)))
        : _text(noShadow);
    return Stack(alignment:Alignment.topLeft,clipBehavior:Clip.none,children:[
      if(base.shadows?.isNotEmpty==true)
        layer(base.copyWith(color:Colors.transparent,decoration:TextDecoration.none)),
      if(effect.outline)
        layer(noShadow.copyWith(decoration:TextDecoration.none,
            foreground:Paint()..style=PaintingStyle.stroke
              ..strokeWidth=effect.outlineWidth
              ..strokeJoin=StrokeJoin.round
              ..color=effect.outlineColor!.withValues(alpha:effect.outlineColor!.a*alpha))),
      fill,
    ]);
  }
}
