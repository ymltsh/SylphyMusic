import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'plugin_host.dart';
import 'plugin_store.dart';

const _catalogLimit = 512 * 1024;

Uri _remoteUri(String raw) {
  final uri = raw.length <= 8192 ? Uri.tryParse(raw) : null;
  if (uri == null || uri.scheme != 'https' || !uri.hasAuthority ||
      uri.host.isEmpty || uri.userInfo.isNotEmpty || uri.hasFragment) {
    throw const FormatException('需要无内嵌凭据的 HTTPS 地址');
  }
  return uri;
}

String _string(Object? raw, int limit, {bool empty = false}) {
  if (raw is! String || raw.length > limit ||
      (!empty && raw.trim().isEmpty)) {
    throw const FormatException('插件仓库字段无效');
  }
  return raw;
}

class PluginRelease {
  const PluginRelease._(this.id, this.name, this.version, this.apiVersion,
      this.description, this.url, this.sha256);
  final String id, name, version, apiVersion, description, sha256;
  final Uri url;

  factory PluginRelease.parse(Object? raw, Uri origin) {
    if (raw is! Map) throw const FormatException('插件仓库记录无效');
    final id = _string(raw['id'], 96);
    final version = _string(raw['version'], 40);
    final digest = _string(raw['sha256'], 64);
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$').hasMatch(id) ||
        !RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$').hasMatch(version) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('插件仓库版本或摘要无效');
    }
    final url = _remoteUri(origin.resolve(_string(raw['url'], 8192)).toString());
    return PluginRelease._(
      id, _string(raw['name'], 80), version, _string(raw['apiVersion'], 40),
      _string(raw['description'] ?? '', 512, empty: true), url, digest,
    );
  }
}

class PluginCatalog {
  const PluginCatalog(this.name, this.origin, this.releases);
  final String name;
  final Uri origin;
  final List<PluginRelease> releases;

  factory PluginCatalog.parse(Uint8List bytes, Uri origin) {
    final raw = jsonDecode(utf8.decode(bytes));
    if (raw is! Map || raw['format'] != 'sylphy.catalog.v1' ||
        raw['releases'] is! List || (raw['releases'] as List).length > 128) {
      throw const FormatException('不支持的插件仓库格式');
    }
    final releases = <PluginRelease>[];
    final seen = <String>{};
    for (final item in raw['releases'] as List) {
      final release = PluginRelease.parse(item, origin);
      if (!seen.add(release.id + '@' + release.version)) {
        throw const FormatException('插件仓库版本重复');
      }
      releases.add(release);
    }
    return PluginCatalog(
      _string(raw['name'], 100), origin, List.unmodifiable(releases),
    );
  }
}

class DownloadedPlugin {
  const DownloadedPlugin(this.package, this.origin, this.packageDigest,
      this.catalogVerified);
  final PluginPackage package;
  final Uri origin;
  final String packageDigest;
  final bool catalogVerified;
}

class _Download {
  const _Download(this.bytes, this.url);
  final Uint8List bytes;
  final Uri url;
}

/// Trusted user-initiated distribution, not a guest host capability.
/// No automatic checks, registry discovery, shared credentials or cookies.
class PluginDistribution {
  final _clients = <HttpClient>{};
  int _generation = 0;

  void cancel() {
    _generation++;
    for (final client in _clients.toList()) {
      client.close(force: true);
    }
    _clients.clear();
  }

  Future<_Download> _fetch(String url, int limit) async {
    var uri = _remoteUri(url);
    final generation = _generation;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..autoUncompress = false;
    _clients.add(client);
    void check() {
      if (generation != _generation) {
        throw const PluginException('cancelled');
      }
    }

    Future<_Download> work() async {
      for (var redirects = 0; redirects <= 5; redirects++) {
        check();
        final request = await client.getUrl(uri);
        check();
        request.followRedirects = false;
        request.persistentConnection = false;
        request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        final response = await request.close();
        check();
        if ([301, 302, 303, 307, 308].contains(response.statusCode)) {
          final location = response.headers.value(HttpHeaders.locationHeader);
          if (location == null || redirects == 5) {
            throw const FormatException('插件下载重定向无效');
          }
          // A redirect body is irrelevant; cancel it rather than buffer it.
          final subscription = response.listen((_) {});
          await subscription.cancel();
          uri = _remoteUri(uri.resolve(location).toString());
          continue;
        }
        if (response.statusCode != 200 || response.contentLength > limit) {
          throw const PluginException('download_failed');
        }
        final buffer = BytesBuilder(copy: false);
        await for (final chunk in response) {
          check();
          if (buffer.length + chunk.length > limit) {
            throw const PluginException('download_too_large');
          }
          buffer.add(chunk);
        }
        check();
        return _Download(buffer.takeBytes(), uri);
      }
      throw const PluginException('download_failed');
    }

    try {
      return await work().timeout(const Duration(seconds: 30));
    } finally {
      client.close(force: true);
      _clients.remove(client);
    }
  }

  Future<PluginCatalog> catalog(String url) async {
    final generation = _generation;
    final download = await _fetch(url, _catalogLimit);
    if (generation != _generation) throw const PluginException('cancelled');
    return PluginCatalog.parse(download.bytes, download.url);
  }

  Future<DownloadedPlugin> package(String url, {PluginRelease? release}) async {
    final generation = _generation;
    if (release != null && (release.apiVersion != pluginApiVersion ||
        _remoteUri(url) != release.url)) {
      throw const PluginException('incompatible_release');
    }
    final download = await _fetch(url, pluginPackageLimit);
    final digest = sha256.convert(download.bytes).toString();
    if (release != null && release.sha256 != digest) {
      throw const PluginException('package_digest_mismatch');
    }
    final package = await PluginPackage.fromBytes(download.bytes);
    if (generation != _generation) throw const PluginException('cancelled');
    if (release != null && (package.manifest.id != release.id ||
        package.manifest.version != release.version ||
        package.manifest.name != release.name)) {
      throw const PluginException('release_manifest_mismatch');
    }
    return DownloadedPlugin(package, download.url, digest, release != null);
  }
}
