import 'dart:convert';

/// Public, named and permission-scoped application extension contracts.
/// Selection belongs to the user, not a guest or its manifest.
enum PluginExtensionPoint {
  lyricsProvider('lyrics.missing', 'provider', 'lyrics.provide', '缺失歌词提供者'),
  lyricsTransform('lyrics.display.transform', 'hook', 'lyrics.transform', '歌词展示处理'),
  recommendationOrder('recommendations.order','hook','recommendations.order','推荐排序');

  const PluginExtensionPoint(this.pointName, this.kind, this.permission, this.label);
  final String pointName, kind, permission, label;
  Duration get budget => this == lyricsProvider
      ? const Duration(seconds: 8)
      : const Duration(milliseconds: 750);

  bool accepts(Object? value) => switch(this) {
    recommendationOrder => value is List && value.length <= 100 &&
        value.every((v)=>v is int && v >= 0 && v < 100) &&
        value.toSet().length == value.length,
    _ => value is String && value.trim().isNotEmpty && utf8.encode(value).length <= 96 * 1024,
  };
}

Set<String> parseSelectedExtensions(Object? raw, Set<String> permissions) {
  if (raw == null) return const {};
  if (raw is! List || raw.length > PluginExtensionPoint.values.length) {
    throw const FormatException('插件扩展选择无效');
  }
  final selected = <String>{};
  for (final item in raw) {
    if (item is! String || !selected.add(item) ||
        !PluginExtensionPoint.values.any((point) =>
          point.pointName == item && permissions.contains(point.permission))) {
      throw const FormatException('插件扩展选择无效');
    }
  }
  return selected;
}
