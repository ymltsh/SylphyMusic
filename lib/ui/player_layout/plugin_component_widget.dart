import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/player_layout.dart';
import '../../plugins/plugin_service.dart';
import '../../plugins/plugin_player_components.dart';
import '../plugin_ui_tree_view.dart';
import '../plugin_resource_image.dart';
import '../plugin_native_actions.dart';
import '../plugin_tools_page.dart';
import '../plugin_surface_visibility.dart';

/// One UI-owned request generation per visible layout instance. Never call
/// a guest in build(), on playback ticks, or in an editor preview.
class PluginComponentWidget extends StatefulWidget {
  const PluginComponentWidget({
    super.key, required this.service, required this.element,
    required this.track, required this.preview, required this.color,
    this.shortcut=false,
  });
  final bool shortcut;
  final PluginService service;
  final PlayerElement element;
  final TrackRef? track;
  final bool preview;
  final Color? color;

  @override
  State<PluginComponentWidget> createState() => _PluginComponentWidgetState();
}

class _PluginComponentWidgetState extends State<PluginComponentWidget> {
  PluginComponentModel? _model;
  bool _busy = false;
  int _request = 0;
  bool _scheduled = false;
  bool _visible = false;
  bool _pendingRefresh = false;
  String _event = 'open';

  @override
  void initState() {
    super.initState();
    widget.service.playerComponentRevision.addListener(_changed);
    widget.service.uiInvalidations.addListener(_invalidated);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = pluginSurfaceVisible(context);
    if (_visible != visible) {
      _visible = visible;
      _schedule('open');
    }
  }

  @override
  void didUpdateWidget(covariant PluginComponentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.service, widget.service)) {
      oldWidget.service.playerComponentRevision.removeListener(_changed);
      oldWidget.service.uiInvalidations.removeListener(_invalidated);
      widget.service.playerComponentRevision.addListener(_changed);
      widget.service.uiInvalidations.addListener(_invalidated);
    }
    if (!identical(oldWidget.service, widget.service) ||
        oldWidget.element.pluginId != widget.element.pluginId ||
        oldWidget.element.componentId != widget.element.componentId ||
        oldWidget.preview != widget.preview || oldWidget.shortcut!=widget.shortcut) {
      _schedule('open');
    } else if (oldWidget.track != widget.track &&
        widget.service.canRefreshComponentOnTrack(widget.element.pluginId,
            widget.element.componentId)) {
      _schedule('trackChanged');
    }
  }

  void _invalidated() {
    final e = widget.element;
    final update = widget.service.uiInvalidations.latest;
    if (!mounted || widget.preview || !_visible || e.pluginId == null || e.componentId == null ||
        update == null || !update.matches(e.pluginId!, widget.service.uiSession(e.pluginId!), 'component', e.componentId!)) return;
    if (_busy) { _pendingRefresh = true; return; }
    setState(() => _schedule('refresh'));
  }

  void _changed() {
    if (!mounted) return;
    setState(() => _schedule('open'));
  }

  void _schedule(String event) {
    _request++;
    _pendingRefresh = false;
    // Keep a valid rendered model during ordinary refreshes. Invalidate
    // immediately on a session/context change or when leaving the surface.
    if(event!='refresh' || !_visible || widget.preview)_model = null;
    _busy = false;
    _event = event;
    if (widget.preview || !_visible || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || widget.preview || !_visible) return;
      unawaited(_load(_event));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _load(String event,{String? action,Object? value}) async {
    final e = widget.element;
    final component = widget.service.playerComponent(e.pluginId,e.componentId);
    if (!mounted || widget.preview || !_visible || _busy || e.pluginId == null ||
        e.componentId == null || component == null ||
        (!widget.shortcut && !component.canvas)) return;
    final previous=_model;
    if(action!=null && (!(ModalRoute.isCurrentOf(context)??true) ||
        previous?.acceptsAction(action,value)!=true))return;
    final request = ++_request;
    setState(() { _busy = true; });
    bool valid() => mounted && !widget.preview && _visible && _request == request;
    final model = await widget.service.loadPlayerComponent(
      pluginId: e.pluginId!, componentId: e.componentId!, instanceId: e.id,
      event: event, isCurrent: valid,shortcut:widget.shortcut,
      previous:action==null?null:previous,action:action,value:value,
    );
    if (!valid()) return;
    setState(() { _model = model; _busy = false; });
    if (_pendingRefresh) setState(() => _schedule('refresh'));
  }

  @override
  void dispose() {
    _request++;
    widget.service.playerComponentRevision.removeListener(_changed);
    widget.service.uiInvalidations.removeListener(_invalidated);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final component = widget.service.playerComponent(e.pluginId,e.componentId);
    final label = component?.label ?? e.componentId ?? '插件组件';
    if (!widget.preview && !widget.shortcut && component?.canvas == false) {
      return const SizedBox.shrink();
    }
    if(widget.shortcut && (_model?.layout?.tree==null || widget.preview)){
      if(component==null)return const SizedBox.shrink();
      return IconButton(tooltip:label,color:widget.color,
        onPressed:widget.preview||_busy||!_visible?null:()=>unawaited(_load('refresh')),
        icon:Icon(pluginIcon(component.quickIcon??'extension')));
    }
    final tree=_model?.layout?.tree;
    final session=e.pluginId==null?null:widget.service.uiSession(e.pluginId!);
    final model=_model;
    bool validAction()=>mounted && _visible && !_busy && !_scheduled && !widget.preview &&
        (ModalRoute.isCurrentOf(context)??true) &&
        identical(_model,model) && session!=null && identical(widget.service.uiSession(e.pluginId!),session);
    if(!widget.preview && component!=null && tree!=null){
      final rendered=PluginUiTreeView(node:tree,busy:_busy||_scheduled||!_visible,color:widget.color,
        canNativeAction:(action)=>session!=null && widget.service.canNativeAction(e.pluginId!,session,action),
        onNativeAction:(action){if(validAction() && session!=null)unawaited(PluginNativeActions.run(context,widget.service,e.pluginId!,session,action));},
        imageBuilder:(node)=>session==null?const SizedBox.shrink():PluginResourceImage(service:widget.service,pluginId:e.pluginId!,session:session,node:node),
        onAction:(id,value){if(validAction())unawaited(_load('action',action:id,value:value));},
        onPage:(id,presentation){if(validAction())unawaited(openPluginPage(context,widget.service,e.pluginId!,id,presentation:presentation));});
      return ClipRRect(borderRadius:BorderRadius.circular(e.radius),child:widget.shortcut
        ? Center(child:rendered) : SingleChildScrollView(child:rendered));
    }
    final text = widget.preview ? label : component == null
        ? '插件已停用' : _busy ? '加载中…' : _model?.text ?? '重试';
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(e.radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.preview || !_visible || component == null || _busy ? null :
            () => unawaited(_load('refresh')),
        child: Semantics(
          label: label,
          child: Container(
            alignment: switch(e.align) {
              'left' => Alignment.centerLeft,
              'right' => Alignment.centerRight,
              _ => Alignment.center,
            },
            padding: const EdgeInsets.all(4),
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              textAlign: switch(e.align) {
                'left' => TextAlign.left,
                'right' => TextAlign.right,
                _ => TextAlign.center,
              },
              style: TextStyle(
                color: widget.color ?? Theme.of(context).colorScheme.onSurface,
                fontSize: e.fontSize, fontWeight: e.lyricFontWeight,
                height: e.lyricLineHeight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
