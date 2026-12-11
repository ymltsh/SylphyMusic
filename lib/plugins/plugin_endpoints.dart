import 'dart:convert';

import 'package:synchronized/synchronized.dart';

import '../core/models.dart';
import '../data/app_db.dart';
import '../services/sources.dart';
import 'plugin_host.dart';

const endpointProbePermission = 'sources.endpoint.probe';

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
  });
  final String sourceId, binding;
  final Uri endpoint;
  final bool userTrustedIdentity;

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
    );
  }

  Map<String, Object?> toJson() => {
    'sourceId': sourceId,
    'url': endpoint.toString(),
    'binding': binding,
    'userTrustedIdentity': userTrustedIdentity,
  };

  Map<String, Object?> guestView() => {
    'sourceId': sourceId,
    'url': endpoint.toString(),
    'identity': userTrustedIdentity ? 'user_trusted' : 'server_verified_required',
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

/// User-managed, exact-address credential grants, separate from routing
/// strategy. The current stage probes only; it never mutates source profiles,
/// adapters used by playback, endpoint overrides or cache state.
class PluginEndpoints {
  PluginEndpoints(this._db, this._vault);
  final AppDb _db;
  final AuthVault _vault;
  final _lock = Lock();
  final _generations = <String, int>{};
  final _active = <String, Set<MusicAdapter>>{};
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
          .where((source) => source.enabled && source.kind != SourceKind.local)
          .toList();

  /// Only called by trusted UI after explicit approval of this precise URL.
  /// Source account/configuration must still match the one shown to the user.
  Future<void> grant(
    String pluginId,
    SourceProfile approvedSource,
    Uri endpoint,
  ) => _lock.synchronized(() async {
    endpoint = parsePluginEndpoint(endpoint.toString());
    final current = await _db.source(approvedSource.id);
    if (current == null || !current.enabled ||
        current.kind == SourceKind.local ||
        _binding(current) != _binding(approvedSource)) {
      throw const PluginException('source_changed');
    }
    final grants = await _read(pluginId);
    grants.removeWhere((grant) =>
        grant.sourceId == current.id && grant.endpoint == endpoint);
    grants.add(EndpointGrant(
      sourceId: current.id,
      endpoint: endpoint,
      binding: _binding(current),
      userTrustedIdentity: _weakIdentity(current.kind),
    ));
    await _save(pluginId, grants);
    _invalidate(pluginId);
  });

  void _invalidate(String pluginId) {
    _generations[pluginId] = _generation(pluginId) + 1;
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

  Future<Object?> _probe(PluginCall call, JsonObject args) async {
    call.checkActive();
    final sourceId = args['sourceId'];
    final rawUrl = args['url'];
    if (sourceId is! String || rawUrl is! String) {
      throw const PluginException('invalid_argument');
    }
    final endpoint = parsePluginEndpoint(rawUrl);
    final pluginId = call.session.id;
    final generation = _generation(pluginId);
    final grants = await this.grants(pluginId);
    final grant = grants.where((item) =>
        item.sourceId == sourceId && item.endpoint == endpoint).firstOrNull;
    void check() {
      call.checkActive();
      if (generation != _generation(pluginId)) {
        throw const PluginException('endpoint_grant_changed');
      }
    }

    check();
    if (grant == null) throw const PluginException('endpoint_not_authorized');
    final source = await _db.source(sourceId);
    check();
    if (source == null || !source.enabled ||
        source.kind == SourceKind.local ||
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
