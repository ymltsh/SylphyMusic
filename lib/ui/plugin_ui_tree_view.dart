import 'package:flutter/material.dart';
import '../plugins/plugin_ui_tree.dart';
import '../plugins/plugin_native_action.dart';

IconData pluginIcon(String name) => switch(name) {
  'cast'=>Icons.cast, 'devices'=>Icons.devices, 'speaker'=>Icons.speaker,
  'headphones'=>Icons.headphones,'music'=>Icons.music_note,'queue'=>Icons.queue_music,
  'play'=>Icons.play_arrow,'pause'=>Icons.pause,'next'=>Icons.skip_next,'previous'=>Icons.skip_previous,
  'shuffle'=>Icons.shuffle,'repeat'=>Icons.repeat,'heart'=>Icons.favorite_border,
  'star'=>Icons.star_outline,'search'=>Icons.search,'settings'=>Icons.settings_outlined,
  'equalizer'=>Icons.equalizer,'volume'=>Icons.volume_up,'refresh'=>Icons.refresh,
  'download'=>Icons.download,'upload'=>Icons.upload,'folder'=>Icons.folder_outlined,
  'file'=>Icons.insert_drive_file_outlined,'add'=>Icons.add,'remove'=>Icons.remove,
  'check'=>Icons.check,'close'=>Icons.close,'info'=>Icons.info_outline,'more'=>Icons.more_horiz,
  'link'=>Icons.link,'chat'=>Icons.chat_bubble_outline,'sparkles'=>Icons.auto_awesome,
  'chart'=>Icons.bar_chart,_=>Icons.extension_outlined,
};

class PluginUiTreeView extends StatelessWidget {
  const PluginUiTreeView({super.key,required this.node,required this.onAction,
    required this.onPage,this.onNativeAction,this.canNativeAction,this.fieldBuilder,this.imageBuilder,this.busy=false,this.color});
  final PluginUiNode node;
  final void Function(String,Object?) onAction;
  final void Function(String,String) onPage;
  final void Function(PluginNativeAction)? onNativeAction;
  final bool Function(PluginNativeAction)? canNativeAction;
  final Widget Function(String)? fieldBuilder;
  final Widget Function(PluginUiNode)? imageBuilder;
  final bool busy;
  final Color? color;

  Widget _render(BuildContext context,PluginUiNode n) {
    final p=n.props,scheme=Theme.of(context).colorScheme;
    final tone=switch(p['tone']){
      'muted'=>scheme.onSurfaceVariant,'accent'=>scheme.primary,'error'=>scheme.error,
      _=>color,
    };
    final align=switch(p['align']){
      'center'=>CrossAxisAlignment.center,'end'=>CrossAxisAlignment.end,'stretch'=>CrossAxisAlignment.stretch,_=>CrossAxisAlignment.start,
    };
    final children=[for(final child in n.children)_render(context,child)];
    final gap=p['gap'] as double? ?? 8;
    final disabled=busy || p['enabled']==false || (n.nativeAction!=null &&
      (onNativeAction==null || canNativeAction?.call(n.nativeAction!)!=true));
    void tap(){
      if(n.nativeAction!=null)onNativeAction?.call(n.nativeAction!);
      else if(n.page!=null)onPage(n.page!,p['presentation'] as String? ?? 'sheet');
      else if(n.action!=null)onAction(n.action!,null);
    }
    switch(n.type) {
      case 'row':
        return LayoutBuilder(builder:(context,box){
          if(!box.maxWidth.isFinite)return Wrap(spacing:gap,runSpacing:gap,children:children);
          final spacing=children.length<=1?0.0:gap.clamp(0.0,box.maxWidth/(children.length-1)/2).toDouble();
          return Row(mainAxisSize:MainAxisSize.max,
            mainAxisAlignment:switch(p['align']){'center'=>MainAxisAlignment.center,'end'=>MainAxisAlignment.end,_=>MainAxisAlignment.start},
            children:[for(var i=0;i<children.length;i++)...[if(i>0)SizedBox(width:spacing),
              Flexible(flex:n.children[i].props['flex'] as int? ?? 1,
                fit:n.children[i].props.containsKey('flex')?FlexFit.tight:FlexFit.loose,child:children[i])]]);
        });
      case 'wrap':
        return Wrap(spacing:gap,runSpacing:gap,
          alignment:switch(p['align']){'center'=>WrapAlignment.center,'end'=>WrapAlignment.end,_=>WrapAlignment.start},
          children:children);
      case 'column':
        return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:align,
          children:[for(var i=0;i<children.length;i++)...[if(i>0)SizedBox(height:gap),children[i]]]);
      case 'grid':
        return LayoutBuilder(builder:(context,box){
          final columns=p['columns'] as int? ?? 2;
          final width=box.maxWidth.isFinite?box.maxWidth:320.0;
          final spacing=gap.clamp(0.0,width/columns/2).toDouble();
          final cell=(width-spacing*(columns-1))/columns;
          return Wrap(spacing:spacing,runSpacing:spacing,children:[for(final child in children)SizedBox(width:cell,child:child)]);
        });
      case 'stack':
        Alignment anchor(Object? value)=>switch(value){
          'topStart'=>Alignment.topLeft,'topCenter'=>Alignment.topCenter,'topEnd'=>Alignment.topRight,
          'centerStart'=>Alignment.centerLeft,'centerEnd'=>Alignment.centerRight,
          'bottomStart'=>Alignment.bottomLeft,'bottomCenter'=>Alignment.bottomCenter,'bottomEnd'=>Alignment.bottomRight,
          _=>Alignment.center,
        };
        return LayoutBuilder(builder:(context,box)=>SizedBox(width:box.maxWidth.isFinite?box.maxWidth:320,
          height:p['height'] as double,child:Stack(clipBehavior:Clip.hardEdge,fit:StackFit.expand,
            children:[for(var i=0;i<children.length;i++)Align(alignment:anchor(n.children[i].props['anchor']),
              child:ClipRect(child:SingleChildScrollView(child:children[i])))])));
      case 'box'||'card':
        final height=p['height'] as double?;
        return Container(width:p['width'] as double?,height:height,padding:EdgeInsets.all(p['padding'] as double? ?? 8),
          clipBehavior:Clip.antiAlias,
          decoration:BoxDecoration(borderRadius:BorderRadius.circular(p['radius'] as double? ?? 12),
            color:n.type=='card'?scheme.surfaceContainerHighest:switch(p['tone']){'muted'=>scheme.surfaceContainer,'accent'=>scheme.primaryContainer,'error'=>scheme.errorContainer,_=>null}),
          child:height==null?children.single:SingleChildScrollView(child:children.single));
      case 'image':
        return imageBuilder?.call(n)??SizedBox(width:p['width'] as double,height:p['height'] as double,child:const Icon(Icons.image_outlined));
      case 'text':
        return Text(p['text'] as String,softWrap:true,
          textAlign:switch(p['align']){'center'=>TextAlign.center,'end'=>TextAlign.end,_=>TextAlign.start},
          style:TextStyle(color:tone,fontSize:p['size'] as double?,
            fontWeight:switch(p['weight']){'bold'=>FontWeight.bold,'medium'=>FontWeight.w500,_=>null}));
      case 'icon':
        return Icon(pluginIcon(p['icon'] as String),size:p['size'] as double? ?? 24,color:tone);
      case 'button':
        return FilledButton(onPressed:disabled?null:tap,child:Text(p['label'] as String));
      case 'iconButton':
        return IconButton(tooltip:p['label'] as String,isSelected:p['selected'] as bool? ?? false,
          color:p['selected']==true?scheme.primary:tone,onPressed:disabled?null:tap,icon:Icon(pluginIcon(p['icon'] as String)));
      case 'switch':
        return LayoutBuilder(builder:(context,box){
          final control=Switch(value:p['value'] as bool,onChanged:disabled?null:(v)=>onAction(n.action!,v));
          if(box.maxWidth<160)return Column(mainAxisSize:MainAxisSize.min,children:[Text(p['label'] as String),FittedBox(fit:BoxFit.scaleDown,child:control)]);
          return Row(children:[Expanded(child:Text(p['label'] as String)),control]);
        });
      case 'slider':
        return _PluginSlider(label:p['label'] as String,value:p['value'] as double,
          onChanged:disabled?null:(v)=>onAction(n.action!,v));
      case 'progress':
        return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(p['label']!=null)Text(p['label'] as String),LinearProgressIndicator(value:p['value'] as double)]);
      case 'field':
        return fieldBuilder?.call(n.field!)??const SizedBox.shrink();
      case 'divider':
        return const Divider();
      case 'spacer':
        return SizedBox(width:p['size'] as double? ?? 8,height:p['size'] as double? ?? 8);
      default:return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context)=>_render(context,node);
}

class _PluginSlider extends StatefulWidget {
  const _PluginSlider({required this.label,required this.value,required this.onChanged});
  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  @override
  State<_PluginSlider> createState()=>_PluginSliderState();
}
class _PluginSliderState extends State<_PluginSlider>{
  double? draft;
  @override
  void didUpdateWidget(covariant _PluginSlider oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.value!=widget.value || widget.onChanged==null)draft=null;
  }
  @override
  Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    Text(widget.label),
    Slider(value:draft??widget.value,onChanged:widget.onChanged==null?null:(v)=>setState(()=>draft=v),
      onChangeEnd:widget.onChanged==null?null:(v){setState(()=>draft=null);widget.onChanged?.call(v);}),
  ]);
}
