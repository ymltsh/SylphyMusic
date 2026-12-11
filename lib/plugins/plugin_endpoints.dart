import 'dart:convert';
import 'dart:async';

import 'package:synchronized/synchronized.dart';

import '../core/models.dart';
import '../data/app_db.dart';
import '../services/sources.dart';
import 'plugin_host.dart';

const endpointProbePermission = 'sources.endpoint.probe';
const endpointRoutePermission = 'sources.endpoint.route';

Uri parsePluginEndpoint(String raw) {
  final value = raw.trim();
  final uri = value.length <= 2048 ? Uri.tryParse(value) : null;
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.pathSegments.any((part) =>
          part == '.' || part == '..' ||
          part.contains('/') || part.contains('\\') ||
          part.contains(RegExp(r'[\x00-\x1f\x7f]')))) {
    throw const PluginException('invalid_endpoint');
  }
  return uri;
}

String _binding(SourceProfile source) => jsonEncode([
  source.id,
  source.kind.name,
  source.url,
  source.username,
  source.remoteUserId,
  source.webdavBasePath,
  source.webdavMaxDepth,
]);

bool _weakIdentity(SourceKind kind) =>
    kind == SourceKind.webdav || kind == SourceKind.subsonic;

class EndpointGrant {
  const EndpointGrant({
    required this.sourceId,
    required this.endpoint,
    required this.binding,
    required this.userTrustedIdentity,
    this.allowRouting = false,
  });
  final String sourceId, binding;
  final Uri endpoint;
  final bool userTrustedIdentity, allowRouting;

  factory EndpointGrant.parse(Object? value) {
    if (value is! Map ||
        value['sourceId'] is! String ||
        value['url'] is! String ||
        value['binding'] is! String ||
        value['userTrustedIdentity'] is! bool) {
      throw const PluginException('invalid_endpoint_grant');
    }
    return EndpointGrant(
      sourceId: value['sourceId'] as String,
      endpoint: parsePluginEndpoint(value['url'] as String),
      binding: value['binding'] as String,
      userTrustedIdentity: value['userTrustedIdentity'] as bool,
      allowRouting: value['allowRouting'] == true,
    );
  }

  Map<String, Object?> toJson() => {
    'sourceId': sourceId,
    'url': endpoint.toString(),
    'binding': binding,
    'userTrustedIdentity': userTrustedIdentity,
    'allowRouting': allowRouting,
  };

  Map<String, Object?> guestView() => {
    'sourceId': sourceId,
    'url': endpoint.toString(),
    'identity': userTrustedIdentity ? 'user_trusted' : 'server_verified_required',
    'allowRouting': allowRouting,
  };
}

/// Read-only snapshot: probe adapters cannot mutate the application's vault
/// or read another source. Never send these values through the guest bridge.
class _ProbeVault extends AuthVault {
  _ProbeVault(this.sourceId, Map<String, String?> values)
      : _values = Map.unmodifiable(values);
  final String sourceId;
  final Map<String, String?> _values;

  @override
  Future<String?> read(String id, String name) async =>
      id == sourceId ? _values[name] : null;

  @override
  Future<void> write(String id, String name, String value) async =>
      throw const PluginException('read_only_probe');

  @override
  Future<void> delete(String id) async =>
      throw const PluginException('read_only_probe');
}

class _Route {
  _Route(this.session, this.binding, this.profile, this.vault, this.clock, this.ttlMs);
  final PluginSession session;
  final String binding;
  final SourceProfile profile;
  final AuthVault vault;
  final Stopwatch clock;
  final int ttlMs;
  final adapters = <_RoutedReadAdapter>{};
  Timer? timer;
  bool closed = false;
  bool get active => !closed && session.active && clock.elapsedMilliseconds < ttlMs;
  void close() {
    closed = true;
    timer?.cancel();
    for (final adapter in adapters.toList()) {
      try { adapter.close(); } catch (_) {}
    }
    adapters.clear();
  }
}

/// Exact-address grants and ephemeral read-routing leases. The plugin decides
/// when and where to route; the host validates authority and source identity.
class PluginEndpoints {
  PluginEndpoints(this._db, this._vault);
  final AppDb _db;
  final AuthVault _vault;
  final _lock = Lock();
  final _generations = <String, int>{};
  final _active = <String, Set<MusicAdapter>>{};
  final _routes = <String, _Route>{};
  final _revisions = <String, int>{};
  final _changing = <String>{};
  int _revision(String id) => _revisions[id] ?? 0;

  void invalidateSource(String id) {
    _routes.remove(id)?.close();
    _revisions[id] = _revision(id) + 1;
  }

  void invalidateOwnedRoute(String pluginId,String sourceId) {
    final route = _routes[sourceId];
    if (route != null && route.session.id == pluginId) invalidateSource(sourceId);
  }

  void beginSourceChange(String id) {
    _changing.add(id);
    invalidateSource(id);
  }

  void endSourceChange(String id) => _changing.remove(id);

  void clearRoutes() {
    for (final id in _routes.keys.toList()) { invalidateSource(id); }
  }

  void pruneRoutes() {
    for (final entry in _routes.entries.toList()) {
      if (!entry.value.active) invalidateSource(entry.key);
    }
  }

  String? activeRouteAddress(String pluginId, SourceProfile source) {
    final route = _routes[source.id];
    return route != null && route.active && route.session.id == pluginId &&
        route.binding == _binding(source) ? route.profile.url : null;
  }

  bool hasOtherActiveRoute(String pluginId, SourceProfile source) {
    final route = _routes[source.id];
    return route != null && route.active && route.session.id != pluginId &&
        route.binding == _binding(source);
  }

  MusicAdapter? routedRead(SourceProfile source) {
    if (_routes.isEmpty || !source.enabled || _changing.contains(source.id)) return null;
    final route = _routes[source.id];
    if (route == null) return null;
    if (!route.active || route.binding != _binding(source)) {
      invalidateSource(source.id);
      return null;
    }
    final adapter = _RoutedReadAdapter(route, AdapterFactory(route.vault).create(route.profile));
    route.adapters.add(adapter);
    return adapter;
  }

  static const _maxGrants = 16;
  static const _credentialKeys = ['serverId', 'userId', 'token', 'password'];

  String _key(String pluginId) => 'plugins.endpoints.v1.$pluginId';
  int _generation(String pluginId) => _generations[pluginId] ?? 0;

  void register(PluginHost host) {
    host.register('sources.endpoint.list', _list,
        permission: endpointProbePermission);
    host.register(
      'sources.endpoint.probe',
      _probe,
      permission: endpointProbePermission,
      timeout: const Duration(seconds: 12),
    );
    host.register('sources.endpoint.activate', (call, args) async {
      if (!call.session.permissions.contains(endpointProbePermission)) {
        throw const PluginException('permission_denied');
      }
      final ttl = args['ttlMs'];
      if (ttl is! int || ttl < 1000 || ttl > 3600000) {
        throw const PluginException('invalid_argument');
      }
      return _probe(call, args, routeTtl: ttl);
    }, permission: endpointRoutePermission, timeout: const Duration(seconds: 12));
    host.register('sources.endpoint.deactivate', (call, args) async {
      final id = args['sourceId'];
      if (id is! String) throw const PluginException('invalid_argument');
      call.checkActive();
      final route = _routes[id];
      if (route == null || !identical(route.session, call.session)) return false;
      invalidateSource(id);
      return true;
    }, permission: endpointRoutePermission);
    host.register('sources.endpoint.active', (call, args) async {
      call.checkActive();
      pruneRoutes();
      return [for (final route in _routes.values)
        if (identical(route.session, call.session)) {
          'sourceId': route.profile.id, 'url': route.profile.url,
          'remainingMs': route.ttlMs - route.clock.elapsedMilliseconds,
        }];
    }, permission: endpointRoutePermission);
  }

  Future<List<EndpointGrant>> _read(String pluginId) async {
    final raw = await _db.setting(_key(pluginId));
    if (raw == null) return [];
    if (raw.length > 128 * 1024) {
      throw const PluginException('invalid_endpoint_grant');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List || decoded.length > _maxGrants) {
      throw const PluginException('invalid_endpoint_grant');
    }
    return decoded.map(EndpointGrant.parse).toList();
  }

  Future<void> _save(String pluginId, List<EndpointGrant> grants) async {
    final raw = jsonEncode(grants.map((grant) => grant.toJson()).toList());
    if (raw.length > 128 * 1024 || grants.length > _maxGrants) {
      throw const PluginException('endpoint_grant_limit');
    }
    await _db.setSetting(_key(pluginId), raw);
  }

  Future<List<EndpointGrant>> grants(String pluginId) =>
      _lock.synchronized(() => _read(pluginId));

  Future<List<SourceProfile>> eligibleSources() async =>
      (await _db.sources())
          .where((source) => source.enabled && source.kind != SourceKind.local && source.kind != SourceKind.plugin)
          .toList();

  /// Only called by trusted UI after explicit approval of this precise URL.
  /// Source account/configuration must still match the one shown to the user.
  Future<void> grant(
    String pluginId,
    SourceProfile approvedSource,
    Uri endpoint, {bool allowRouting = false, bool replaceRouting = false}
  ) => _lock.synchronized(() async {
    endpoint = parsePluginEndpoint(endpoint.toString());
    final current = await _db.source(approvedSource.id);
    if (current == null || !current.enabled ||
        current.kind == SourceKind.local || current.kind == SourceKind.plugin ||
        _binding(current) != _binding(approvedSource)) {
      throw const PluginException('source_changed');
    }
    final grants = await _read(pluginId);
    grants.removeWhere((grant) =>
        grant.sourceId == current.id &&
        (grant.endpoint == endpoint || (replaceRouting && allowRouting && grant.allowRouting)));
    grants.add(EndpointGrant(
      sourceId: current.id,
      endpoint: endpoint,
      binding: _binding(current),
      userTrustedIdentity: _weakIdentity(current.kind),
      allowRouting: allowRouting,
    ));
    await _save(pluginId, grants);
    _invalidate(pluginId);
  });

  void _invalidate(String pluginId) {
    _generations[pluginId] = _generation(pluginId) + 1;
    for (final entry in _routes.entries.toList()) {
      if (entry.value.session.id == pluginId) invalidateSource(entry.key);
    }
    for (final adapter in _active[pluginId]?.toList() ?? <MusicAdapter>[]) {
      try { adapter.close(); } catch (_) {}
    }
  }

  Future<void> revoke(String pluginId, EndpointGrant grant) =>
      _lock.synchronized(() async {
        _invalidate(pluginId);
        final grants = await _read(pluginId);
        grants.removeWhere((item) =>
            item.sourceId == grant.sourceId && item.endpoint == grant.endpoint);
        await _save(pluginId, grants);
      });

  Future<void> clear(String pluginId) => _lock.synchronized(() async {
    _invalidate(pluginId);
    await _save(pluginId, []);
  });

  Future<Object?> _list(PluginCall call, JsonObject args) async {
    final grants = await this.grants(call.session.id);
    call.checkActive();
    final result = <Map<String, Object?>>[];
    for (final grant in grants) {
      final source = await _db.source(grant.sourceId);
      call.checkActive();
      if (source != null && source.enabled &&
          _binding(source) == grant.binding) {
        result.add(grant.guestView());
      }
    }
    return result;
  }

  Future<Map<String, String?>> _snapshot(SourceProfile source) async => {
    for (final key in _credentialKeys)
      key: await _vault.read(source.id, key),
  };

  bool _has(String? value) => value != null && value.isNotEmpty;

  bool _completeIdentity(SourceKind kind, Map<String, String?> values) {
    if (kind == SourceKind.webdav) {
      // Anonymous access is also supported by the original adapter.
      return true;
    }
    if (kind == SourceKind.subsonic) return values['password'] != null;
    if (!_has(values['serverId']) || !_has(values['token'])) return false;
    return kind == SourceKind.plex || _has(values['userId']);
  }

  Future<Object?> _probe(PluginCall call, JsonObject args, {int? routeTtl}) async {
    call.checkActive();
    final sourceId = args['sourceId'];
    final rawUrl = args['url'];
    if (sourceId is! String || rawUrl is! String) {
      throw const PluginException('invalid_argument');
    }
    final endpoint = parsePluginEndpoint(rawUrl);
    final pluginId = call.session.id;
    final generation = _generation(pluginId);
    pruneRoutes();
    final revision = _revision(sourceId);
    final existingRoute = _routes[sourceId];
    if (routeTtl != null && existingRoute != null && !identical(existingRoute.session, call.session)) {
      throw const PluginException('route_owned');
    }
    final grants = await this.grants(pluginId);
    final grant = grants.where((item) =>
        item.sourceId == sourceId && item.endpoint == endpoint).firstOrNull;
    void check() {
      call.checkActive();
      if (generation != _generation(pluginId) || _changing.contains(sourceId) ||
          (routeTtl != null && revision != _revision(sourceId))) {
        throw const PluginException('endpoint_grant_changed');
      }
    }

    check();
    if (grant == null || (routeTtl != null && !grant.allowRouting)) {
      throw const PluginException('endpoint_not_authorized');
    }
    final source = await _db.source(sourceId);
    check();
    if (source == null || !source.enabled ||
        source.kind == SourceKind.local || source.kind == SourceKind.plugin ||
        _binding(source) != grant.binding ||
        grant.userTrustedIdentity != _weakIdentity(source.kind)) {
      throw const PluginException('source_changed');
    }
    final snapshot = await _snapshot(source);
    check();
    if (!_completeIdentity(source.kind, snapshot)) {
      return {'ok': false, 'reason': 'missing_identity_or_credentials'};
    }
    final before = await _db.source(sourceId);
    check();
    if (before == null || !before.enabled || _binding(before) != grant.binding) {
      throw const PluginException('source_changed');
    }
    final candidate = SourceProfile(
      id: source.id,
      name: source.name,
      kind: source.kind,
      url: endpoint.toString(),
      username: source.username,
      remoteUserId: source.remoteUserId,
      enabled: true,
      lastSync: source.lastSync,
      webdavBasePath: source.webdavBasePath,
      webdavMaxDepth: source.webdavMaxDepth,
    );
    // User already authorized sending this source's credentials to this exact
    // address. Existing protocol validation retains TLS and redirect checks.
    final adapter = AdapterFactory(_ProbeVault(source.id, snapshot))
        .create(candidate);
    _active.putIfAbsent(pluginId, () => <MusicAdapter>{}).add(adapter);
    final unregister = call.onCancel(adapter.close);
    try {
      check();
      try {
        await adapter.validateConnection();
      } catch (_) {
        check();
        return {'ok': false, 'reason': 'validation_failed'};
      }
      check();
      final after = await _db.source(sourceId);
      final afterCredentials = await _snapshot(source);
      check();
      if (after == null || !after.enabled ||
          _binding(after) != grant.binding ||
          _credentialKeys.any((key) => snapshot[key] != afterCredentials[key])) {
        return {'ok': false, 'reason': 'source_changed'};
      }
      if (routeTtl != null) {
        if (!_routes.containsKey(sourceId) && _routes.length >= 32) {
          throw const PluginException('route_limit');
        }
        _routes.remove(sourceId)?.close();
        final route = _Route(call.session, grant.binding, candidate,
            _ProbeVault(sourceId, snapshot), Stopwatch()..start(), routeTtl);
        _routes[sourceId] = route;
        _revisions[sourceId] = revision + 1;
        route.timer = Timer(Duration(milliseconds: routeTtl), () {
          if (identical(_routes[sourceId], route)) invalidateSource(sourceId);
        });
      }
      return {
        'ok': true,
        'identity': grant.userTrustedIdentity
            ? 'user_trusted'
            : source.kind == SourceKind.plex
                ? 'server_and_token_validated'
                : 'server_and_account_validated',
      };
    } finally {
      unregister();
      _active[pluginId]?.remove(adapter);
      if (_active[pluginId]?.isEmpty == true) _active.remove(pluginId);
      adapter.close();
    }
  }
}


/// Never let a revoked route start another credential-bearing adapter read.
/// An already issued HTTP body/native media ticket is owned by its caller;
/// it cannot be retroactively unsent by revoking the lease.
class _RoutedReadAdapter extends MusicAdapter {
  _RoutedReadAdapter(this.route, this.delegate) : super(delegate.profile);
  final _Route route;
  final MusicAdapter delegate;
  bool _closed = false;

  @override
  void checkReadActive() {
    if (_closed || !route.active) throw const PluginException('route_expired');
  }

  Future<T> _read<T>(Future<T> Function() work) async {
    checkReadActive();
    final result = await work();
    checkReadActive();
    return result;
  }

  @override
  Stream<List<Track>> libraryPages() => libraryPagesWithBudget(null);

  @override
  Stream<List<Track>> libraryPagesWithBudget(Future<void> Function()? beforeRequest) async* {
    checkReadActive();
    await for (final page in delegate.libraryPagesWithBudget(() async {
      checkReadActive();
      if (beforeRequest != null) await beforeRequest();
      checkReadActive();
    })) {
      checkReadActive();
      yield page;
    }
    checkReadActive();
  }

  @override
  Future<List<Track>> fetchLibrary() => _read(delegate.fetchLibrary);
  @override
  Future<Uri> mediaUrl(Track track) => _read(() => delegate.mediaUrl(track));
  @override
  Future<Map<String,String>> mediaHeaders() => _read(delegate.mediaHeaders);
  @override
  Future<String?> lyrics(Track track) => _read(() => delegate.lyrics(track));
  @override
  Future<Uri?> coverUrl(Track track) => _read(() => delegate.coverUrl(track));
  @override
  Future<List<Uri>> coverUrls(Track track) => _read(() => delegate.coverUrls(track));
  @override
  Future<List<Uri>> artistCoverUrls(Track track) => _read(() => delegate.artistCoverUrls(track));
  @override
  Future<void> login(String password) async => throw UnsupportedError('路由只用于读取');
  @override
  Future<List<RemotePlaylist>> fetchPlaylists() async => throw UnsupportedError('歌单使用原配置');
  @override
  Future<RemotePlaylist> fetchPlaylist(String id) async => throw UnsupportedError('歌单使用原配置');
  @override
  Future<RemotePlaylist> createPlaylist(String name) async => throw UnsupportedError('路由只用于读取');
  @override
  Future<void> mutatePlaylist(RemotePlaylist before,List<String> desired) async => throw UnsupportedError('路由只用于读取');
  @override
  Future<void> deletePlaylist(String id) async => throw UnsupportedError('路由只用于读取');
  @override
  void close() {
    if (_closed) return;
    _closed = true;
    route.adapters.remove(this);
    delegate.close();
  }
}
