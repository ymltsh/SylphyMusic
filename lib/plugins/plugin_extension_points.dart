import 'dart:convert';

/// Public, named and permission-scoped application extension contracts.
/// Selection belongs to the user, not a guest or its manifest.
enum PluginLibrarySortStatus { idle, preparing, ready, failed }

/// Progress counts distinct names, not tracks. Null total means discovery is
/// still in progress; completed includes reusable cached keys.
class PluginLibrarySortProgress {
  const PluginLibrarySortProgress(this.status, {this.completed = 0, this.total});
  final PluginLibrarySortStatus status;
  final int completed;
  final int? total;

  double? get fraction {
    final count = total;
    if (count == null) return null;
    if (count == 0) return 1.0;
    return (completed / count).clamp(0.0, 1.0).toDouble();
  }
}

enum PluginExtensionPoint {
  lyricsProvider('lyrics.missing', 'provider', 'lyrics.provide', '缺失歌词提供者'),
  lyricsTransform('lyrics.display.transform', 'hook', 'lyrics.transform', '歌词展示处理'),
  recommendationOrder('recommendations.order','hook','recommendations.order','推荐排序'),
  recommendationCandidates('recommendations.candidates','provider','recommendations.provide','推荐候选'),
  searchResults('search.results','provider','search.provide','歌曲搜索'),
  artworkProvider('artwork.missing','provider','artwork.provide','缺失封面提供者'),
  librarySortKey('library.sortKey', 'provider', 'library.sort', '曲库名称排序');

  const PluginExtensionPoint(this.pointName, this.kind, this.permission, this.label);
  final String pointName, kind, permission, label;
  Duration get budget => kind == 'provider'
      ? const Duration(seconds: 8)
      : const Duration(milliseconds: 750);

  bool accepts(Object? value) => switch(this) {
    recommendationOrder => value is List && value.length <= 100 &&
        value.every((v)=>v is int && v >= 0 && v < 100) &&
        value.toSet().length == value.length,
    recommendationCandidates || searchResults => value is List &&
        value.every((v)=>v is Map && v['sourceId'] is String && v['id'] is String &&
          (v['sourceId'] as String).isNotEmpty && (v['id'] as String).isNotEmpty),
    librarySortKey => value is List && value.every((v) => v is String),
    artworkProvider => value is String && value.isNotEmpty && value.length <= 512*1024,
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
