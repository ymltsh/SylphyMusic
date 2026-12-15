import 'plugin_player_styles.dart';
import 'plugin_failures.dart';
import 'plugin_ui.dart';
import 'plugin_ui_tree.dart';

/// Static component declaration. The layout stores only stable IDs, not code,
/// guest results or manifest-owned styles.
class PluginPlayerComponent {
  const PluginPlayerComponent(this.id, this.label, this.refreshOnTrackChange,{this.quickIcon, this.canvas = true, this.visual, this.aspectRatio});
  /// The same provider can be placed on either or both surfaces.
  final String? quickIcon;
  final bool canvas;
  final PluginPlayerStyle? visual;
  /// Optional preferred width / height in physical layout coordinates.
  final double? aspectRatio;
  final String id, label;
  final bool refreshOnTrackChange;
  String get handler => 'player.component.' + id;
  bool get requiresProvider=>visual==null || !visual!.data.isEmpty;
  Map<String, Object?> toJson() => {
    'label': label, 'refreshOnTrackChange': refreshOnTrackChange,
    if(quickIcon!=null)'quickIcon':quickIcon,
    if(!canvas)'canvas':false,
    if(aspectRatio!=null)'aspectRatio':aspectRatio,
    if (visual != null) 'visual': {
      'layers': visual!.layers.map((layer) => layer.toJson()).toList(),
      if (visual!.editable.isNotEmpty) 'editable': visual!.editable,
      if (visual!.state.isNotEmpty) 'state': visual!.state,
      if(!visual!.data.isEmpty)'data':visual!.data.toJson(),
      if(visual!.parameterFields.isNotEmpty)'parameters':visual!.parameterFields.map((field)=>field.toJson()).toList(),
    },
  };
}

Map<String, PluginPlayerComponent> parsePlayerComponents(
  Object? raw, Set<String> permissions,
) {
  if (raw == null) return const {};
  if (raw is! Map ||
      (raw.isNotEmpty && !permissions.contains('player.components'))) {
    throw const FormatException('插件播放页组件声明或权限无效');
  }
  final result = <String, PluginPlayerComponent>{};
  for (final entry in raw.entries) {
    final id = entry.key, value = entry.value;
    if (id is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,64}$').hasMatch(id) ||
        value is! Map) throw const FormatException('插件组件标识无效');
    final label = value['label'];
    final refresh = value['refreshOnTrackChange'] ?? false;
    final quickIcon=value['quickIcon'];
    final canvas = value['canvas'] ?? true;
    final ratio=value['aspectRatio'];
    if(ratio!=null && (ratio is! num || !ratio.isFinite || ratio<=0 || ! (1/ratio).isFinite || canvas!=true)) {
      throw const FormatException('插件组件宽高比无效');
    }
    if (label is! String || label.trim().isEmpty || label.length > 80 ||
        label.contains(RegExp(r'[\x00-\x1f\x7f]')) ||
        refresh is! bool || (refresh && !permissions.contains('player.read')) ||
        canvas is! bool || (!canvas && quickIcon == null) ||
        (quickIcon!=null && (quickIcon is! String || !pluginUiIcons.contains(quickIcon) ||
          !permissions.contains('ui.contribute')))) {
      throw const FormatException('插件组件属性或权限无效');
    }
    PluginPlayerStyle? visual;
    final rawVisual = value['visual'];
    if (rawVisual != null) {
      if (rawVisual is! Map || rawVisual.keys.any((key) =>
          key != 'layers' && key != 'editable' && key != 'state' && key != 'data' && key != 'parameters') ||
          !canvas || quickIcon != null) {
        throw const FormatException('静态视觉组件声明无效');
      }
      final parsedVisual = pluginFormatAt<PluginPlayerStyle>(
        '$id.visual',
        () => PluginPlayerStyle.parse(id, {
          ...rawVisual, 'label': label, 'target': 'component',
        }),
      );
      visual = parsedVisual;
      if (refresh && parsedVisual.data.isEmpty) {
        throw const FormatException('静态组件不刷新 Provider');
      }
      for (final node in parsedVisual.layers.expand((l) => l.descendants)) {
        if(node.usesQueue && !permissions.contains('player.read')) {
          throw const FormatException('队列媒体绑定需要 player.read 权限');
        }
        for(final gesture in node.gestures.expand((g)=>g.leaves)){
          final action=gesture.nativeAction??gesture.deferred?.action;
          if(action!=null && !permissions.contains(action.kind.permission)){
            throw const FormatException('视觉手势缺少相应权限');
          }
        }
      }
    }
    result[id] = PluginPlayerComponent(id, label, refresh,
        quickIcon: quickIcon as String?, canvas: canvas, visual: visual,
        aspectRatio:(ratio as num?)?.toDouble());
  }
  return Map.unmodifiable(result);
}

/// Old providers return plain text. New providers can return a bounded tree
/// with named actions; form fields are reserved for pages/panels.
class PluginComponentModel {
  const PluginComponentModel._(this.text,this.layout);
  final String? text;
  final PluginPageModel? layout;
  factory PluginComponentModel.parse(Object? raw,{bool shortcut=false}){
    if(raw is String && raw.trim().isNotEmpty && raw.length<=4096 && !shortcut){
      return PluginComponentModel._(raw,null);
    }
    final model=PluginPageModel.parse(raw);
    if(model.tree==null || model.fields.isNotEmpty ||
       (shortcut && model.tree!.type!='iconButton')){
      throw const FormatException('Invalid component model');
    }
    return PluginComponentModel._(null,model);
  }
  bool acceptsAction(String action,Object? value)=>layout?.acceptsAction(action,value)??false;
}
