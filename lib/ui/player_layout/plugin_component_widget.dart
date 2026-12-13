import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/player_layout.dart';
import '../../plugins/plugin_service.dart';

/// One UI-owned request generation per visible layout instance. Never call
/// a guest in build(), on playback ticks, or in an editor preview.
class PluginComponentWidget extends StatefulWidget {
  const PluginComponentWidget({
    super.key, required this.service, required this.element,
    required this.track, required this.preview, required this.color,
  });
  final PluginService service;
  final PlayerElement element;
  final TrackRef? track;
  final bool preview;
  final Color? color;

  @override
  State<PluginComponentWidget> createState() => _PluginComponentWidgetState();
}

class _PluginComponentWidgetState extends State<PluginComponentWidget> {
  String? _text;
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
    final visible = ModalRoute.isCurrentOf(context) ?? true;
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
        oldWidget.preview != widget.preview) {
      _schedule('open');
    } else if (oldWidget.track != widget.track &&
        widget.service.playerComponent(widget.element.pluginId,
            widget.element.componentId)?.refreshOnTrackChange == true) {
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
    _text = null;
    _busy = false;
    _event = event;
    if (widget.preview || !_visible || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || widget.preview || !_visible) return;
      unawaited(_load(_event));
    });
  }

  Future<void> _load(String event) async {
    final e = widget.element;
    if (!mounted || widget.preview || !_visible || _busy || e.pluginId == null ||
        e.componentId == null ||
        widget.service.playerComponent(e.pluginId,e.componentId) == null) return;
    final request = ++_request;
    setState(() { _busy = true; _text = null; });
    bool valid() => mounted && !widget.preview && _visible && _request == request;
    final text = await widget.service.loadPlayerComponent(
      pluginId: e.pluginId!, componentId: e.componentId!, instanceId: e.id,
      event: event, isCurrent: valid,
    );
    if (!valid()) return;
    setState(() { _text = text; _busy = false; });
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
    final text = widget.preview ? label : component == null
        ? '插件组件不可用' : _busy ? '加载中…' : _text ?? '点击刷新';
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
