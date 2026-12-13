import 'package:flutter/material.dart';
import '../plugins/plugin_ui_tree.dart';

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
    required this.onPage,this.fieldBuilder,this.busy=false,this.color});
  final PluginUiNode node;
  final void Function(String,Object?) onAction;
  final void Function(String,String) onPage;
  final Widget Function(String)? fieldBuilder;
  final bool busy;
  final Color? color;

  Widget _render(BuildContext context,PluginUiNode n) {
    final p=n.props,scheme=Theme.of(context).colorScheme;
    final tone=switch(p['tone']){
      'muted'=>scheme.onSurfaceVariant,'accent'=>scheme.primary,'error'=>scheme.error,
      _=>color,
    };
    final align=switch(p['align']){
      'center'=>CrossAxisAlignment.center,'end'=>CrossAxisAlignment.end,_=>CrossAxisAlignment.start,
    };
    final children=[for(final child in n.children)_render(context,child)];
    final gap=p['gap'] as double? ?? 8;
    final disabled=busy || p['enabled']==false;
    void tap(){
      if(n.page!=null)onPage(n.page!,p['presentation'] as String? ?? 'sheet');
      else if(n.action!=null)onAction(n.action!,null);
    }
    switch(n.type) {
      case 'row':
        // Native Wrap avoids overflow on very small canvas frames; children
        // retain their intrinsic size, no arbitrary positioned layers.
        return Wrap(spacing:gap,runSpacing:gap,
          alignment:switch(p['align']){'center'=>WrapAlignment.center,'end'=>WrapAlignment.end,_=>WrapAlignment.start},
          crossAxisAlignment:WrapCrossAlignment.center,children:children);
      case 'wrap':
        return Wrap(spacing:gap,runSpacing:gap,
          alignment:switch(p['align']){'center'=>WrapAlignment.center,'end'=>WrapAlignment.end,_=>WrapAlignment.start},
          children:children);
      case 'column':
        return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:align,
          children:[for(var i=0;i<children.length;i++)...[if(i>0)SizedBox(height:gap),children[i]]]);
      case 'box'||'card':
        return Container(padding:EdgeInsets.all(p['padding'] as double? ?? 8),
          decoration:BoxDecoration(borderRadius:BorderRadius.circular(p['radius'] as double? ?? 12),
            color:n.type=='card'?scheme.surfaceContainerHighest:null),
          child:children.single);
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
          color:tone,onPressed:disabled?null:tap,icon:Icon(pluginIcon(p['icon'] as String)));
      case 'switch':
        return SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(p['label'] as String),
          value:p['value'] as bool,onChanged:disabled?null:(v)=>onAction(n.action!,v));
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
