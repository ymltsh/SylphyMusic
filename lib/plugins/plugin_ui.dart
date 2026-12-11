import 'plugin_configuration.dart';

String _name(Object? value) {
  if (value is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,96}$').hasMatch(value)) {
    throw const FormatException('插件界面标识无效');
  }
  return value;
}

Map<String, String> _labels(Object? raw, int limit) {
  if (raw == null) return const {};
  if (raw is! Map || raw.length > limit) {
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

/// Static menu declarations. Only visible in explicitly plugin-owned surfaces.
class PluginUiContributions {
  const PluginUiContributions._(this.pages, this.shortcuts);
  final Map<String, String> pages;
  final List<String> shortcuts;
  bool get isEmpty => pages.isEmpty && shortcuts.isEmpty;

  factory PluginUiContributions.parse(Object? raw, Map<String, String> commands) {
    if (raw == null) return const PluginUiContributions._({}, []);
    if (raw is! Map) throw const FormatException('插件界面清单无效');
    final pages = _labels(raw['pages'], 8);
    final items = raw['shortcuts'] ?? const [];
    if (items is! List || items.length > 16) {
      throw const FormatException('插件快捷操作无效');
    }
    final shortcuts = <String>{};
    for (final item in items) {
      final id = _name(item);
      if (!commands.containsKey(id) || !shortcuts.add(id)) {
        throw const FormatException('插件快捷操作未声明或重复');
      }
    }
    return PluginUiContributions._(pages, List.unmodifiable(shortcuts));
  }

  Map<String, Object?> toJson() => {'pages': pages, 'shortcuts': shortcuts};
}

/// Bounded dynamic page model returned by a provider. No executable widgets,
/// native objects or implicit actions. The host owns all rendering.
class PluginPageModel {
  const PluginPageModel._(this.text, this.fields, this.actions);
  final List<String> text;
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
    return PluginPageModel._(
      List.unmodifiable(text),
      PluginConfigField.parseList(raw['fields']),
      _labels(raw['actions'], 12),
    );
  }
}
