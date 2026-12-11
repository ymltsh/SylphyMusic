import 'dart:math' as math;
import 'package:flutter/material.dart';

class PlayerActionItem {
  const PlayerActionItem(this.width,this.height,this.child);
  final double width,height;
  final Widget child;
}

/// Shared spacing, sizing and overflow policy for player button groups.
class PlayerActionRow extends StatelessWidget {
  const PlayerActionRow({super.key,required this.items,this.spacing,this.foregroundColor});
  final List<PlayerActionItem> items;
  final double? spacing;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,box){
    if(items.isEmpty) return const SizedBox.shrink();
    final width = items.fold<double>(0,(sum,item)=>sum+item.width);
    final available = box.maxWidth.isFinite ? box.maxWidth : width + 64*(items.length+1);
    final fits = width <= available;
    final gap = items.length<=1 ? 0.0 : (spacing ?? 0.0).clamp(0.0,math.max(0.0,(available-width)/(items.length-1))).toDouble();
    final children = [
      for(var i=0;i<items.length;i++) ...[
        if(i>0 && spacing!=null) SizedBox(width:gap),
        SizedBox(width:items[i].width,height:items[i].height,child:items[i].child),
      ],
    ];
    Widget row = Row(
      key: const ValueKey('player-action-row'),
      mainAxisSize: spacing==null && fits ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: spacing==null && fits ? MainAxisAlignment.spaceEvenly : MainAxisAlignment.center,
      children:children,
    );
    if(!fits) {
      row = SingleChildScrollView(scrollDirection:Axis.horizontal,child:row);
    } else if(spacing==null) {
      row = SizedBox(width:available,child:row);
    }
    final theme=IconButtonTheme.of(context).style ?? const ButtonStyle();
    return Center(child:IconButtonTheme(
      data:IconButtonThemeData(style:foregroundColor==null?theme:theme.copyWith(
        foregroundColor:WidgetStatePropertyAll(foregroundColor),
      )),
      child:IconTheme.merge(data:IconThemeData(color:foregroundColor),child:row),
    ));
  });
}
