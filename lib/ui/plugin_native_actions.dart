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
    if(!context.mounted || !active())return;
    if(action.kind.isPlaybackControl){
      try{await service.runPlaybackControlAction(pluginId,session,action);}
      catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('播放操作失败，请重试。')));}
      return;
    }
    if(_busy)return;
    final name=service.installed.where((p)=>p.id==pluginId).firstOrNull?.manifest.name;
    if(name==null)return;
    _busy=true;
    try{
      switch(action.kind){
        case PluginNativeActionKind.play:
        case PluginNativeActionKind.pause:
        case PluginNativeActionKind.toggle:
        case PluginNativeActionKind.next:
        case PluginNativeActionKind.previous:
        case PluginNativeActionKind.seek:
        case PluginNativeActionKind.volume:
          break; // Handled before file-dialog serialization.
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
