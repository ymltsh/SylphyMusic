/// Exact URL-origin grants. Null preserves an explicitly granted legacy
/// broad network permission; an empty set allows no destinations.
/// This is a URL-origin policy, not an IP-address firewall or DNS pin.
class PluginNetworkScope {
  static const schemes = {'http', 'https', 'ws', 'wss', 'tcp', 'udp'};

  static String origin(Uri uri) {
    if (!schemes.contains(uri.scheme) || !uri.hasAuthority ||
        uri.host.isEmpty || uri.userInfo.isNotEmpty || uri.hasFragment) {
      throw const FormatException('网络地址无效');
    }
    if (const {'tcp','udp'}.contains(uri.scheme) && !uri.hasPort) {
      throw const FormatException('请输入端口');
    }
    final port = uri.hasPort ? uri.port :
        (uri.scheme == 'https' || uri.scheme == 'wss' ? 443 : 80);
    if (port < 1 || port > 65535) throw const FormatException('网络端口无效');
    final host = uri.host.toLowerCase();
    return Uri(scheme: uri.scheme, host: host, port: port).toString();
  }

  static Set<String>? parse(Object? raw) {
    if (raw == null) return null;
    if (raw is! List) {
      throw const FormatException('网络地址无效');
    }
    final result = <String>{};
    for (final item in raw) {
      if (item is! String || item.length > 512) {
        throw const FormatException('网络地址无效');
      }
      final uri = Uri.tryParse(item);
      if (uri == null || (uri.path.isNotEmpty && uri.path != '/') ||
          uri.hasQuery || uri.hasFragment || item.contains('*')) {
        throw const FormatException('请输入网站地址，不含页面路径、参数或通配符');
      }
      result.add(origin(uri));
    }
    return Set.unmodifiable(result);
  }

  static bool allows(Set<String>? origins, Uri uri) {
    try {
      final key = origin(uri);
      return origins == null || origins.contains(key);
    } on FormatException {
      return false;
    }
  }

  /// Keep restrictions across updates/rollback. Null is the broadest scope.
  static Set<String>? intersect(Set<String>? a, Set<String>? b) =>
      a == null ? b : b == null ? a : Set.unmodifiable(a.intersection(b));
}
