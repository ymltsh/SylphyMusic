import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'design_system/iconography.dart';

import '../plugins/plugin_configuration.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_ui.dart';
import 'plugin_ui_components.dart';
import 'plugin_prompt_list.dart';
import 'plugin_ui_tree_view.dart';
import 'plugin_resource_image.dart';
import 'plugin_native_actions.dart';

class PluginToolsPage extends StatefulWidget {
  const PluginToolsPage({super.key, required this.service});
  final PluginService service;

  @override
  State<PluginToolsPage> createState() => _PluginToolsPageState();
}

class _PluginToolsPageState extends State<PluginToolsPage> {
  bool _busy = false;

  Future<void> _command(String id, String name, String label) async {
    if (_busy) return;
    final service = widget.service;
    final session = service.uiSession(id);
    if (session == null) return;
    setState(() => _busy = true);
    try {
      final result = await service.runCommand(id, name);
      if (!mounted || !identical(service.uiSession(id), session)) return;
      final output = const JsonEncoder.withIndent('  ').convert(result);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(label),
          content: SingleChildScrollView(
            child: SelectableText(output.length > 8192
                ? output.substring(0, 8192) + '\n…' : output),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
          ],
        ),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('插件操作失败')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.service,widget.service.prompts]),
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('插件工具')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PluginPromptList(service:widget.service),
            if (widget.service.uiPlugins.isEmpty && widget.service.prompts.pending.isEmpty)
              const ListTile(title: Text('没有可用的插件工具')),
            for (final plugin in widget.service.uiPlugins)
              Card(
                child: Column(
                  children: [
                    ListTile(title: Text(plugin.manifest.name)),
                    for (final page in plugin.manifest.ui.pages.entries)
                      ListTile(
                        leading: const SylphyIcon(Icons.extension_outlined),
                        title: Text(page.value),
                        trailing: const SylphyIcon(Icons.chevron_right),
                        onTap: _busy ? null : () {
                          final session = widget.service.uiSession(plugin.id);
                          if (session == null) return;
                          Navigator.of(context).push<void>(MaterialPageRoute(
                            builder: (_) => _PluginDynamicPage(
                              service: widget.service,
                              pluginId: plugin.id,
                              pluginName: plugin.manifest.name,
                              pageId: page.key,
                              title: page.value,
                              session: session,
                            ),
                          ));
                        },
                      ),
                    for (final command in plugin.manifest.ui.shortcuts)
                      ListTile(
                        leading: const SylphyIcon(Icons.play_arrow),
                        title: Text(plugin.manifest.commands[command]!),
                        onTap: _busy ? null : () => _command(
                          plugin.id, command, plugin.manifest.commands[command]!,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> openPluginPage(BuildContext context,PluginService service,String pluginId,String pageId,{String presentation='page'}) async {
  final record=service.uiPlugins.where((p)=>p.id==pluginId).firstOrNull;
  final session=service.uiSession(pluginId);
  final title=record?.manifest.ui.pages[pageId];
  if(record==null || session==null || title==null)return;
  final page=_PluginDynamicPage(service:service,pluginId:pluginId,pluginName:record.manifest.name,pageId:pageId,title:title,session:session,panel:presentation!='page');
  if(presentation=='sheet'){
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,
      builder:(context)=>FractionallySizedBox(heightFactor:.8,child:page));
  } else if(presentation=='dialog'){
    await showDialog<void>(context:context,builder:(context)=>Dialog(child:SizedBox(width:560,height:480,child:page)));
  } else {await Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>page));}
}

/// Same page contract and renderer, with the host owning the outer surface.
class PluginHomeCards extends StatelessWidget {
  const PluginHomeCards({super.key,required this.service});
  final PluginService service;
  @override Widget build(BuildContext context)=>ListenableBuilder(listenable:service,builder:(context,_){
    final pages=_contributedPages(service,home:true);
    if(pages.isEmpty)return const SizedBox.shrink();
    return Column(children:[
      for(final page in pages)Padding(padding:const EdgeInsets.only(top:16),
        child:_PluginDynamicPage(key:ValueKey((page.pluginId,page.id,page.session)),service:service,
          pluginId:page.pluginId,pluginName:page.pluginName,pageId:page.id,title:page.title,session:page.session,embedded:true)),
    ]);
  });
}

typedef _PageContribution=({String pluginId,String pluginName,String id,String title,Object session});
List<_PageContribution> _contributedPages(PluginService service,{required bool home}){
  final pages=<_PageContribution>[];
  for(final plugin in service.uiPlugins){
    if(!plugin.grantedPermissions.contains('ui.contribute'))continue;
    final session=service.uiSession(plugin.id);
    if(session==null)continue;
    final ui=plugin.manifest.ui;
    for(final id in home?ui.homePages:ui.navigationPages){
      pages.add((pluginId:plugin.id,pluginName:plugin.manifest.name,id:id,title:ui.pages[id]!,session:session));
    }
  }
  return pages;
}

/// Page navigation is a native menu, not a new tab/layout framework.
class PluginNavigationMenu extends StatelessWidget {
  const PluginNavigationMenu({super.key,required this.service,this.expanded=false});
  final PluginService service;
  final bool expanded;
  @override Widget build(BuildContext context)=>ListenableBuilder(listenable:service,builder:(context,_){
    final pages=_contributedPages(service,home:false);
    if(pages.isEmpty)return const SizedBox.shrink();
    Future<void> open(_PageContribution page)async{
      if(identical(service.uiSession(page.pluginId),page.session)){
        await openPluginPage(context,service,page.pluginId,page.id);
      }
    }
    if(expanded)return Padding(padding:const EdgeInsets.only(top:16),child:Card(child:Column(children:[
      for(final page in pages)ListTile(title:Text(page.title),subtitle:Text(page.pluginName),trailing:const SylphyIcon(Icons.chevron_right),onTap:()=>unawaited(open(page))),
    ])));
    return PopupMenuButton<_PageContribution>(tooltip:'插件页面',icon:const SylphyIcon(Icons.extension_outlined),
      itemBuilder:(_)=>[for(final page in pages)PopupMenuItem(value:page,child:Text('${page.pluginName} · ${page.title}'))],
      onSelected:(page)=>unawaited(open(page)));
  });
}

class _PluginDynamicPage extends StatefulWidget {
  const _PluginDynamicPage({
    super.key, required this.service, required this.pluginId, required this.pluginName,
    required this.pageId, required this.title, required this.session,
    this.panel=false,this.embedded=false,
  });
  final bool panel,embedded;
  final PluginService service;
  final String pluginId, pluginName, pageId, title;
  final Object session;

  @override
  State<_PluginDynamicPage> createState() => _PluginDynamicPageState();
}

class _PluginDynamicPageState extends State<_PluginDynamicPage> {
  var _form = GlobalKey<FormState>();
  Map<String, Object?> _values = {};
  PluginPageModel? _model;
  bool _busy = false;
  bool _error = false;
  bool _dirty = false, _pendingRefresh = false, _scheduled = false, _visible = false;

  bool get _active => identical(
    widget.service.uiSession(widget.pluginId), widget.session,
  );

  @override
  void initState() {
    super.initState();
    widget.service.uiInvalidations.addListener(_invalidated);
    if(widget.embedded){
      _pendingRefresh=true;
    }else{
      unawaited(_load());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = ModalRoute.isCurrentOf(context) ?? true;
    _scheduleRefresh();
  }

  void _invalidated() {
    final update = widget.service.uiInvalidations.latest;
    if (!mounted || !_active || update == null ||
        !update.matches(widget.pluginId, widget.session, 'page', widget.pageId)) return;
    setState(() => _pendingRefresh = true);
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    if (!_pendingRefresh || _scheduled || _busy || _dirty || !_active || !_visible) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted && _pendingRefresh && !_busy && !_dirty && _active && _visible) {
        unawaited(_load());
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    widget.service.uiInvalidations.removeListener(_invalidated);
    super.dispose();
  }

  Future<void> _load([String? action,Object? value]) async {
    if (_busy || !_active) return;
    if (action != null) {
      if(!_visible)return;
      if (!(_form.currentState?.validate() ?? false)) return;
      _form.currentState!.save();
    }
    setState(() { _busy = true; _error = false; _pendingRefresh = false; });
    try {
      final model = await widget.service.loadPage(
        pluginId: widget.pluginId, pageId: widget.pageId,
        session: widget.session, previous: action == null ? null : _model,
        action: action, value:value, values: action == null ? const {} : Map.of(_values),
        isCurrent:()=>mounted && _active && (action==null || _visible),
      );
      if (!mounted || !_active) return;
      setState(() {
        _model = model;
        _dirty = false;
        _values = PluginConfigField.resolve(model.fields, null);
        _form = GlobalKey<FormState>();
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _scheduleRefresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final model = _model;
      final content = !_active
              ? const Center(child: Text('插件已停用'))
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      shrinkWrap:widget.embedded,
                      physics:widget.embedded?const NeverScrollableScrollPhysics():null,
                      children: [
                        if (_busy) const LinearProgressIndicator(),
                        if (_pendingRefresh && _dirty)
                          ListTile(title: const Text('有新内容可刷新'),
                            trailing: TextButton(onPressed: _busy ? null : () async {
                              final discard = await showDialog<bool>(context: context,
                                builder: (ctx) => AlertDialog(title: const Text('刷新将清除未保存的输入，继续吗？'),
                                  actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('刷新'))]));
                              if (mounted && discard == true) await _load();
                            }, child: const Text('刷新'))),
                        if (_error) ...[
                          const Text('加载失败，请重试。'),
                          TextButton(
                            onPressed: _busy ? null : () => _load(),
                            child: const Text('重试'),
                          ),
                        ],
                        if (model != null)
                          Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if(model.tree!=null) PluginUiTreeView(node:model.tree!,busy:_busy||_error,
                                  canNativeAction:(action)=>widget.service.canNativeAction(widget.pluginId,widget.session,action),
                                  onNativeAction:(action){if(mounted && _active && _visible && !_busy && !_error && identical(model,_model))unawaited(PluginNativeActions.run(context,widget.service,widget.pluginId,widget.session,action));},
                                  imageBuilder:(node)=>PluginResourceImage(service:widget.service,pluginId:widget.pluginId,session:widget.session,node:node),
                                  onAction:(id,value)=>unawaited(_load(id,value)),
                                  onPage:(id,presentation)=>unawaited(openPluginPage(context,widget.service,widget.pluginId,id,presentation:presentation)),
                                  fieldBuilder:(id)=>PluginSettingFields(fields:model.fields.where((f)=>f.key==id).toList(),values:_values,busy:_busy||_error,changed:()=>setState(()=>_dirty=true))),
                                if(model.tree==null)...[
                                for (final text in model.text)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: SelectableText(text),
                                  ),
                                for (final block in model.blocks)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: PluginPresentationBlock(block: block),
                                  ),
                                PluginSettingFields(
                                  fields: model.fields,
                                  values: _values,
                                  busy: _busy || _error,
                                  changed: () => setState(() => _dirty = true),
                                ),
                                for (final action in model.actions.entries)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: FilledButton(
                                      onPressed: _busy || _error ? null : () => _load(action.key),
                                      child: Text(action.value),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
      if(widget.embedded)return Card(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        ListTile(title:Text(widget.title),subtitle:Text(widget.pluginName),
          trailing:IconButton(tooltip:'打开',icon:const SylphyIcon(Icons.open_in_full),onPressed:()=>unawaited(openPluginPage(context,widget.service,widget.pluginId,widget.pageId)))),
        content,
      ]));
      return Scaffold(
        appBar: AppBar(title: Text(widget.title==widget.pluginName?widget.title:'${widget.pluginName} · ${widget.title}'),
          automaticallyImplyLeading:!widget.panel,
          actions:widget.panel?[IconButton(tooltip:'关闭',onPressed:()=>Navigator.pop(context),icon:const SylphyIcon(Icons.close))]:null),
        body: SafeArea(child:content),
      );
    },
  );
}
