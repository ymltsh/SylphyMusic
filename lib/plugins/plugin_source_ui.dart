import 'plugin_configuration.dart';

/// Static, source-scoped UI declaration. No original login credentials are
/// exposed to guests. The initial contract stores non-secret fields only.
class PluginSourceEditor {
  const PluginSourceEditor(this.kinds,this.fields,this.actions);
  final Set<String> kinds;
  final List<PluginConfigField> fields;
  final Map<String,String> actions;

  static PluginSourceEditor? parse(Object? raw, Set<String> permissions) {
    if (raw == null) return null;
    if (raw is! Map || !permissions.contains('sources.configure')) {
      throw const FormatException('音源编辑扩展缺少权限');
    }
    final kinds = raw['kinds'];
    const allowed = {'emby','jellyfin','plex','subsonic','webdav','fnMusic'};
    if (kinds is! List || kinds.isEmpty || kinds.length > allowed.length ||
        kinds.any((item) => item is! String || !allowed.contains(item))) {
      throw const FormatException('音源编辑扩展类型无效');
    }
    final fields = PluginConfigField.parseList(raw['fields']);
    final actions = <String,String>{};
    final entries = raw['actions'] ?? const {};
    if (entries is! Map || entries.length > 8) throw const FormatException('音源操作无效');
    for (final entry in entries.entries) {
      final id = entry.key, label = entry.value;
      if (id is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,64}$').hasMatch(id) ||
          label is! String || label.trim().isEmpty || label.length > 80) {
        throw const FormatException('音源操作无效');
      }
      actions[id] = label;
    }
    return PluginSourceEditor(Set.unmodifiable(kinds.cast<String>()),fields,Map.unmodifiable(actions));
  }

  Map<String,Object?> toJson() => {
    'kinds':kinds.toList(),'fields':fields.map((f)=>f.toJson()).toList(),'actions':actions,
  };
}

Map<String,List<PluginConfigField>> parseSourceConfiguration(Object? raw, Map<String,String> providers) {
  if (raw == null) return const {};
  if (raw is! Map || raw.length > providers.length) throw const FormatException('音源配置无效');
  final result = <String,List<PluginConfigField>>{};
  for (final entry in raw.entries) {
    final id = entry.key;
    if (id is! String || !providers.containsKey(id)) throw const FormatException('音源配置未声明提供者');
    result[id] = PluginConfigField.parseList(entry.value);
  }
  return Map.unmodifiable(result);
}
