import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../plugins/plugin_native_action.dart';
import '../plugins/plugin_service.dart';

/// One broker for plugin surfaces and management. Only trusted gesture
/// callbacks call this function; it is never a bridge method.
class PluginNativeActions {
  static bool _busy=false;
  static Future<void> run(BuildContext context,PluginService service,String pluginId,
      Object session,PluginNativeAction action) async {
    bool active()=>service.canNativeAction(pluginId,session,action);
    if(_busy || !context.mounted || !active())return;
    final name=service.installed.where((p)=>p.id==pluginId).firstOrNull?.manifest.name;
    if(name==null)return;
    _busy=true;
    try{
      switch(action.kind){
        case PluginNativeActionKind.lanConnections:
          final remember=<String,bool>{};
          await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialogState)=>AlertDialog(
            title:Text('$name · 局域网连接'),
            content:SizedBox(width:420,child:ListenableBuilder(listenable:service,builder:(context,_){
              final connections=active()?service.lanConnections(pluginId).where((c)=>action.id==null||c['id']==action.id).toList():const <Map<String,Object?>>[];
              return SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
                if(connections.isEmpty)const Text('暂无连接'),
                for(final connection in connections)...[
                  const Divider(),
                  Text('${connection['name']??connection['address']} · ${switch(connection['state']){
                    'connecting'=>'连接中','pending'=>'等待确认','approving'=>'等待对方确认','connected'=>'已连接',_=>'未连接',
                  }}'),
                  if(connection['fingerprint'] case final String fingerprint)...[
                    Text(connection['address'] as String),
                    const Text('请核对两台设备上的完整代码。'),
                    SelectableText(fingerprint),
                    CheckboxListTile(contentPadding:EdgeInsets.zero,title:const Text('记住此设备'),
                      value:remember[connection['id']]??false,onChanged:(v)=>setDialogState(()=>remember[connection['id'] as String]=v??false)),
                    FilledButton(onPressed:(){
                      if(!active())return;
                      try{service.approveLanConnection(pluginId,connection['id'] as String,fingerprint,remember:remember[connection['id']]==true);}catch(_){}
                    },child:const Text('代码一致，连接')),
                  ],
                  TextButton(onPressed:(){if(active())service.disconnectLanConnection(pluginId,connection['id'] as String);},
                    child:const Text('断开')),
                ],
                if(active() && action.id==null)FutureBuilder<List<Map<String,Object?>>>(future:service.lanPeers(pluginId,session),builder:(context,snapshot){
                  if(snapshot.hasError)return const Text('无法读取已记住的设备。');
                  final peers=snapshot.data??const <Map<String,Object?>>[];
                  if(peers.isEmpty)return const SizedBox.shrink();
                  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    const Divider(),const Text('已记住的设备'),
                    for(final peer in peers)ListTile(contentPadding:EdgeInsets.zero,title:Text(peer['name'] as String),

                      trailing:TextButton(onPressed:()async{
                        final yes=await showDialog<bool>(context:ctx,builder:(c)=>AlertDialog(title:const Text('忘记此设备？'),
                          actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('取消')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('忘记'))]));
                        if(yes==true && active()){
                          try{await service.forgetLanPeer(pluginId,session,peer['id'] as String);}catch(_){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('操作失败，请重试。')));}
                        }
                      },child:const Text('忘记'))),
                  ]);
                }),
              ]));
            })),
            actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('关闭'))],
          )));
        case PluginNativeActionKind.selectPlaybackTarget:
          await service.runPlaybackTargetAction(pluginId,session,local:false);
        case PluginNativeActionKind.releasePlaybackTarget:
          await service.runPlaybackTargetAction(pluginId,session,local:true);
        case PluginNativeActionKind.importFile:
          final picked=await FilePicker.pickFiles(type:FileType.any);
          if(!context.mounted || !active() || picked.length!=1 || picked.single.path==null)return;
          final info=await service.importUserFile(pluginId,session,picked.single.path!,picked.single.name);
          if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('已导入 ${info['name']}')));
        case PluginNativeActionKind.saveFile:
          final items=service.exportableResources(pluginId,session).where((r)=>action.id==null||r['id']==action.id).toList();
          if(items.isEmpty){
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('暂无可保存的文件')));
            return;
          }
          final selected=action.id!=null?items.single:await showDialog<Map<String,Object?>>(context:context,builder:(ctx)=>AlertDialog(
            title:Text('$name · 保存文件'),
            content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
              for(final item in items)ListTile(title:Text(item['name'] as String),onTap:()=>Navigator.pop(ctx,item)),
            ]))),
            actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('取消'))],
          ));
          if(!context.mounted || !active() || selected==null)return;
          if(Platform.isWindows || Platform.isLinux || Platform.isMacOS){
            // file_picker 13 returns a Uri and requires bytes for saveFile.
            // Reuse its existing directory chooser for a chunked file sink.
            final folder=await FilePicker.getDirectoryPath();
            if(!context.mounted || !active() || folder==null)return;
            final filename=selected['name'] as String;
            final destination=File('$folder${Platform.pathSeparator}$filename');
            final exists=await FileSystemEntity.type(destination.path,followLinks:false)!=FileSystemEntityType.notFound;
            if(!context.mounted || !active())return;
            final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
              title:Text(exists?'替换文件？':'保存文件？'),
              content:Text(filename),
              actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('取消')),
                FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(exists?'替换':'保存'))],
            ));
            if(!context.mounted || !active() || accepted!=true)return;
            await service.saveUserResourceTo(pluginId,session,selected['id'] as String,destination.path);
          }else{
            final bytes=await service.exportUserResource(pluginId,session,selected['id'] as String);
            if(!context.mounted || !active())return;
            final saved=await FilePicker.saveFile(dialogTitle:'保存文件',fileName:selected['name'] as String,bytes:bytes);
            if(saved==null)return;
          }
          if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('文件已保存')));
      }
    }catch(_){
      if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('操作失败，请重试。')));
    }finally{_busy=false;}
  }
}
