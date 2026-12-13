import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../design_system/material_popup_menu.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/player_layout.dart';
import '../../plugins/plugin_player_styles.dart';
import '../system_bars.dart';
import 'layout_editing.dart';
import 'layout_renderer.dart';
import '../design_system/adaptive_collapsing_chrome.dart';
import '../design_system/miuix_adaptive.dart';
import '../design_system/iconography.dart';

enum _CanvasMode { current, portrait, wide }

class PlayerLayoutEditor extends StatefulWidget {
  const PlayerLayoutEditor({
    super.key,
    required this.app,
    required this.initial,
    required this.theme,
    required this.track,
    required this.lyrics,
  });
  final SylphyApp app;
  final PlayerLayout initial;
  final ThemeData theme;
  final Track? track;
  final Future<String?>? lyrics;
  @override
  State<PlayerLayoutEditor> createState() => _PlayerLayoutEditorState();
}

class _PlayerLayoutEditorState extends State<PlayerLayoutEditor> {
  late final draft = PlayerLayoutDraft(widget.initial);
  bool snapping = true, preview = false, saving = false;
  int divisions = 4;
  _CanvasMode canvasMode = _CanvasMode.current;
  String? error;
  Rect? gestureFrame;
  Offset gestureDelta = Offset.zero;
  List<double> vertical = [], horizontal = [];
  bool allowPop = false;

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(() => error = '操作失败，请检查布局文件、保存位置或存储空间后重试');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _save({bool asNew = false}) => _run(() async {
    await widget.app.playerLayouts.save(
      draft.value,
      asNew: asNew || draft.value.id.startsWith('builtin-'),
    );
    if (!mounted) return;
    setState(() {
      allowPop = true;
      draft.baseline = draft.value.encode();
    });
    Navigator.pop(context);
  });

  Future<void> _leave() async {
    if (!draft.dirty) {
      setState(() => allowPop = true);
      Navigator.pop(context);
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('放弃未保存的布局？'),
        content: const Text('未保存的布局和样式将被丢弃。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('继续编辑'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('放弃修改'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => allowPop = true);
      Navigator.pop(context);
    }
  }

  /// Matches playback: the canvas reaches behind the status bar, retaining
  /// side/bottom safe insets and the 1200 dp content cap.
  Size _playerCanvas(BuildContext context) {
    if (canvasMode == _CanvasMode.portrait) return const Size(390, 844);
    if (canvasMode == _CanvasMode.wide) return const Size(1100, 700);
    final screen = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    return Size(
      math.min(
        1200,
        math.max(280, screen.width - padding.left - padding.right),
      ),
      math.max(320, screen.height - padding.bottom),
    );
  }

  Rect _normalised(Rect pixels, Size canvas) {
    final width = (pixels.width / canvas.width).clamp(.01, 1.0);
    final height = (pixels.height / canvas.height).clamp(.01, 1.0);
    return Rect.fromLTWH(
      (pixels.left / canvas.width).clamp(0.0, 1 - width),
      (pixels.top / canvas.height).clamp(0.0, 1 - height),
      width,
      height,
    );
  }

  Rect _defaultFrame(PlayerPart type, Size canvas) {
    final width = canvas.width, height = canvas.height;
    final side = math.min(width, height) * .56;
    Rect px(double left, double top, double w, double h) =>
        Rect.fromLTWH(left, top, w, h);
    return switch (type) {
      PlayerPart.cover => _normalised(
        px((width - side) / 2, height * .08, side, side),
        canvas,
      ),
      PlayerPart.title => _normalised(
        px(width * .08, height * .55, width * .84, 52),
        canvas,
      ),
      PlayerPart.artist => _normalised(
        px(width * .08, height * .625, width * .84, 30),
        canvas,
      ),
      PlayerPart.lyrics => _normalised(
        px(width * .08, height * .68, width * .84, 130),
        canvas,
      ),
      PlayerPart.audioInfo => _normalised(
        width > PlayerLayout.wideBreakpoint
            ? px(width * .55, height * .74, width * .40, 28)
            : px(width * .08, height * .845, width * .84, 28),
        canvas,
      ),
      PlayerPart.progress => _normalised(
        px(width * .08, height * .84, width * .84, 68),
        canvas,
      ),
      PlayerPart.quickActions => _normalised(
        px(width * .08, height * .75, width * .84, 48),
        canvas,
      ),
      PlayerPart.controls => _normalised(
        px(width * .06, height * .915, width * .88, 70),
        canvas,
      ),
      PlayerPart.queue || PlayerPart.favorite => _normalised(
        px(width / 2 - 24, height * .45, 48, 48),
        canvas,
      ),
      PlayerPart.plugin => _normalised(
        px(width * .15, height * .4, width * .7, 64), canvas,
      ),
      PlayerPart.decoration => _normalised(
        px(width * .1, height * .1, width * .3, height * .2),
        canvas,
      ),
    };
  }

  void _add() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final type in PlayerPart.values.where(
            (type) =>
                type != PlayerPart.plugin && (type != PlayerPart.quickActions ||
                !draft.value.elements.any(
                  (e) => e.type == PlayerPart.quickActions,
                )),
          ))
            ListTile(
              title: Text(partLabels[type]!),
              onTap: () {
                Navigator.pop(context);
                if (draft.value.elements.length >= PlayerLayout.maxElements) {
                  setState(() => error = '最多支持 33 个组件');
                  return;
                }
                final element = PlayerElement.create(
                  id: const Uuid().v4(),
                  type: type,
                  frame: _defaultFrame(type, const Size(390,844)),
                  wideFrame: _defaultFrame(type, const Size(1100,700)),
                );
                draft.change(
                  draft.value.copyWith(
                    elements: [...draft.value.elements, element],
                  ),
                );
                draft.select(element.id);
              },
            ),
          for (final plugin in widget.app.plugins.playerComponentPlugins)
            for (final component in plugin.manifest.playerComponents.values)
              if (component.canvas && widget.app.plugins.playerComponent(plugin.id, component.id) != null)
                ListTile(
                  leading: const SylphyIcon(Icons.extension_outlined),
                  title: Text(component.label),
                  subtitle: Text(plugin.manifest.name),
                  onTap: () {
                    Navigator.pop(context);
                    if (widget.app.plugins.playerComponent(plugin.id, component.id)?.canvas != true) return;
                    if (draft.value.elements.length >= PlayerLayout.maxElements) {
                      setState(() => error = '最多支持 33 个组件');
                      return;
                    }
                    final element = PlayerElement.create(
                      id: const Uuid().v4(), type: PlayerPart.plugin,
                      pluginId: plugin.id, componentId: component.id,
                      frame: _defaultFrame(PlayerPart.plugin, const Size(390,844)),
                      wideFrame: _defaultFrame(PlayerPart.plugin, const Size(1100,700)),
                    );
                    draft.change(draft.value.copyWith(elements: [...draft.value.elements, element]));
                    draft.select(element.id);
                  },
                ),
        ],
      ),
    ),
  );

  String _elementLabel(PlayerElement e) => e.type == PlayerPart.plugin
      ? widget.app.plugins.playerComponent(e.pluginId,e.componentId)?.label ??
          '插件组件 · '+(e.componentId ?? '')
      : partLabels[e.type]!;

  PlayerElement _withFrame(PlayerElement e, Rect frame, Size canvas) =>
      canvas.width > PlayerLayout.wideBreakpoint
      ? e.copyWith(wideFrame: frame)
      : e.copyWith(frame: frame);

  void _start(PlayerElement e, Size size) {
    draft.select(e.id);
    if (e.locked) return;
    draft.begin();
    gestureFrame = draft.value.bounds(e, size);
    gestureDelta = Offset.zero;
  }

  void _drag(
    PlayerElement e,
    Size size,
    Offset delta,
    double scale, {
    bool resize = false,
  }) {
    final before = gestureFrame;
    if (e.locked || before == null) return;
    gestureDelta += delta / scale;
    final square = e.square;
    final proposed = resize
        ? Rect.fromLTWH(
            before.left,
            before.top,
            square
                ? before.width +
                      (gestureDelta.dx.abs() > gestureDelta.dy.abs()
                          ? gestureDelta.dx
                          : gestureDelta.dy)
                : before.width + gestureDelta.dx,
            square
                ? before.height +
                      (gestureDelta.dx.abs() > gestureDelta.dy.abs()
                          ? gestureDelta.dx
                          : gestureDelta.dy)
                : before.height + gestureDelta.dy,
          )
        : before.shift(gestureDelta);
    final result = PlayerSnapEngine.constrain(
      proposed,
      size,
      divisions: divisions,
      enabled: snapping,
      resize: resize,
      square: square,
      minimum: e.minimumSize,
    );
    final frame = _normalised(constrainPlayerBounds(e, result.frame, size), size);
    draft.update(_withFrame(e, frame, size));
    setState(() {
      vertical = result.vertical;
      horizontal = result.horizontal;
    });
  }

  void _end() {
    draft.commit();
    gestureFrame = null;
    setState(() {
      vertical = [];
      horizontal = [];
    });
  }

  Widget _canvas(
    BuildContext context,
    Size size,
    double scale,
    ThemeData theme,
  ) {
    final data = PlayerWidgetContext(
      app: widget.app,
      track: widget.track,
      lyrics: widget.lyrics,
      preview: true,
    );
    return SizedBox(
      width: size.width,
      height: size.height,
      child: Stack(
        children: [
          Positioned.fill(
            child: PlayerLayoutBackground(layout: draft.value, data: data),
          ),
          if (!preview)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GridPainter(
                    divisions: divisions,
                    enabled: snapping,
                    scale: scale,
                  ),
                ),
              ),
            ),
          for (final e in draft.value.elements.where((e) => !e.hidden))
            Positioned.fromRect(
              key: ValueKey('editor-element/${e.id}'),
              rect: draft.value.bounds(e, size),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: PlayerWidgetRegistry.build(context, e, data),
                    ),
                  ),
                  if (!preview)
                    Positioned.fill(
                      child: GestureDetector(
                        key: ValueKey('edit-${e.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => draft.select(e.id),
                        onPanStart: (_) => _start(e, size),
                        onPanUpdate: (details) =>
                            _drag(e, size, details.delta, scale),
                        onPanEnd: (_) => _end(),
                        onPanCancel: _end,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape:
                                e.type == PlayerPart.cover &&
                                    e.coverStyle == PlayerCoverStyle.vinyl
                                ? BoxShape.circle
                                : BoxShape.rectangle,
                            borderRadius:
                                e.type == PlayerPart.cover &&
                                    e.coverStyle == PlayerCoverStyle.rounded
                                ? BorderRadius.circular(e.radius)
                                : null,
                            border: Border.all(
                              color: draft.selectedId == e.id
                                  ? theme.colorScheme.primary
                                  : Colors.transparent,
                              width: 2 / scale,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!preview &&
                      draft.selectedId == e.id &&
                      !e.locked &&
                      e.type == PlayerPart.cover)
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: IgnorePointer(
                        child: Container(
                          width: 10 / scale,
                          height: 10 / scale,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  if (!preview && draft.selectedId == e.id && !e.locked)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: GestureDetector(
                        key: const ValueKey('resize-handle'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => _start(e, size),
                        onPanUpdate: (details) =>
                            _drag(e, size, details.delta, scale, resize: true),
                        onPanEnd: (_) => _end(),
                        onPanCancel: _end,
                        child: Container(
                          width: 36 / scale,
                          height: 36 / scale,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(8 / scale),
                          ),
                          child: SylphyIcon(
                            Icons.open_in_full,
                            color: theme.colorScheme.onPrimary,
                            size: 18 / scale,
                          ),
                        ),
                      ),
                    ),
                  if (!preview && draft.selectedId == e.id)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: Colors.black87,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 3 / scale,
                              vertical: 1 / scale,
                            ),
                            child: Text(
                              '${_elementLabel(e)}${e.locked ? ' · 已锁定' : ''}',
                              style: TextStyle(
                                fontSize: 10 / scale,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          // Quick actions are rendered by the same editable component loop
          // as progress, so moving either frame never changes the other.
          if (!preview && (vertical.isNotEmpty || horizontal.isNotEmpty))
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GuidePainter(
                    vertical,
                    horizontal,
                    scale: scale,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> update, {
    String? valueLabel,
    String Function(double)? semanticLabel,
    int? steps,
    Key? sliderKey,
  }) => Row(
    children: [
      SizedBox(
        width: 64,
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
      Expanded(
        child: Slider(
          key: sliderKey,
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: steps,
          label: valueLabel,
          semanticFormatterCallback: semanticLabel,
          onChangeStart: (_) => draft.begin(),
          onChangeEnd: (_) => draft.commit(),
          onChanged: update,
        ),
      ),
      SizedBox(
        width: valueLabel == null ? 44 : 68,
        child: Text(
          valueLabel ?? value.toStringAsFixed(value <= 1 ? 2 : 0),
          textAlign: TextAlign.end,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    ],
  );

  Widget _pill({
    required Widget label,
    required bool selected,
    required ValueChanged<bool>? onSelected,
    Key? key,
    double width = 96,
  }) => SizedBox(
    width: width,
    height: 40,
    child: ChoiceChip(
      key: key,
      label: SizedBox(
        width: double.infinity,
        child: Center(child: label),
      ),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      labelPadding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  void _updateProperty(PlayerElement element, PlayerProperty property, Object? value) {
    final current = draft.selected;
    if (current == null || current.id != element.id || current.locked) return;
    draft.update(property.write(current, value));
  }

  Widget _sectionCard(
    String title,
    List<Widget> children, {
    Widget? action,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SylphyAdaptiveCard(
      materialFilled: true,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (action != null) action,
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    ),
  );

  List<Widget> _visualParameters(PlayerStyleTarget target,String? ref,
      Map<String,Object> values,void Function(Map<String,Object>) update) {
    final style = widget.app.plugins.playerStyle(ref,target)?.resolve(values);
    if (style == null) return const [];
    void write(String key,Object value) => update(Map.unmodifiable({...values,key:value}));
    return [
      for (final p in style.parameters)
        if (p.isColor)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(p.label),
            subtitle: Text(p.value is int
              ? '#${(p.value as int).toRadixString(16).padLeft(8,'0')}'
              : p.value.toString()),
            trailing: const Icon(Icons.palette_outlined),
            onTap: () async {
              final value = await _visualColorDialog(p);
              if (mounted && value != null) write(p.path,value);
            },
          )
        else
          _slider(p.label,(p.value as num).toDouble(),p.min!,p.max!,
            (v) => write(p.path,v), valueLabel:(p.value as num).toStringAsFixed(2)),
      if (values.isNotEmpty)
        TextButton(onPressed:()=>update(const {}),child:const Text('恢复样式默认参数')),
    ];
  }

  Future<Object?> _visualColorDialog(PluginStyleParameter parameter) async {
    final value = parameter.value;
    final controller = TextEditingController(text: value is int
      ? value.toRadixString(16).padLeft(8,'0') : '');
    try {
      return await showDialog<Object>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(parameter.label),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          for (final entry in const {
            'primary':'主题主色','secondary':'主题辅色','surface':'背景',
            'onSurface':'前景','primaryContainer':'主色容器',
            'secondaryContainer':'辅色容器','onPrimary':'主色前景','transparent':'透明',
          }.entries)
            ListTile(title:Text(entry.value),onTap:()=>Navigator.pop(ctx,entry.key)),
          TextField(controller:controller,decoration:const InputDecoration(labelText:'自定义 ARGB（8 位十六进制）')),
        ])),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('取消')),
          TextButton(onPressed:(){
            final text = controller.text.trim().replaceFirst('#','');
            if (!RegExp(r'^[0-9a-fA-F]{8}
    final choices = widget.app.plugins.playerStyleChoices(target);
    if (choices.isEmpty && selected == null) return const SizedBox.shrink();
    return _choices({
      '': '原生样式',
      ...choices,
      if (selected != null && !choices.containsKey(selected)) selected: '插件样式不可用',
    }, selected ?? '', (value) => update(value == '' ? null : value as String));
  }

  PlayerStyleTarget? _visualTarget(PlayerPart type) => switch (type) {
    PlayerPart.cover => PlayerStyleTarget.cover,
    PlayerPart.progress => PlayerStyleTarget.progress,
    PlayerPart.controls => PlayerStyleTarget.controls,
    PlayerPart.decoration => PlayerStyleTarget.decoration,
    _ => null,
  };

  Widget _choices(Map<Object, String> choices, Object? current, ValueChanged<Object> update) =>
      Wrap(
        spacing: 8, runSpacing: 8,
        children: [
          for (final option in choices.entries)
            _pill(label: Text(option.value), selected: current == option.key,
                onSelected: (_) => update(option.key)),
        ],
      );

  Future<void> _customColor(PlayerElement e, PlayerProperty property) async {
    final current = property.read(e);
    final controller = TextEditingController(
      text: current is int ? current.toRadixString(16).padLeft(8, '0') : 'ffffffff',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        String? error;
        return StatefulBuilder(builder: (context, setState) => AlertDialog(
          title: Text(property.label),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: 'ARGB 十六进制（8 位）', errorText: error),
            maxLength: 8,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
            FilledButton(onPressed: () {
              final text = controller.text.trim();
              final color = int.tryParse(text, radix: 16);
              if (text.length != 8 || color == null || color < 0 || color > 0xffffffff) {
                setState(() => error = '请输入 8 位十六进制颜色');
                return;
              }
              Navigator.pop(context, color);
            }, child: const Text('应用')),
          ],
        ));
      },
    );
    controller.dispose();
    if (mounted && result != null) _updateProperty(e, property, result);
  }

  Widget _property(PlayerElement e, PlayerProperty property) {
    final value = property.read(e);
    void update(Object? next) => _updateProperty(e, property, next);
    switch (property.kind) {
      case PlayerPropertyKind.number:
        return _slider(property.label, (value as num).toDouble(), property.min, property.max,
          update, steps: property.steps,
          valueLabel: property.format((value as num).toDouble()));
      case PlayerPropertyKind.spacing:
        return Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('自动均分'),
            value: value == null,
            onChanged: (automatic) => update(automatic ? null : 12.0),
          ),
          if (value != null)
            _slider(property.label, (value as num).toDouble(), property.min, property.max,
              update, steps: property.steps, valueLabel: property.format((value as num).toDouble())),
        ]);
      case PlayerPropertyKind.flag:
        return SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(property.label),
          value: value as bool, onChanged: update);
      case PlayerPropertyKind.choice:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(property.label), const SizedBox(height: 6),
          _choices(property.choices, value, update),
        ]);
      case PlayerPropertyKind.color:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(property.label), const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final option in property.choices.entries)
              _pill(label: Text(option.value), selected: option.key == value,
                onSelected: (_) => update(option.key)),
            for (final color in const [0xffffffff, 0xff000000, 0xff82c7e4, 0xffe8bca3, 0xffb3d6a6])
              _pill(width: 48, label: SylphyIcon(Icons.circle, color: Color(color)),
                selected: color == value, onSelected: (_) => update(color)),
            _pill(label: const Text('自定义'), selected: value is int &&
                !property.choices.containsKey(value) &&
                !(const [0xffffffff, 0xff000000, 0xff82c7e4, 0xffe8bca3, 0xffb3d6a6]).contains(value),
                onSelected: (_) => _customColor(e, property)),
          ]),
        ]);
    }
  }

  Widget _geometry(PlayerElement e, Size canvas) {
    final rect = draft.value.bounds(e, canvas);
    void change(Rect proposed) {
      final current = draft.selected;
      if (current == null || current.id != e.id || current.locked) return;
      final adjusted = constrainPlayerBounds(current, proposed, canvas);
      draft.update(_withFrame(current, _normalised(adjusted, canvas), canvas));
    }
    Widget dimension(String label, double value, double min, double max, ValueChanged<double> update) {
      if (max <= min) return ListTile(title: Text(label), trailing: Text('${value.round()} dp'));
      return _slider(label, value, min, max, update, valueLabel: '${value.round()} dp');
    }
    final min = e.minimumSize;
    return Column(children: [
      dimension('X', rect.left, 0, canvas.width - rect.width, (v) => change(rect.shift(Offset(v-rect.left, 0)))),
      dimension('Y', rect.top, 0, canvas.height - rect.height, (v) => change(rect.shift(Offset(0, v-rect.top)))),
      if (e.square)
        dimension('尺寸', rect.width, math.min(min.width, math.min(canvas.width,canvas.height)),
          math.min(canvas.width,canvas.height), (v) => change(Rect.fromCenter(center: rect.center,width:v,height:v)))
      else ...[
        dimension('宽度', rect.width, math.min(min.width,canvas.width), canvas.width,
          (v) => change(Rect.fromLTWH(rect.left,rect.top,v,rect.height))),
        dimension('高度', rect.height, math.min(min.height,canvas.height), canvas.height,
          (v) => change(Rect.fromLTWH(rect.left,rect.top,rect.width,v))),
      ],
    ]);
  }

  Widget _inspector(Size canvas, {bool wide = false}) {
    final e = draft.selected;
    return ListView(
      key: const ValueKey('player-inspector'),
      padding: const EdgeInsets.all(16),
      children: [
        _sectionCard(
          '组件',
          [
            Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in draft.value.elements)
              Tooltip(
                message:
                    '${_elementLabel(v)}${v.hidden ? ' · 隐藏' : ''}${v.locked ? ' · 锁定' : ''}',
                child: _pill(
                  key: ValueKey('component-${v.id}'),
                  label: Text(
                    '${_elementLabel(v)}${v.hidden ? ' · 隐藏' : ''}${v.locked ? ' · 锁定' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  selected: draft.selectedId == v.id,
                  onSelected: (_) => draft.select(v.id),
                ),
              ),
          ],
        ),
            if (e != null) ...[
              const SizedBox(height: 8),
              Row(
            children: [
              IconButton(
                tooltip: e.locked ? '解锁组件' : '锁定组件',
                onPressed: () => draft.update(e.copyWith(locked: !e.locked)),
                icon: SylphyIcon(e.locked ? Icons.lock : Icons.lock_open),
              ),
              IconButton(
                tooltip: e.hidden ? '显示组件' : '隐藏组件',
                onPressed: e.locked
                    ? null
                    : () => draft.update(e.copyWith(hidden: !e.hidden)),
                icon: SylphyIcon(e.hidden ? Icons.visibility_off : Icons.visibility),
              ),
              IconButton(
                tooltip: '删除组件',
                onPressed: e.locked ? null : draft.remove,
                icon: const SylphyIcon(Icons.delete_outline),
              ),
              const Spacer(),
            ],
          ),
            ],
          ],
          action: TextButton.icon(
            onPressed: _add,
            icon: const SylphyIcon(Icons.add),
            label: const Text('添加'),
          ),
        ),
        if (e != null)
          AbsorbPointer(
            absorbing: e.locked,
            child: Opacity(
              opacity: e.locked ? .4 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionCard('位置与尺寸', [_geometry(e, canvas)]),
                  _sectionCard('图层', [
                    Wrap(spacing: 8, children: [
                  TextButton.icon(onPressed: () => draft.moveLayer(-1), icon: const SylphyIcon(Icons.arrow_downward), label: const Text('下移')),
                  TextButton.icon(onPressed: () => draft.moveLayer(1), icon: const SylphyIcon(Icons.arrow_upward), label: const Text('上移')),
                  TextButton(onPressed: () => draft.update(PlayerElement.create(id:e.id,type:e.type,frame:e.frame,wideFrame:e.wideFrame,pluginId:e.pluginId,componentId:e.componentId).copyWith(hidden:e.hidden)), child: const Text('重置样式')),
                ]),
                  ]),
                  if (_visualTarget(e.type) case final target?)
                    if (e.visualStyle != null || widget.app.plugins.playerStyleChoices(target).isNotEmpty)
                      _sectionCard('插件样式', [
                        _visualChoices(target, e.visualStyle, (ref) => draft.update(
                          e.copyWith(visualStyle: ref, clearVisualStyle: ref == null,
                            visualValues: ref == e.visualStyle ? e.visualValues : const {}))),
                        ..._visualParameters(target,e.visualStyle,e.visualValues,
                          (values) => draft.update(e.copyWith(visualValues:values))),
                        if (e.visualStyle != null && (target == PlayerStyleTarget.cover || target == PlayerStyleTarget.decoration)) ...[
                          _slider('效果浓度', e.visualStrength, 0, 1, (v) => draft.update(e.copyWith(visualStrength: v))),
                          _slider('动画速度', e.visualSpeed, .25, 4, (v) => draft.update(e.copyWith(visualSpeed: v))),
                        ],
                      ]),
                  for (final group in PlayerPropertyGroup.values)
                    if (playerProperties(e.type).any(
                      (p) => p.group == group && p.visible(e),
                    ))
                      _sectionCard(group.label, [
                        for (final property in playerProperties(e.type).where(
                          (p) => p.group == group && p.visible(e),
                        ))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _property(e, property),
                          ),
                      ]),
                ],
              ),
            ),
          ),
        _sectionCard('页面背景', [
          _choices(
            const {
              PlayerBackground.album: '封面模糊',
              PlayerBackground.gradient: '主题渐变',
              PlayerBackground.solid: '纯色',
            },
            draft.value.background,
            (value) => draft.change(
              draft.value.copyWith(background: value as PlayerBackground),
            ),
          ),
          _visualChoices(PlayerStyleTarget.background, draft.value.backgroundVisualStyle, (ref) => draft.change(
            draft.value.copyWith(backgroundVisualStyle: ref, clearBackgroundVisualStyle: ref == null,
              backgroundVisualValues: ref == draft.value.backgroundVisualStyle ? draft.value.backgroundVisualValues : const {}))),
          ..._visualParameters(PlayerStyleTarget.background,draft.value.backgroundVisualStyle,draft.value.backgroundVisualValues,
            (values)=>draft.change(draft.value.copyWith(backgroundVisualValues:values))),
          if (draft.value.backgroundVisualStyle != null)
            _slider('动画速度', draft.value.backgroundVisualSpeed, .25, 4, (v) => draft.change(draft.value.copyWith(backgroundVisualSpeed: v))),
          if (draft.value.background != PlayerBackground.solid || draft.value.backgroundVisualStyle != null)
            _slider(
              '浓度',
              draft.value.backgroundOpacity,
              .1,
              1,
              (v) => draft.change(draft.value.copyWith(backgroundOpacity: v)),
            ),
        ]),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text('拖动移动，右下角缩放。', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Future<void> _rename() async {
    final input = TextEditingController(text: draft.value.name);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('模板名称'),
        content: TextField(controller: input, maxLength: 60, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              if (input.text.trim().isNotEmpty) {
                Navigator.pop(context, input.text.trim());
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (mounted && value != null) {
      draft.change(draft.value.copyWith(name: value));
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    input.dispose();
  }

  Widget _toolbar() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        SylphyPopupMenuButton<PlayerLayout>(
          tooltip: '选择布局模板',
          onSelected: (layout) {
            draft.change(layout);
            draft.select(null);
          },
          itemBuilder: (_) => [
            for (final l in [
              playerTemplate(),
              playerTemplate(lyrics: true),
              ...widget.app.playerLayouts.templates,
            ])
              PopupMenuItem(value: l, child: Text(l.name)),
          ],
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text('${draft.value.name} ▾'),
          ),
        ),
        IconButton(
          tooltip: '撤销',
          onPressed: draft.canUndo ? draft.undo : null,
          icon: const SylphyIcon(Icons.undo),
        ),
        IconButton(
          tooltip: '重做',
          onPressed: draft.canRedo ? draft.redo : null,
          icon: const SylphyIcon(Icons.redo),
        ),
        IconButton(
          tooltip: '吸附开关',
          isSelected: snapping,
          onPressed: () => setState(() => snapping = !snapping),
          icon: const SylphyIcon(Icons.grid_4x4),
        ),
        SylphyPopupMenuButton<_CanvasMode>(
          tooltip: '选择编辑画布',
          initialValue: canvasMode,
          onSelected: (value) => setState(() => canvasMode = value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: _CanvasMode.current, child: Text('当前窗口')),
            PopupMenuItem(value: _CanvasMode.portrait, child: Text('竖屏画布')),
            PopupMenuItem(value: _CanvasMode.wide, child: Text('宽屏画布')),
          ],
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(switch(canvasMode) {
              _CanvasMode.current => '当前窗口',
              _CanvasMode.portrait => '竖屏',
              _CanvasMode.wide => '宽屏',
            }),
          ),
        ),
        SylphyPopupMenuButton<int>(
          tooltip: '选择宫格',
          initialValue: divisions,
          onSelected: (value) => setState(() => divisions = value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 3, child: Text('九宫格 · 3×3')),
            PopupMenuItem(value: 4, child: Text('十六宫格 · 4×4')),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Text(divisions == 3 ? '9宫格' : '16宫格'),
          ),
        ),
        SylphyPopupMenuButton<String>(
          tooltip: '布局操作',
          onSelected: (action) {
            switch (action) {
              case 'add':
                _add();
              case 'rename':
                _rename();
              case 'saveAs':
                _save(asNew: true);
              case 'reset':
                draft.change(playerTemplate());
                draft.select(null);
              case 'default':
                _run(() async {
                  await widget.app.playerLayouts.select(null);
                  if (!mounted) return;
                  setState(() => allowPop = true);
                  Navigator.pop(context);
                });
              case 'export':
                _run(() => widget.app.playerLayouts.exportFile(draft.value));
              case 'import':
                _run(() async {
                  final layout = await widget.app.playerLayouts.importFile();
                  if (mounted && layout != null) {
                    draft.change(layout);
                    draft.select(null);
                  }
                });
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'add', child: Text('添加组件')),
            PopupMenuItem(value: 'rename', child: Text('重命名模板')),
            PopupMenuItem(value: 'saveAs', child: Text('另存为新模板并应用')),
            PopupMenuItem(value: 'reset', child: Text('恢复默认布局')),
            PopupMenuItem(value: 'default', child: Text('使用系统默认布局')),
            PopupMenuItem(value: 'import', child: Text('导入布局 JSON')),
            PopupMenuItem(value: 'export', child: Text('导出布局 JSON')),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([draft, widget.app.appearance, widget.app.plugins.playerComponentRevision, widget.app.plugins]),
    builder: (context, _) => Theme(
      data: widget.theme,
      child: Builder(
        builder: (context) => PopScope(
          canPop: allowPop || !draft.dirty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave();
          },
          child: AppSystemBars(
            child: Scaffold(
              appBar: sylphyGradientAppBar(
                leading: IconButton(
                  tooltip: '关闭编辑器',
                  onPressed: _leave,
                  icon: const SylphyIcon(Icons.close),
                ),
                title: const Text('播放页编辑器'),
                actions: [
                  IconButton(
                    tooltip: preview ? '继续编辑' : '预览布局',
                    onPressed: () => setState(() => preview = !preview),
                    icon: SylphyIcon(
                      preview ? Icons.edit_outlined : Icons.visibility_outlined,
                    ),
                  ),
                  IconButton(
                    tooltip: '保存并应用',
                    onPressed: saving ? null : _save,
                    icon: const SylphyIcon(Icons.check),
                  ),
                ],
              ),
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (widget.app.playerLayouts.loadFailed)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('原布局无法读取，暂用默认布局；原数据保留，保存后才替换。'),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                      child: SylphyAdaptiveCard(
                        materialFilled: true,
                        child: _toolbar(),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 850;
                          final canvasSize = _playerCanvas(context);
                          final canvas = LayoutBuilder(
                            builder: (context, box) {
                              final scale = math
                                  .min(
                                    (box.maxWidth - 24) / canvasSize.width,
                                    (box.maxHeight - 24) / canvasSize.height,
                                  )
                                  .clamp(.05, 2.0);
                              return Center(
                                child: SizedBox(
                                  width: canvasSize.width * scale,
                                  height: canvasSize.height * scale,
                                  child: FittedBox(
                                    child: SizedBox(
                                      width: canvasSize.width,
                                      height: canvasSize.height,
                                      child: _canvas(
                                        context,
                                        canvasSize,
                                        scale,
                                        widget.theme,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                          // Keep preview scaling and gesture coordinates in the
                          // original canvas LayoutBuilder; card only wraps it.
                          final previewCard = Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                            child: SylphyAdaptiveCard(
                              materialFilled: true,
                              child: canvas,
                            ),
                          );
                          if (wide) {
                            return Row(
                              children: [
                                Expanded(child: previewCard),
                                SizedBox(
                                  width: 360,
                                  child: _inspector(canvasSize, wide: true),
                                ),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Expanded(child: previewCard),
                              SizedBox(
                                height: math.min(
                                  360,
                                  constraints.maxHeight * .48,
                                ),
                                child: _inspector(canvasSize),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GuidePainter extends CustomPainter {
  const _GuidePainter(
    this.vertical,
    this.horizontal, {
    required this.scale,
    required this.color,
  });
  final List<double> vertical, horizontal;
  final double scale;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1 / scale;
    for (final x in vertical) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (final y in horizontal) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) => true;
}

class _GridPainter extends CustomPainter {
  const _GridPainter({
    required this.divisions,
    required this.enabled,
    required this.scale,
  });
  final int divisions;
  final bool enabled;
  final double scale;
  @override
  void paint(Canvas canvas, Size size) {
    final cell = Paint()
      ..color = enabled ? Colors.white12 : Colors.white10
      ..strokeWidth = 1 / scale;
    final strong = Paint()
      ..color = enabled ? Colors.white24 : Colors.white12
      ..strokeWidth = 1.25 / scale;
    for (var i = 1; i < divisions; i++) {
      final x = size.width * i / divisions;
      final y = size.height * i / divisions;
      final paint = i * 2 == divisions ? strong : cell;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.divisions != divisions ||
      old.enabled != enabled ||
      old.scale != scale;
}
).hasMatch(text)) return;
            Navigator.pop(ctx,int.parse(text,radix:16));
          },child:const Text('确定')),
        ],
      ));
    } finally { controller.dispose(); }
  }

  Widget _visualChoices(PlayerStyleTarget target, String? selected, ValueChanged<String?> update) {
    final choices = widget.app.plugins.playerStyleChoices(target);
    if (choices.isEmpty && selected == null) return const SizedBox.shrink();
    return _choices({
      '': '原生样式',
      ...choices,
      if (selected != null && !choices.containsKey(selected)) selected: '插件样式不可用',
    }, selected ?? '', (value) => update(value == '' ? null : value as String));
  }

  PlayerStyleTarget? _visualTarget(PlayerPart type) => switch (type) {
    PlayerPart.cover => PlayerStyleTarget.cover,
    PlayerPart.progress => PlayerStyleTarget.progress,
    PlayerPart.controls => PlayerStyleTarget.controls,
    PlayerPart.decoration => PlayerStyleTarget.decoration,
    _ => null,
  };

  Widget _choices(Map<Object, String> choices, Object? current, ValueChanged<Object> update) =>
      Wrap(
        spacing: 8, runSpacing: 8,
        children: [
          for (final option in choices.entries)
            _pill(label: Text(option.value), selected: current == option.key,
                onSelected: (_) => update(option.key)),
        ],
      );

  Future<void> _customColor(PlayerElement e, PlayerProperty property) async {
    final current = property.read(e);
    final controller = TextEditingController(
      text: current is int ? current.toRadixString(16).padLeft(8, '0') : 'ffffffff',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        String? error;
        return StatefulBuilder(builder: (context, setState) => AlertDialog(
          title: Text(property.label),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: 'ARGB 十六进制（8 位）', errorText: error),
            maxLength: 8,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
            FilledButton(onPressed: () {
              final text = controller.text.trim();
              final color = int.tryParse(text, radix: 16);
              if (text.length != 8 || color == null || color < 0 || color > 0xffffffff) {
                setState(() => error = '请输入 8 位十六进制颜色');
                return;
              }
              Navigator.pop(context, color);
            }, child: const Text('应用')),
          ],
        ));
      },
    );
    controller.dispose();
    if (mounted && result != null) _updateProperty(e, property, result);
  }

  Widget _property(PlayerElement e, PlayerProperty property) {
    final value = property.read(e);
    void update(Object? next) => _updateProperty(e, property, next);
    switch (property.kind) {
      case PlayerPropertyKind.number:
        return _slider(property.label, (value as num).toDouble(), property.min, property.max,
          update, steps: property.steps,
          valueLabel: property.format((value as num).toDouble()));
      case PlayerPropertyKind.spacing:
        return Column(children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('自动均分'),
            value: value == null,
            onChanged: (automatic) => update(automatic ? null : 12.0),
          ),
          if (value != null)
            _slider(property.label, (value as num).toDouble(), property.min, property.max,
              update, steps: property.steps, valueLabel: property.format((value as num).toDouble())),
        ]);
      case PlayerPropertyKind.flag:
        return SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(property.label),
          value: value as bool, onChanged: update);
      case PlayerPropertyKind.choice:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(property.label), const SizedBox(height: 6),
          _choices(property.choices, value, update),
        ]);
      case PlayerPropertyKind.color:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(property.label), const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final option in property.choices.entries)
              _pill(label: Text(option.value), selected: option.key == value,
                onSelected: (_) => update(option.key)),
            for (final color in const [0xffffffff, 0xff000000, 0xff82c7e4, 0xffe8bca3, 0xffb3d6a6])
              _pill(width: 48, label: SylphyIcon(Icons.circle, color: Color(color)),
                selected: color == value, onSelected: (_) => update(color)),
            _pill(label: const Text('自定义'), selected: value is int &&
                !property.choices.containsKey(value) &&
                !(const [0xffffffff, 0xff000000, 0xff82c7e4, 0xffe8bca3, 0xffb3d6a6]).contains(value),
                onSelected: (_) => _customColor(e, property)),
          ]),
        ]);
    }
  }

  Widget _geometry(PlayerElement e, Size canvas) {
    final rect = draft.value.bounds(e, canvas);
    void change(Rect proposed) {
      final current = draft.selected;
      if (current == null || current.id != e.id || current.locked) return;
      final adjusted = constrainPlayerBounds(current, proposed, canvas);
      draft.update(_withFrame(current, _normalised(adjusted, canvas), canvas));
    }
    Widget dimension(String label, double value, double min, double max, ValueChanged<double> update) {
      if (max <= min) return ListTile(title: Text(label), trailing: Text('${value.round()} dp'));
      return _slider(label, value, min, max, update, valueLabel: '${value.round()} dp');
    }
    final min = e.minimumSize;
    return Column(children: [
      dimension('X', rect.left, 0, canvas.width - rect.width, (v) => change(rect.shift(Offset(v-rect.left, 0)))),
      dimension('Y', rect.top, 0, canvas.height - rect.height, (v) => change(rect.shift(Offset(0, v-rect.top)))),
      if (e.square)
        dimension('尺寸', rect.width, math.min(min.width, math.min(canvas.width,canvas.height)),
          math.min(canvas.width,canvas.height), (v) => change(Rect.fromCenter(center: rect.center,width:v,height:v)))
      else ...[
        dimension('宽度', rect.width, math.min(min.width,canvas.width), canvas.width,
          (v) => change(Rect.fromLTWH(rect.left,rect.top,v,rect.height))),
        dimension('高度', rect.height, math.min(min.height,canvas.height), canvas.height,
          (v) => change(Rect.fromLTWH(rect.left,rect.top,rect.width,v))),
      ],
    ]);
  }

  Widget _inspector(Size canvas, {bool wide = false}) {
    final e = draft.selected;
    return ListView(
      key: const ValueKey('player-inspector'),
      padding: const EdgeInsets.all(16),
      children: [
        _sectionCard(
          '组件',
          [
            Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in draft.value.elements)
              Tooltip(
                message:
                    '${_elementLabel(v)}${v.hidden ? ' · 隐藏' : ''}${v.locked ? ' · 锁定' : ''}',
                child: _pill(
                  key: ValueKey('component-${v.id}'),
                  label: Text(
                    '${_elementLabel(v)}${v.hidden ? ' · 隐藏' : ''}${v.locked ? ' · 锁定' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  selected: draft.selectedId == v.id,
                  onSelected: (_) => draft.select(v.id),
                ),
              ),
          ],
        ),
            if (e != null) ...[
              const SizedBox(height: 8),
              Row(
            children: [
              IconButton(
                tooltip: e.locked ? '解锁组件' : '锁定组件',
                onPressed: () => draft.update(e.copyWith(locked: !e.locked)),
                icon: SylphyIcon(e.locked ? Icons.lock : Icons.lock_open),
              ),
              IconButton(
                tooltip: e.hidden ? '显示组件' : '隐藏组件',
                onPressed: e.locked
                    ? null
                    : () => draft.update(e.copyWith(hidden: !e.hidden)),
                icon: SylphyIcon(e.hidden ? Icons.visibility_off : Icons.visibility),
              ),
              IconButton(
                tooltip: '删除组件',
                onPressed: e.locked ? null : draft.remove,
                icon: const SylphyIcon(Icons.delete_outline),
              ),
              const Spacer(),
            ],
          ),
            ],
          ],
          action: TextButton.icon(
            onPressed: _add,
            icon: const SylphyIcon(Icons.add),
            label: const Text('添加'),
          ),
        ),
        if (e != null)
          AbsorbPointer(
            absorbing: e.locked,
            child: Opacity(
              opacity: e.locked ? .4 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionCard('位置与尺寸', [_geometry(e, canvas)]),
                  _sectionCard('图层', [
                    Wrap(spacing: 8, children: [
                  TextButton.icon(onPressed: () => draft.moveLayer(-1), icon: const SylphyIcon(Icons.arrow_downward), label: const Text('下移')),
                  TextButton.icon(onPressed: () => draft.moveLayer(1), icon: const SylphyIcon(Icons.arrow_upward), label: const Text('上移')),
                  TextButton(onPressed: () => draft.update(PlayerElement.create(id:e.id,type:e.type,frame:e.frame,wideFrame:e.wideFrame,pluginId:e.pluginId,componentId:e.componentId).copyWith(hidden:e.hidden)), child: const Text('重置样式')),
                ]),
                  ]),
                  if (_visualTarget(e.type) case final target?)
                    if (e.visualStyle != null || widget.app.plugins.playerStyleChoices(target).isNotEmpty)
                      _sectionCard('插件样式', [
                        _visualChoices(target, e.visualStyle, (ref) => draft.update(
                          e.copyWith(visualStyle: ref, clearVisualStyle: ref == null))),
                        if (e.visualStyle != null && (target == PlayerStyleTarget.cover || target == PlayerStyleTarget.decoration)) ...[
                          _slider('效果浓度', e.visualStrength, 0, 1, (v) => draft.update(e.copyWith(visualStrength: v))),
                          _slider('动画速度', e.visualSpeed, .25, 4, (v) => draft.update(e.copyWith(visualSpeed: v))),
                        ],
                      ]),
                  for (final group in PlayerPropertyGroup.values)
                    if (playerProperties(e.type).any(
                      (p) => p.group == group && p.visible(e),
                    ))
                      _sectionCard(group.label, [
                        for (final property in playerProperties(e.type).where(
                          (p) => p.group == group && p.visible(e),
                        ))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _property(e, property),
                          ),
                      ]),
                ],
              ),
            ),
          ),
        _sectionCard('页面背景', [
          _choices(
            const {
              PlayerBackground.album: '封面模糊',
              PlayerBackground.gradient: '主题渐变',
              PlayerBackground.solid: '纯色',
            },
            draft.value.background,
            (value) => draft.change(
              draft.value.copyWith(background: value as PlayerBackground),
            ),
          ),
          _visualChoices(PlayerStyleTarget.background, draft.value.backgroundVisualStyle, (ref) => draft.change(
            draft.value.copyWith(backgroundVisualStyle: ref, clearBackgroundVisualStyle: ref == null))),
          if (draft.value.backgroundVisualStyle != null)
            _slider('动画速度', draft.value.backgroundVisualSpeed, .25, 4, (v) => draft.change(draft.value.copyWith(backgroundVisualSpeed: v))),
          if (draft.value.background != PlayerBackground.solid || draft.value.backgroundVisualStyle != null)
            _slider(
              '浓度',
              draft.value.backgroundOpacity,
              .1,
              1,
              (v) => draft.change(draft.value.copyWith(backgroundOpacity: v)),
            ),
        ]),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text('拖动移动，右下角缩放。', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }

  Future<void> _rename() async {
    final input = TextEditingController(text: draft.value.name);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('模板名称'),
        content: TextField(controller: input, maxLength: 60, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              if (input.text.trim().isNotEmpty) {
                Navigator.pop(context, input.text.trim());
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (mounted && value != null) {
      draft.change(draft.value.copyWith(name: value));
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    input.dispose();
  }

  Widget _toolbar() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        SylphyPopupMenuButton<PlayerLayout>(
          tooltip: '选择布局模板',
          onSelected: (layout) {
            draft.change(layout);
            draft.select(null);
          },
          itemBuilder: (_) => [
            for (final l in [
              playerTemplate(),
              playerTemplate(lyrics: true),
              ...widget.app.playerLayouts.templates,
            ])
              PopupMenuItem(value: l, child: Text(l.name)),
          ],
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text('${draft.value.name} ▾'),
          ),
        ),
        IconButton(
          tooltip: '撤销',
          onPressed: draft.canUndo ? draft.undo : null,
          icon: const SylphyIcon(Icons.undo),
        ),
        IconButton(
          tooltip: '重做',
          onPressed: draft.canRedo ? draft.redo : null,
          icon: const SylphyIcon(Icons.redo),
        ),
        IconButton(
          tooltip: '吸附开关',
          isSelected: snapping,
          onPressed: () => setState(() => snapping = !snapping),
          icon: const SylphyIcon(Icons.grid_4x4),
        ),
        SylphyPopupMenuButton<_CanvasMode>(
          tooltip: '选择编辑画布',
          initialValue: canvasMode,
          onSelected: (value) => setState(() => canvasMode = value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: _CanvasMode.current, child: Text('当前窗口')),
            PopupMenuItem(value: _CanvasMode.portrait, child: Text('竖屏画布')),
            PopupMenuItem(value: _CanvasMode.wide, child: Text('宽屏画布')),
          ],
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(switch(canvasMode) {
              _CanvasMode.current => '当前窗口',
              _CanvasMode.portrait => '竖屏',
              _CanvasMode.wide => '宽屏',
            }),
          ),
        ),
        SylphyPopupMenuButton<int>(
          tooltip: '选择宫格',
          initialValue: divisions,
          onSelected: (value) => setState(() => divisions = value),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 3, child: Text('九宫格 · 3×3')),
            PopupMenuItem(value: 4, child: Text('十六宫格 · 4×4')),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Text(divisions == 3 ? '9宫格' : '16宫格'),
          ),
        ),
        SylphyPopupMenuButton<String>(
          tooltip: '布局操作',
          onSelected: (action) {
            switch (action) {
              case 'add':
                _add();
              case 'rename':
                _rename();
              case 'saveAs':
                _save(asNew: true);
              case 'reset':
                draft.change(playerTemplate());
                draft.select(null);
              case 'default':
                _run(() async {
                  await widget.app.playerLayouts.select(null);
                  if (!mounted) return;
                  setState(() => allowPop = true);
                  Navigator.pop(context);
                });
              case 'export':
                _run(() => widget.app.playerLayouts.exportFile(draft.value));
              case 'import':
                _run(() async {
                  final layout = await widget.app.playerLayouts.importFile();
                  if (mounted && layout != null) {
                    draft.change(layout);
                    draft.select(null);
                  }
                });
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'add', child: Text('添加组件')),
            PopupMenuItem(value: 'rename', child: Text('重命名模板')),
            PopupMenuItem(value: 'saveAs', child: Text('另存为新模板并应用')),
            PopupMenuItem(value: 'reset', child: Text('恢复默认布局')),
            PopupMenuItem(value: 'default', child: Text('使用系统默认布局')),
            PopupMenuItem(value: 'import', child: Text('导入布局 JSON')),
            PopupMenuItem(value: 'export', child: Text('导出布局 JSON')),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([draft, widget.app.appearance, widget.app.plugins.playerComponentRevision, widget.app.plugins]),
    builder: (context, _) => Theme(
      data: widget.theme,
      child: Builder(
        builder: (context) => PopScope(
          canPop: allowPop || !draft.dirty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave();
          },
          child: AppSystemBars(
            child: Scaffold(
              appBar: sylphyGradientAppBar(
                leading: IconButton(
                  tooltip: '关闭编辑器',
                  onPressed: _leave,
                  icon: const SylphyIcon(Icons.close),
                ),
                title: const Text('播放页编辑器'),
                actions: [
                  IconButton(
                    tooltip: preview ? '继续编辑' : '预览布局',
                    onPressed: () => setState(() => preview = !preview),
                    icon: SylphyIcon(
                      preview ? Icons.edit_outlined : Icons.visibility_outlined,
                    ),
                  ),
                  IconButton(
                    tooltip: '保存并应用',
                    onPressed: saving ? null : _save,
                    icon: const SylphyIcon(Icons.check),
                  ),
                ],
              ),
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (widget.app.playerLayouts.loadFailed)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('原布局无法读取，暂用默认布局；原数据保留，保存后才替换。'),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                      child: SylphyAdaptiveCard(
                        materialFilled: true,
                        child: _toolbar(),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 850;
                          final canvasSize = _playerCanvas(context);
                          final canvas = LayoutBuilder(
                            builder: (context, box) {
                              final scale = math
                                  .min(
                                    (box.maxWidth - 24) / canvasSize.width,
                                    (box.maxHeight - 24) / canvasSize.height,
                                  )
                                  .clamp(.05, 2.0);
                              return Center(
                                child: SizedBox(
                                  width: canvasSize.width * scale,
                                  height: canvasSize.height * scale,
                                  child: FittedBox(
                                    child: SizedBox(
                                      width: canvasSize.width,
                                      height: canvasSize.height,
                                      child: _canvas(
                                        context,
                                        canvasSize,
                                        scale,
                                        widget.theme,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                          // Keep preview scaling and gesture coordinates in the
                          // original canvas LayoutBuilder; card only wraps it.
                          final previewCard = Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                            child: SylphyAdaptiveCard(
                              materialFilled: true,
                              child: canvas,
                            ),
                          );
                          if (wide) {
                            return Row(
                              children: [
                                Expanded(child: previewCard),
                                SizedBox(
                                  width: 360,
                                  child: _inspector(canvasSize, wide: true),
                                ),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Expanded(child: previewCard),
                              SizedBox(
                                height: math.min(
                                  360,
                                  constraints.maxHeight * .48,
                                ),
                                child: _inspector(canvasSize),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GuidePainter extends CustomPainter {
  const _GuidePainter(
    this.vertical,
    this.horizontal, {
    required this.scale,
    required this.color,
  });
  final List<double> vertical, horizontal;
  final double scale;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1 / scale;
    for (final x in vertical) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (final y in horizontal) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) => true;
}

class _GridPainter extends CustomPainter {
  const _GridPainter({
    required this.divisions,
    required this.enabled,
    required this.scale,
  });
  final int divisions;
  final bool enabled;
  final double scale;
  @override
  void paint(Canvas canvas, Size size) {
    final cell = Paint()
      ..color = enabled ? Colors.white12 : Colors.white10
      ..strokeWidth = 1 / scale;
    final strong = Paint()
      ..color = enabled ? Colors.white24 : Colors.white12
      ..strokeWidth = 1.25 / scale;
    for (var i = 1; i < divisions; i++) {
      final x = size.width * i / divisions;
      final y = size.height * i / divisions;
      final paint = i * 2 == divisions ? strong : cell;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.divisions != divisions ||
      old.enabled != enabled ||
      old.scale != scale;
}
