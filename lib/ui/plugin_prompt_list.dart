import 'package:flutter/material.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_prompts.dart';
import '../plugins/plugin_configuration.dart';
import 'plugin_ui_components.dart';

/// The user chooses when to respond. Always identify the requesting plugin.
class PluginPromptList extends StatelessWidget {
  const PluginPromptList({super.key,required this.service});
  final PluginService service;
  @override
  Widget build(BuildContext context)=>ListenableBuilder(
    listenable:service.prompts,
    builder:(context,_)=>Column(
      children:[
        for(final prompt in service.prompts.pending)
          if(service.running(prompt.owner.id))
            ListTile(
              leading:const Icon(Icons.chat_bubble_outline),
              title:Text(prompt.title),
              subtitle:Text(service.installed.where((p)=>p.id==prompt.owner.id).firstOrNull?.manifest.name??prompt.owner.id),
              trailing:const Icon(Icons.chevron_right),
              onTap:()=>_open(context,prompt),
            ),
      ],
    ),
  );

  Future<void> _open(BuildContext context,PluginPrompt prompt)async {
    final name=service.installed.where((p)=>p.id==prompt.owner.id).firstOrNull?.manifest.name;
    if(name==null)return;
    final form=GlobalKey<FormState>();
    final values=PluginConfigField.resolve(prompt.fields,null);
    final result=await showDialog<bool>(
      context:context,
      builder:(ctx)=>ListenableBuilder(
        listenable:service.prompts,
        builder:(ctx,_) {
          final active=service.prompts.pending.contains(prompt);
          return AlertDialog(
            title:Text(name),
            content:SingleChildScrollView(child:Form(key:form,child:Column(
              mainAxisSize:MainAxisSize.min,
              crossAxisAlignment:CrossAxisAlignment.start,
              children:[
                Text(prompt.title,style:Theme.of(ctx).textTheme.titleMedium),
                if(prompt.message.isNotEmpty)Text(prompt.message),
                if(active && prompt.fields.isNotEmpty)...[
                  const SizedBox(height:12),
                  PluginSettingFields(fields:prompt.fields,values:values),
                ],
                if(!active)const Text('此请求已失效。'),
              ],
            ))),
            actions:[
              TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(active?'取消':'关闭')),
              if(active)FilledButton(onPressed:(){
                if(form.currentState?.validate()!=true)return;
                form.currentState!.save();
                Navigator.pop(ctx,true);
              },child:const Text('确认')),
            ],
          );
        },
      ),
    );
    if(!context.mounted)return;
    service.prompts.respond(prompt,accepted:result==true,values:values);
  }
}
