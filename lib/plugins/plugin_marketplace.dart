import 'dart:convert';
import 'dart:typed_data';

import 'plugin_distribution.dart';
import 'plugin_store.dart';

const officialMarketplaceUrl =
    'https://raw.githubusercontent.com/ymltsh/SylphyMusic/main/plugin-marketplace/catalog.json';
const marketplacePublicKey = String.fromEnvironment('SYLPHY_PLUGIN_STORE_PUBLIC_KEY');

String marketplaceRepositoryUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
      uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
      value.length > 2048) {
    throw const FormatException('请输入不含凭据或查询参数的 HTTPS 仓库索引地址');
  }
  return uri.toString();
}

List<String> parseMarketplaceRepositories(String? raw) {
  if (raw == null || raw.isEmpty) return [];
  final data = jsonDecode(raw);
  if (data is! List || data.length > 8) throw const FormatException('最多添加八个第三方仓库');
  final urls = <String>{};
  for (final item in data) {
    if (item is! String) throw const FormatException('仓库地址无效');
    final url = marketplaceRepositoryUrl(item);
    if (url != officialMarketplaceUrl) urls.add(url);
  }
  return urls.toList();
}

class MarketplaceSnapshot {
  const MarketplaceSnapshot(this.catalog, this.fetchedAt, {required this.cached});
  final PluginCatalog catalog;
  final DateTime fetchedAt;
  final bool cached;

  String encode() => jsonEncode({
    'catalog': catalog.toJson(),
    'fetchedAt': fetchedAt.toIso8601String(),
  });

  static MarketplaceSnapshot? fromCache(String? raw, String source) {
    if (raw == null || raw.isEmpty || raw.length > 1024 * 1024) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(data['catalog'])));
      return MarketplaceSnapshot(PluginCatalog.parse(bytes, Uri.parse(source)),
          DateTime.parse(data['fetchedAt'] as String), cached: true);
    } catch (_) {
      return null;
    }
  }
}

// SemVer precedence: compare numeric components, then prerelease identifiers;
// build metadata never changes precedence. Non-SemVer legacy versions are
// still installable through the existing local/manual workflows.
class MarketplaceVersion implements Comparable<MarketplaceVersion> {
  MarketplaceVersion._(this.core, this.pre);
  final List<BigInt> core;
  final List<String> pre;
  static MarketplaceVersion? parse(String value) {
    final m = RegExp(r'^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$').firstMatch(value);
    if (m == null) return null;
    final pre = m[4]?.split('.') ?? <String>[];
    if (pre.any((p) => RegExp(r'^0[0-9]+$').hasMatch(p))) return null;
    return MarketplaceVersion._([for (var i = 1; i <= 3; i++) BigInt.parse(m[i]!)], pre);
  }
  @override
  int compareTo(MarketplaceVersion other) {
    for (var i = 0; i < 3; i++) {
      final c = core[i].compareTo(other.core[i]);
      if (c != 0) return c;
    }
    if (pre.isEmpty != other.pre.isEmpty) return pre.isEmpty ? 1 : -1;
    for (var i = 0; i < pre.length && i < other.pre.length; i++) {
      final a = pre[i], b = other.pre[i];
      final numeric = RegExp(r'^[0-9]+
      final c = an != null && bn != null ? an.compareTo(bn) :
          an != null ? -1 : bn != null ? 1 : a.compareTo(b);
      if (c != 0) return c;
    }
    return pre.length.compareTo(other.pre.length);
  }
}

List<PluginRelease> marketplaceLatest(PluginCatalog catalog) {
  final grouped = <String, PluginRelease>{};
  for (final release in catalog.releases) {
    final version = MarketplaceVersion.parse(release.version);
    if (version == null) continue;
    final old = grouped[release.id];
    if (old == null ||
        (release.apiVersion == pluginApiVersion && old.apiVersion != pluginApiVersion) ||
        ((release.apiVersion == pluginApiVersion) == (old.apiVersion == pluginApiVersion) &&
         version.compareTo(MarketplaceVersion.parse(old.version)!) > 0)) {
      grouped[release.id] = release;
    }
  }
  return grouped.values.toList()..sort((a, b) => a.name.compareTo(b.name));
}

String marketplaceStatus(PluginRelease release, InstalledPlugin? installed, String source) {
  if (release.apiVersion != pluginApiVersion) return '不兼容';
  if (installed == null) return '获取';
  if (installed.catalogSource != source) return '其他来源已安装';
  if (release.version == installed.manifest.version) return '已安装';
  final current = MarketplaceVersion.parse(installed.manifest.version);
  final next = MarketplaceVersion.parse(release.version);
  return current != null && next != null && next.compareTo(current) > 0 ? '更新' : '已安装较新或同等版本';
}
);
      final an = numeric.hasMatch(a) ? BigInt.parse(a) : null;
      final bn = numeric.hasMatch(b) ? BigInt.parse(b) : null;
      final c = an != null && bn != null ? an.compareTo(bn) :
          an != null ? -1 : bn != null ? 1 : a.compareTo(b);
      if (c != 0) return c;
    }
    return pre.length.compareTo(other.pre.length);
  }
}

List<PluginRelease> marketplaceLatest(PluginCatalog catalog) {
  final grouped = <String, PluginRelease>{};
  for (final release in catalog.releases) {
    final version = MarketplaceVersion.parse(release.version);
    if (version == null) continue;
    final old = grouped[release.id];
    if (old == null ||
        (release.apiVersion == pluginApiVersion && old.apiVersion != pluginApiVersion) ||
        ((release.apiVersion == pluginApiVersion) == (old.apiVersion == pluginApiVersion) &&
         version.compareTo(MarketplaceVersion.parse(old.version)!) > 0)) {
      grouped[release.id] = release;
    }
  }
  return grouped.values.toList()..sort((a, b) => a.name.compareTo(b.name));
}

String marketplaceStatus(PluginRelease release, InstalledPlugin? installed, String source) {
  if (release.apiVersion != pluginApiVersion) return '不兼容';
  if (installed == null) return '获取';
  if (installed.catalogSource != source) return '其他来源已安装';
  if (release.version == installed.manifest.version) return '已安装';
  final current = MarketplaceVersion.parse(installed.manifest.version);
  final next = MarketplaceVersion.parse(release.version);
  return current != null && next != null && next.compareTo(current) > 0 ? '更新' : '已安装较新或同等版本';
}
