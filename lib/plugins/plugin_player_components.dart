/// Static component declaration. The layout stores only stable IDs, not code,
/// guest results or manifest-owned styles.
class PluginPlayerComponent {
  const PluginPlayerComponent(this.id, this.label, this.refreshOnTrackChange);
  final String id, label;
  final bool refreshOnTrackChange;
  String get handler => 'player.component.' + id;
  Map<String, Object?> toJson() => {
    'label': label, 'refreshOnTrackChange': refreshOnTrackChange,
  };
}

Map<String, PluginPlayerComponent> parsePlayerComponents(
  Object? raw, Set<String> permissions,
) {
  if (raw == null) return const {};
  if (raw is! Map || raw.length > 8 ||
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
    if (label is! String || label.trim().isEmpty || label.length > 80 ||
        label.contains(RegExp(r'[\x00-\x1f\x7f]')) ||
        refresh is! bool || (refresh && !permissions.contains('player.read'))) {
      throw const FormatException('插件组件属性或权限无效');
    }
    result[id] = PluginPlayerComponent(id, label, refresh);
  }
  return Map.unmodifiable(result);
}
