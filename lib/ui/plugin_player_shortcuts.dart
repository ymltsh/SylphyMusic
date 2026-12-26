import 'package:flutter/material.dart';
import '../plugins/plugin_service.dart';
import 'plugin_ui_tree_view.dart';

Future<void> editPluginPlayerShortcuts(BuildContext context,PluginService service) async {
  final available=service.playerShortcuts;
  final byId={for(final s in available)PluginService.shortcutId(s.pluginId,s.componentId):s};
  final chosen=[for(final s in service.pinnedPlayerShortcuts)PluginService.shortcutId(s.pluginId,s.componentId)];
  bool automatic=service.playerShortcutOrder==null;
  final result=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialogState){
    return AlertDialog(title:const Text('播放页快捷操作'),
      content:SizedBox(width:460,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('自动选择'),value:automatic,
          onChanged:(v)=>setDialogState((){automatic=v;if(v){chosen..clear()..addAll(byId.keys.take(2));}})),
        if(!automatic)...[
          for(var i=0;i<chosen.length;i++) Row(children:[
            Icon(pluginIcon(byId[chosen[i]]!.icon)),
            const SizedBox(width:12),Expanded(child:Text(byId[chosen[i]]!.label)),
            IconButton(tooltip:'上移',onPressed:i==0?null:()=>setDialogState((){final id=chosen.removeAt(i);chosen.insert(i-1,id);}),icon:const Icon(Icons.arrow_upward)),
            IconButton(tooltip:'下移',onPressed:i==chosen.length-1?null:()=>setDialogState((){final id=chosen.removeAt(i);chosen.insert(i+1,id);}),icon:const Icon(Icons.arrow_downward)),
            IconButton(tooltip:'移除',onPressed:()=>setDialogState(()=>chosen.removeAt(i)),icon:const Icon(Icons.close)),
          ]),
          if(chosen.length<4)
            for(final id in byId.keys.where((id)=>!chosen.contains(id)))
              ListTile(contentPadding:EdgeInsets.zero,leading:Icon(pluginIcon(byId[id]!.icon)),
                title:Text(byId[id]!.label),trailing:const Icon(Icons.add),onTap:()=>setDialogState(()=>chosen.add(id))),
        ],
        if(available.isEmpty)const Text('暂无可用的快捷操作'),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('取消')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('保存'))],
    );
  }));
  if(result!=true || !context.mounted)return;
  try{await service.setPlayerShortcutOrder(automatic?null:chosen);}
  catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('保存失败，请重试。')));}
}
