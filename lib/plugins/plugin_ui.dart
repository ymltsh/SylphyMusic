import 'plugin_configuration.dart';
import 'plugin_ui_tree.dart';

String _name(Object? value) {
  if (value is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,96}$').hasMatch(value)) {
    throw const FormatException('插件界面标识无效');
  }
  return value;
}

Map<String, String> _labels(Object? raw) {
  if (raw == null) return const {};
  if (raw is! Map) {
    throw const FormatException('插件界面清单无效');
  }
  final result = <String, String>{};
  for (final entry in raw.entries) {
    final key = _name(entry.key);
    final label = entry.value;
    if (label is! String || label.trim().isEmpty || label.length > 100) {
      throw const FormatException('插件界面标题无效');
    }
    result[key] = label;
  }
  return Map.unmodifiable(result);
}

/// Static menu declarations. Host-owned surfaces require explicit permission.
class PluginUiContributions {
  const PluginUiContributions._(this.pages, this.shortcuts, this.playerActions, this.trackActions, this.homeActions, this.playlistActions,this.homePages,this.navigationPages);
  final Map<String, String> pages;
  final List<String> shortcuts, playerActions, trackActions, homeActions, playlistActions;
  final List<String> homePages,navigationPages;
  bool get hasNativeActions => playerActions.isNotEmpty || trackActions.isNotEmpty || homeActions.isNotEmpty || playlistActions.isNotEmpty || homePages.isNotEmpty || navigationPages.isNotEmpty;
  List<String> actionsAt(String location) => switch(location) {
    'player.actions' => playerActions,
    'track.context' => trackActions,
    'home.actions' => homeActions,
    'playlist.context' => playlistActions,
    _ => const [],
  };
  static const locations = {'player.actions','track.context','home.actions','playlist.context'};
  static String? contextPermission(String location) => switch(location) {
    'track.context' => 'library.read',
    'playlist.context' => 'playlists.read',
    _ => null,
  };
  bool get isEmpty => pages.isEmpty && shortcuts.isEmpty && !hasNativeActions;

  factory PluginUiContributions.parse(Object? raw, Map<String, String> commands) {
    if (raw == null) return const PluginUiContributions._({}, [], [], [], [], [], [], []);
    if (raw is! Map) throw const FormatException('插件界面清单无效');
    final pages = _labels(raw['pages']);
    List<String> actions(String key,{Map<String,String>? declared}) {
      final items = raw[key] ?? const [];
      if (items is! List) {
        throw const FormatException('插件快捷操作无效');
      }
      final result = <String>{};
      for (final item in items) {
        final id = _name(item);
        if (!(declared??commands).containsKey(id) || !result.add(id)) {
          throw const FormatException('插件快捷操作未声明或重复');
        }
      }
      return List.unmodifiable(result);
    }
    return PluginUiContributions._(pages, actions('shortcuts'),
        actions('playerActions'), actions('trackActions'),
        actions('homeActions'),actions('playlistActions'),
        actions('homePages',declared:pages),actions('navigationPages',declared:pages));
  }

  Map<String, Object?> toJson() => {
    'pages': pages, 'shortcuts': shortcuts,
    if (playerActions.isNotEmpty) 'playerActions': playerActions,
    if (trackActions.isNotEmpty) 'trackActions': trackActions,
    if (homeActions.isNotEmpty) 'homeActions': homeActions,
    if (playlistActions.isNotEmpty) 'playlistActions': playlistActions,
    if(homePages.isNotEmpty)'homePages':homePages,
    if(navigationPages.isNotEmpty)'navigationPages':navigationPages,
  };
}

/// Read-only, bounded presentation primitives. No callbacks, URLs, or code.
class PluginUiBlock {
  const PluginUiBlock._(this.type, this.label, this.value, this.tone, this.progress);
  final String type, label, value, tone;
  final double? progress;

  static List<PluginUiBlock> parseList(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List || raw.length > 24) {
      throw const FormatException('插件页面组件无效');
    }
    var size = 0;
    final result = <PluginUiBlock>[];
    String read(Object? value, int max, {bool required = false}) {
      if (value == null && !required) return '';
      if (value is! String || value.length > max ||
          (required && value.trim().isEmpty)) {
        throw const FormatException('插件页面组件文本无效');
      }
      size += value.length;
      if (size > 8192) throw const FormatException('插件页面组件文本过长');
      return value;
    }
    for (final item in raw) {
      if (item is! Map) throw const FormatException('插件页面组件无效');
      final type = item['type'];
      if (type is! String || !const {
        'section', 'status', 'notice', 'keyValue', 'progress', 'divider',
      }.contains(type)) {
        throw const FormatException('未知插件页面组件');
      }
      final allowed = switch (type) {
        'section' => {'type', 'label'},
        'status' => {'type', 'label', 'value', 'tone'},
        'notice' => {'type', 'value', 'tone'},
        'keyValue' => {'type', 'label', 'value'},
        'progress' => {'type', 'label', 'progress'},
        _ => {'type'},
      };
      if (item.keys.any((key) => !allowed.contains(key))) {
        throw const FormatException('插件页面组件字段无效');
      }
      final label = read(item['label'], 100,
          required: const {'section', 'status', 'keyValue', 'progress'}.contains(type));
      final value = read(item['value'], 1024,
          required: const {'status', 'notice', 'keyValue'}.contains(type));
      final tone = item['tone'] ?? 'neutral';
      if (tone is! String ||
          !const {'neutral', 'success', 'warning', 'error'}.contains(tone)) {
        throw const FormatException('插件页面组件状态无效');
      }
      final rawProgress = item['progress'];
      if (type == 'progress' && (rawProgress is! num || !rawProgress.isFinite ||
          rawProgress < 0 || rawProgress > 1)) {
        throw const FormatException('插件页面进度无效');
      }
      result.add(PluginUiBlock._(type, label, value, tone,
          rawProgress is num ? rawProgress.toDouble() : null));
    }
    return List.unmodifiable(result);
  }
}

/// Bounded dynamic page model returned by a provider. No executable widgets,
/// native objects or implicit actions. The host owns all rendering.
class PluginPageModel {
  const PluginPageModel._(this.text, this.fields, this.actions, this.blocks, this.tree);
  final PluginUiNode? tree;

  bool acceptsAction(String id,Object? value) {
    if(!actions.containsKey(id))return false;
    if(tree==null)return value==null;
    final node=tree!.descendants.where((n)=>n.action==id).firstOrNull;
    return node!=null && node.props['enabled']!=false && node.acceptsValue(value);
  }
  final List<String> text;
  final List<PluginUiBlock> blocks;
  final List<PluginConfigField> fields;
  final Map<String, String> actions;

  factory PluginPageModel.parse(Object? raw) {
    if (raw is! Map) throw const FormatException('插件页面无效');
    final lines = raw['text'] ?? const [];
    if (lines is! List || lines.length > 32) {
      throw const FormatException('插件页面文本无效');
    }
    final text = <String>[];
    var size = 0;
    for (final line in lines) {
      if (line is! String || line.length > 4096) {
        throw const FormatException('插件页面文本无效');
      }
      size += line.length;
      if (size > 16384) throw const FormatException('插件页面文本过长');
      text.add(line);
    }
    final fields=PluginConfigField.parseList(raw['fields']);
    final actions=_labels(raw['actions']);
    final blocks=PluginUiBlock.parseList(raw['blocks']);
    final tree=raw['tree']==null?null:PluginUiNode.parse(raw['tree']);
    if(tree!=null){
      if(text.isNotEmpty || blocks.isNotEmpty)throw const FormatException('Layout and legacy blocks cannot be mixed');
      final usedFields=<String>{},usedActions=<String>{};
      for(final node in tree.descendants){
        final field=node.field,action=node.action;
        if(field!=null && (!fields.any((f)=>f.key==field)||!usedFields.add(field)))throw const FormatException('Invalid layout field');
        if(action!=null && (!actions.containsKey(action)||!usedActions.add(action)))throw const FormatException('Invalid layout action');
      }
      if(usedFields.length!=fields.length || usedActions.length!=actions.length)throw const FormatException('Unused layout declaration');
    }
    return PluginPageModel._(List.unmodifiable(text),fields,actions,blocks,tree);
  }
}
