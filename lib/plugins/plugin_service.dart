import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:synchronized/synchronized.dart';
import 'package:uuid/uuid.dart';

import '../data/app_db.dart';
import '../core/models.dart';
import '../services/sources.dart';
import '../services/app_updates.dart';
import 'plugin_manager.dart';
import 'plugin_root.dart';
import 'plugin_capabilities.dart';
import 'plugin_resources.dart';
import 'plugin_prompts.dart';
import 'plugin_services.dart';
import 'plugin_network_scope.dart';
import 'plugin_websocket_api.dart';
import 'plugin_socket_api.dart';
import 'plugin_native_action.dart';
import 'plugin_store.dart';
import 'plugin_failures.dart';
import 'plugin_endpoints.dart';
import 'plugin_diagnostics.dart';
import 'plugin_host.dart';
import 'plugin_configuration.dart';
import 'plugin_ui.dart';
import 'plugin_ui_invalidations.dart';
import 'plugin_distribution.dart';
import 'plugin_marketplace.dart';
import 'plugin_event_contract.dart';
import 'plugin_extension_points.dart';
import 'plugin_player_components.dart';
import 'plugin_player_styles.dart';
import 'plugin_source_adapter.dart';
import 'plugin_source_ui.dart';

/// The global switch is an execution gate, separate from each approved
/// plugin's saved preference. No package discovery or engine startup when off.
class PluginService extends ChangeNotifier {
  PluginService(this._db, Directory root, this._manager, AuthVault vault,
      {String Function()? githubMirror})
      : _githubMirror = githubMirror ?? (() => AppUpdates.defaultMirror),
        _store = PluginStore(root),
        _capabilities = PluginCapabilities(_db),
        _endpoints = PluginEndpoints(_db, vault) {
    rootAccess = PluginRoot(_manager);
    prompts = PluginPrompts((owner,result) {
      if(!enabled || !owner.active)return;
      unawaited(_manager.request(owner.id,'event','ui.prompt.result',result,
        stillValid:()=>enabled && owner.active).then<void>((_) {},onError:(Object _,StackTrace __) {}));
    });
    prompts.register(_manager.host);
    PluginServices((id) {
      if(!enabled)return null;
      final owner=_manager.readySession(id);
      final record=_records.where((r)=>r.id==id).firstOrNull;
      if(owner==null || record==null || !owner.permissions.contains('services.provide'))return null;
      return PluginServiceEndpoint(owner,record.manifest.serviceExports);
    },(target,name,payload,valid)=>_manager.request(target.id,'provider',name,payload,
      executionBudget:const Duration(seconds:5),stillValid:valid),
      (caller,result) {
        if(!enabled || !caller.active)return;
        unawaited(_manager.request(caller.id,'event','services.result',result,
          stillValid:()=>enabled && caller.active).then<void>((_) {},onError:(Object _,StackTrace __) {}));
      },maxPending:_manager.maxQueued,codec:_manager.codec).register(_manager.host);
    resources.register(_manager.host);
    _capabilities.register(_manager.host, resources:resources);
    // Own declared surfaces only; invalidation grants no new data access.
    _manager.host.register('ui.invalidate', (call, args) async {
      call.checkActive();
      final session = uiSession(call.session.id);
      final record = _records.where((item) => item.id == call.session.id).firstOrNull;
      final kind = args['kind'], id = args['id'];
      if (kind is! String || id is! String || id.length > 96 ||
          session == null || record == null) throw const PluginException('invalid_argument');
      final allowed = switch (kind) {
        'page' => record.manifest.ui.pages.containsKey(id) &&
            _manager.hasHandler(record.id, 'provider', 'ui.page.$id'),
        'component' => playerComponent(record.id, id) != null,
        _ => false,
      };
      if (!allowed) throw const PluginException('permission_denied');
      uiInvalidations.invalidate(call.session, session, kind, id);
      return true;
    });
    PluginWebSocketApi((owner, name, data) async {
      if (!owner.active) return;
      await _manager.request(owner.id, 'event', name, data,
        stillValid: () => owner.active);
    }).register(_manager.host);
    PluginSocketApi(emit:(owner,name,data)async{
      if(!owner.active)return;
      await _manager.request(owner.id,'event',name,data,stillValid:()=>owner.active);
    }).register(_manager.host);
    _endpoints.register(_manager.host);
    _manager.onStateChanged = _notify;
    _manager.onFault = _runtimeFault;
    _manager.host.register('log.write', (call, arguments) async {
      call.checkActive();
      final level = arguments['level'];
      final message = arguments['message'];
      if (level is! String || !['info', 'warn', 'error'].contains(level) ||
          message is! String || message.length > 1024) {
        throw const PluginException('invalid_argument');
      }
      _manager.diagnostics.add(call.session.id, level, message, guest: true);
      return true;
    });
    _manager.host.register('config.get', (call, arguments) async {
      call.checkActive();
      final record = _records.firstWhere((item) => item.id == call.session.id);
      return PluginConfigField.resolve(record.manifest.configuration, record.values);
    });
    _manager.host.register('sources.config.get', (call, arguments) async {
      final id = arguments['sourceId'];
      if (id is! String || id.length > 256) throw const PluginException('invalid_argument');
      final record = _records.where((item) => item.id == call.session.id).firstOrNull;
      final source = await _db.source(id);
      call.checkActive();
      if (record == null || source == null ||
          record.manifest.sourceEditor?.kinds.contains(source.kind.name) != true) return null;
      final values = await _readSourceValues(record.id, id, 'editor', record.manifest.sourceEditor!.fields);
      call.checkActive();
      return values;
    }, permission: 'sources.configure');
    // Only disclose the calling provider's own selection and build state.
    _manager.host.register('library.sort.status', (call, arguments) async {
      call.checkActive();
      const point = PluginExtensionPoint.librarySortKey;
      final selected = selectedExtension(point)?.id == call.session.id;
      final active = _activeExtension(point);
      final ownActive = selected &&
          active?.record.id == call.session.id &&
          identical(_manager.readySession(call.session.id), call.session);
      final progress = librarySortStatus.value;
      return {
        'selected': selected,
        'active': ownActive,
        'status': ownActive ? progress.status.name : 'idle',
        'completed': ownActive ? progress.completed : 0,
        'total': ownActive ? progress.total : null,
      };
    }, permission: 'library.sort');
    _manager.host.register('api.describe', (call, arguments) async {
      call.checkActive();
      return {
        'version': pluginApiVersion,
        'methods': _manager.host.availableMethods(call.session),
        if (call.session.permissions.contains('network.access') ||
            call.session.permissions.contains('network.websocket') ||
            call.session.permissions.contains('network.download') ||
            call.session.permissions.contains('network.tcp') ||
            call.session.permissions.contains('network.udp'))
          'networkOrigins': call.session.networkOrigins?.toList(),
        'extensions': [
          for (final point in PluginExtensionPoint.values)
            if (call.session.permissions.contains(point.permission))
              {'name': point.pointName, 'kind': point.kind},
          if (call.session.permissions.contains('player.delegate'))
            {'name': 'player.target', 'kind': 'provider'},
        ],
        'events': [
          for (final entry in pluginEvents.entries)
            if (entry.value == null || call.session.permissions.contains(entry.value)) entry.key,
        ]..sort(),
      };
    });
  }

  static const _rootKey = 'plugins.root.v1';
  static const _globalKey = 'plugins.enabled.v1';
  static const _registryKey = 'plugins.registry.v2';
  static const _legacyRegistryKey = 'plugins.registry.v1';
  static const _activationKey = 'plugins.activating.v2';
  final AppDb _db;
  final String Function() _githubMirror;
  final PluginStore _store;
  final PluginManager _manager;
  final PluginCapabilities _capabilities;
  final resources = PluginResources();
  late final PluginPrompts prompts;
  final PluginEndpoints _endpoints;

  Future<void> Function(String,Object,bool)? playbackTargetAction;
  bool Function(String,Object,bool)? canPlaybackTargetAction;
  Future<void> Function(PluginNativeAction)? playbackControlAction;

  Future<void> runPlaybackTargetAction(String id,Object identity,{required bool local})async{
    _fileSession(id,identity,'player.delegate');
    final action=playbackTargetAction;
    if(action==null)throw const PluginException('target_unavailable');
    await action(id,identity,local);
  }

  Future<void> runPlaybackControlAction(String id,Object identity,PluginNativeAction request) async {
    _fileSession(id,identity,'player.control');
    final action=playbackControlAction;
    if(!request.kind.isPlaybackControl || action==null)throw const PluginException('target_unavailable');
    final value=request.value;
    if(request.kind.requiresValue && (value==null || !value.isFinite || value<0 || value>1)){
      throw const PluginException('invalid_argument');
    }
    await action(request);
  }

  bool canReadVisualQueue(String id,Object identity) => enabled &&
      _manager.activeSession(id,identity)?.permissions.contains('player.read')==true;

  bool canNativeAction(String id,Object identity,PluginNativeAction action) {
    final session=_manager.activeSession(id,identity);
    if(!enabled || session==null || !session.permissions.contains(action.kind.permission))return false;
    if(action.kind.isPlaybackControl)return playbackControlAction!=null;
    return switch(action.kind){
      PluginNativeActionKind.selectPlaybackTarget=>canPlaybackTargetAction?.call(id,identity,false)==true,
      PluginNativeActionKind.releasePlaybackTarget=>canPlaybackTargetAction?.call(id,identity,true)==true,
      _=>true,
    };
  }

  PluginSession _fileSession(String id, Object identity, String permission) {
    _requireEnabled();
    final session = _manager.activeSession(id, identity);
    if (session == null || !session.permissions.contains(permission)) {
      throw const PluginException('permission_denied');
    }
    return session;
  }

  /// These trusted entry points are intentionally not guest API methods.
  Future<JsonObject> importUserFile(String id, Object identity, String path, String name) async {
    final session = _fileSession(id, identity, 'files.import');
    final info = await resources.openUserFile(session,File(path), name: name,
      checkActive: () { _fileSession(id, identity, 'files.import'); });
    _fileSession(id, identity, 'files.import');
    // Best effort hint; resource.list remains the authoritative inbox.
    unawaited(_manager.request(id, 'event', 'files.imported', info,
      stillValid: () => enabled && session.active).then<void>((_) {},onError:(Object _,StackTrace __) {}));
    return info;
  }

  /// A displayed image is a small sealed resource owned by this exact session.
  /// This does not grant files.export or expose an OS path.
  Future<Uint8List?> uiImage(String id,Object identity,String resourceId)async{
    final session=_manager.activeSession(id,identity);
    if(!enabled || session==null)return null;
    final info=resources.list(session).where((r)=>r['id']==resourceId).firstOrNull;
    if(info==null || info['sealed']!=true || (info['bytes'] as int)>512*1024 ||
        !const {'image/png','image/jpeg','image/webp'}.contains(info['mimeType']))return null;
    try{return await resources.export(session,resourceId,maxBytes:512*1024);}catch(_){return null;}
  }

  /// Package assets are host-owned immutable bytes, not guest resource handles.
  Future<Uint8List?> uiPackageAsset(String id, Object identity, String path) async {
    if (!enabled || !identical(uiSession(id), identity)) return null;
    final record = _records.where((item) => item.id == id).firstOrNull;
    if (record == null || !record.enabled || !running(id)) return null;
    try {
      final bytes = await _store.verifiedAsset(record, path);
      return enabled && identical(uiSession(id), identity) &&
          identical(_records.where((item) => item.id == id).firstOrNull, record)
          ? bytes : null;
    } catch (_) {
      return null;
    }
  }

  List<JsonObject> exportableResources(String id, Object identity) =>
      resources.list(_fileSession(id, identity, 'files.export')).where((r)=>r['sealed']==true).toList();

  Future<Uint8List> exportUserResource(String id, Object identity, String resourceId) async {
    final bytes=await resources.export(_fileSession(id,identity,'files.export'),resourceId);
    _fileSession(id,identity,'files.export');return bytes;
  }

  Future<void> saveUserResourceTo(String id,Object identity,String resourceId,String path)async{
    final session=_fileSession(id,identity,'files.export');
    await resources.copyTo(session,resourceId,File(path),checkActive:(){_fileSession(id,identity,'files.export');});
  }

  final _lock = Lock();
  final _distribution = PluginDistribution();
  final _errors = <String, String>{};
  List<InstalledPlugin> _records = [];
  Map<String,String> _legacyNames = const {};
  bool _legacyUnreadable = false;
  bool _enabled = false;
  bool _ready = false;
  bool _closed = false;
  bool _switching = false;
  Future<void>? _shutdownTask;
  int _generation = 0;
  String? _notice;

  late final PluginRoot rootAccess;

  // One setting keeps the switch and approvals together. false means off,
  // an object means on and maps each approved ID to its package digest.
  Map<String, String> _rootGrants = {};

  Future<void> _saveRoot(Map<String, String>? grants) async {
    await _db.setSetting(_rootKey, jsonEncode(grants ?? false));
    _rootGrants = grants ?? {};
  }

  Future<void> _pruneRootGrants(List<InstalledPlugin> records) async {
    if (_rootGrants.isEmpty) return;
    final retained = {
      for (final plugin in records)
        if (plugin.enabled &&
            plugin.manifest.permissions.contains('host.root') &&
            _rootGrants[plugin.id] == plugin.digest)
          plugin.id: plugin.digest,
    };
    if (retained.length != _rootGrants.length) await _saveRoot(retained);
  }

  Future<void> _restoreRoot() async {
    final saved = await _db.setting(_rootKey);
    if (saved == null || saved == 'false') return;
    try {
      final grants = jsonDecode(saved);
      if (grants is! Map<String, dynamic> ||
          grants.values.any((value) => value is! String)) {
        throw const FormatException();
      }
      _rootGrants = Map<String, String>.from(grants);
      await _pruneRootGrants(_records);
      if (!_closed) rootAccess.enable(true);
    } on FormatException {
      await _saveRoot(null);
      _notice = '高级授权设置损坏，高级模式已关闭。';
    }
  }

  Future<void> setRootMode(bool value) => _lock.synchronized(() async {
    _requireEnabled();
    if (value == rootAccess.enabled) return;
    await _saveRoot(value ? <String, String>{} : null);
    if (enabled) rootAccess.enable(value);
    _notify();
  });

  Future<void> setRootGrant(InstalledPlugin plugin, Object identity, bool value) =>
      _lock.synchronized(() async {
    _requireEnabled();
    final session = _manager.activeSession(plugin.id, identity);
    if (!rootAccess.enabled || session == null ||
        !identical(session, _manager.readySession(plugin.id)) ||
        !_records.contains(plugin) || !plugin.enabled ||
        !plugin.manifest.permissions.contains('host.root')) {
      throw const PluginException('permission_denied');
    }
    final grants = {..._rootGrants};
    if (value) {
      grants[plugin.id] = plugin.digest;
    } else {
      grants.remove(plugin.id);
    }
    await _saveRoot(grants);
    if (!value) {
      rootAccess.revoke(plugin.id);
    } else if (enabled && rootAccess.enabled &&
        identical(session, _manager.readySession(plugin.id))) {
      rootAccess.grant(session);
    }
    _notify();
  });

  bool get enabled => _enabled && !_closed;
  bool get ready => _ready;
  String? get notice => _notice;
  List<InstalledPlugin> get installed => List.unmodifiable(_records);
  /// Display-only names. Legacy records never become InstalledPlugin objects,
  /// contribute capabilities, restore grants, or enter runtime activation.
  List<String> get outdatedPluginNames => enabled ? [
    for(final entry in _legacyNames.entries)
      if(!_records.any((record)=>record.id==entry.key)) entry.value,
  ] : const [];
  bool get hasOutdatedPlugins => enabled &&
      (_legacyUnreadable || outdatedPluginNames.isNotEmpty);

  Future<void> _loadLegacyPluginNotice() async {
    _legacyNames=const {};
    _legacyUnreadable=false;
    try {
      final raw=await _db.setting(_legacyRegistryKey);
      if(raw==null || raw.isEmpty)return;
      if(raw.length>256*1024){_legacyUnreadable=true;return;}
      final decoded=jsonDecode(raw);
      if(decoded is! List){_legacyUnreadable=true;return;}
      final names=<String,String>{};
      for(final item in decoded){
        final manifest=item is Map?item['manifest']:null;
        if(manifest is! Map){_legacyUnreadable=true;continue;}
        final id=manifest['id'],name=manifest['name'];
        if(id is! String || id.isEmpty || id.length>96 ||
            name is! String || name.trim().isEmpty || name.length>256){
          _legacyUnreadable=true;continue;
        }
        names[id]=name;
      }
      _legacyNames=Map.unmodifiable(names);
    } catch (_) {
      // A legacy record must never block the current plugin system.
      _legacyUnreadable=true;
    }
  }
  bool running(String id) => enabled && _manager.isRunning(id);

  /// Manifest-only styles use the existing installed registry and permission
  /// lifecycle, without starting a provider or exposing a new runtime API.
  Map<String, String> playerStyleChoices(PlayerStyleTarget target) => {
    for (final record in _records)
      if (record.enabled && running(record.id) &&
          record.grantedPermissions.contains('player.styles'))
        for (final style in record.manifest.playerStyles.values)
          if (style.target == target)
            '${record.id}/${style.id}': '${style.label} · ${record.manifest.name}',
  };

  PluginPlayerStyle? playerStyle(String? ref, PlayerStyleTarget target) {
    if (!enabled || ref == null) return null;
    final separator = ref.indexOf('/');
    if (separator < 1) return null;
    final id = ref.substring(0, separator);
    final record = _records.where((r) => r.id == id).firstOrNull;
    if (record == null || !record.enabled || !running(id) ||
        !record.grantedPermissions.contains('player.styles')) return null;
    final style = record.manifest.playerStyles[ref.substring(separator + 1)];
    return style?.target == target ? style : null;
  }
  String? failure(String id) => _manager.isQuarantined(id)
      ? '插件未正常结束，请重启应用。'
      : _records.any((p) => p.id == id && p.manifest.requiresRetiredCapabilities)
          ? '此插件使用已移除的局域网接口，请安装适配基础网络接口的新版本。'
          : _errors[id];
  List<PluginLogEntry> diagnostics(String id) => enabled
      ? _manager.diagnostics.entries(id) : [];
  List<String> registeredProviders(String id) => enabled
      ? (_manager.registrations(id)?.providers.toList() ?? []) : [];
  Object? uiSession(String id) => enabled ? _manager.sessionIdentity(id) : null;

  List<InstalledPlugin> get uiPlugins => enabled
      ? List.unmodifiable(_records.where((item) =>
          running(item.id) && !item.manifest.ui.isEmpty))
      : const [];

  bool get hasTools => enabled && (uiPlugins.isNotEmpty || _records.any((item) =>
      running(item.id) && item.grantedPermissions.contains('ui.prompt')));

  final _menuSessionIds = Expando<String>();
  String _menuSessionId(Object identity) => _menuSessionIds[identity] ??= const Uuid().v4();

  /// Namespaced native menu contributions. Only trusted UI invokes these.
  List<({String token, String label})> contributedActions(String location) {
    if (!enabled || !PluginUiContributions.locations.contains(location)) return const [];
    final contextPermission = PluginUiContributions.contextPermission(location);
    final actions = <({String token, String label})>[];
    for (final record in _records) {
      final identity = uiSession(record.id);
      if (identity == null || !record.grantedPermissions.contains('ui.contribute') ||
          (contextPermission != null && !record.grantedPermissions.contains(contextPermission))) continue;
      final commands = record.manifest.ui.actionsAt(location);
      for (final command in commands) {
        if (!hasCommand(record.id, command)) continue;
        actions.add((token: 'plugin:${record.id}:$command:${_menuSessionId(identity)}',
          label: '${record.manifest.name} · ${record.manifest.commands[command]}'));
      }
    }
    return actions;
  }

  Future<Object?> runContribution(String location, String token, {TrackRef? track, String? playlistId}) async {
    _requireEnabled();
    final parts = token.split(':');
    if (parts.length != 4 || parts.first != 'plugin' ||
        !contributedActions(location).any((action) => action.token == token)) {
      throw const PluginException('command_unavailable');
    }
    final record = _records.firstWhere((item) => item.id == parts[1]);
    final session = uiSession(record.id);
    if (session == null || (location == 'track.context' && track == null) ||
        (location == 'playlist.context' && (playlistId == null || playlistId.isEmpty))) {
      throw const PluginException('command_unavailable');
    }
    final playlist = location == 'playlist.context' ? await _db.playlist(playlistId!) : null;
    if (location == 'playlist.context' && playlist == null) throw const PluginException('command_unavailable');
    if (!identical(uiSession(record.id),session) || !contributedActions(location).any((a)=>a.token==token)) {
      throw const PluginException('command_unavailable');
    }
    final payload = <String, Object?>{
      'location': location,
      if (playlist != null) 'playlistId': playlist.id,
      if (track != null && record.grantedPermissions.contains('library.read'))
        'track': {'sourceId': track.sourceId, 'id': track.id},
    };
    try {
      return await _manager.request(record.id, 'command', parts[2], payload,
        stillValid: () => enabled && identical(uiSession(record.id), session) &&
            contributedActions(location).any((action) => action.token == token));
    } finally {
      _notify();
    }
  }

  bool hasCommand(String id, String name) =>
      enabled && _manager.hasHandler(id, 'command', name);
  List<String> registeredEvents(String id) => enabled
      ? (_manager.registrations(id)?.events.toList() ?? []) : [];
  List<String> registeredHooks(String id) => enabled
      ? (_manager.registrations(id)?.hooks.toList() ?? []) : [];

  /// Application owns reload/sync; registration never executes a plugin by itself.
  Future<void> Function(SourceProfile)? onPluginSourceAdded;
  Future<void> Function()? onPluginSourceEdited;

  InstalledPlugin? _sourceProvider(String pluginId, String providerId) {
    if (!enabled) return null;
    final record = _records.where((item) => item.id == pluginId).firstOrNull;
    if (record == null || !record.enabled ||
        !record.manifest.sourceProviders.containsKey(providerId) ||
        !_manager.canUseSourceProvider(pluginId, sourceProviderHandler(providerId))) return null;
    return record;
  }

  List<({InstalledPlugin plugin, String id, String label})> get sourceProviderOptions => [
    if (enabled)
      for (final plugin in _records)
        for (final entry in plugin.manifest.sourceProviders.entries)
          if (_sourceProvider(plugin.id, entry.key) != null)
            (plugin: plugin, id: entry.key, label: entry.value),
  ];

  bool matchesProviderSource(InstalledPlugin plugin,String id,SourceProfile source) =>
      source.kind == SourceKind.plugin && source.url == sourceProviderBinding(plugin.id,id);

  List<InstalledPlugin> sourceEditors(SourceProfile source) => enabled
      ? List.unmodifiable(_records.where((record) => record.enabled &&
          record.manifest.sourceEditor?.kinds.contains(source.kind.name) == true &&
          _manager.canUseSourceEditor(record.id))) : const [];

  String _sourceKey(String pluginId, String sourceId, String scope) =>
      'plugins.source.v1.' + Uri.encodeComponent(sourceId) + '/' + pluginId + '/' + scope;

  Future<Map<String, Object?>?> _readSourceValues(String pluginId, String sourceId,
      String scope, List<PluginConfigField> fields) async {
    final raw = await _db.setting(_sourceKey(pluginId, sourceId, scope));
    if (raw == null) return null;
    return PluginConfigField.resolve(fields, jsonDecode(raw));
  }

  bool _sameSource(SourceProfile a, SourceProfile b) => a.id == b.id &&
      a.kind == b.kind && a.url == b.url && a.username == b.username &&
      a.remoteUserId == b.remoteUserId && a.enabled == b.enabled &&
      a.webdavBasePath == b.webdavBasePath && a.webdavMaxDepth == b.webdavMaxDepth;

  void _checkEditor(InstalledPlugin expected, SourceProfile source, Object session) {
    if (!sourceEditors(source).any((item) => identical(item, expected)) ||
        !identical(uiSession(expected.id), session)) {
      throw const PluginException('source_editor_unavailable');
    }
  }

  Future<Map<String, Object?>?> loadSourceEditor(InstalledPlugin expected,
      SourceProfile source, Object session) async {
    _checkEditor(expected, source, session);
    final current = await _db.source(source.id);
    if (current == null || !_sameSource(current, source)) throw const PluginException('source_changed');
    final values = await _readSourceValues(expected.id, source.id, 'editor', expected.manifest.sourceEditor!.fields);
    _checkEditor(expected, source, session);
    return values;
  }

  Future<void> saveSourceEditor(InstalledPlugin expected, SourceProfile source,
      Object session, Map<String,Object?> values) => _lock.synchronized(() async {
    _checkEditor(expected, source, session);
    final checked = PluginConfigField.resolve(expected.manifest.sourceEditor!.fields, values, strict: true);
    await _db.db.transaction((tx) async {
      final rows = await tx.query('sources', where: 'id=?', whereArgs: [source.id]);
      _checkEditor(expected, source, session);
      if (rows.isEmpty || !_sameSource(SourceProfile.fromRow(rows.single), source)) {
        throw const PluginException('source_changed');
      }
      await tx.rawInsert('INSERT OR REPLACE INTO settings(key,value) VALUES(?,?)',
        [_sourceKey(expected.id,source.id,'editor'),jsonEncode(checked)]);
    });
    _endpoints.invalidateOwnedRoute(expected.id,source.id);
    if (identical(uiSession(expected.id), session) &&
        _manager.hasHandler(expected.id, 'event', 'sources.config.changed')) {
      unawaited(_manager.request(expected.id, 'event', 'sources.config.changed',
        {'sourceId': source.id}).then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    }
  });

  String? sourceEditorRoute(InstalledPlugin plugin, SourceProfile source) =>
      enabled ? _endpoints.activeRouteAddress(plugin.id, source) : null;

  bool sourceEditorOtherRoute(InstalledPlugin plugin, SourceProfile source) =>
      enabled && _endpoints.hasOtherActiveRoute(plugin.id, source);

  Future<String?> runSourceEditorAction(InstalledPlugin expected, SourceProfile source,
      Object session, String action) async {
    _checkEditor(expected, source, session);
    if (!expected.manifest.sourceEditor!.actions.containsKey(action)) {
      throw const PluginException('invalid_ui_action');
    }
    final values = await loadSourceEditor(expected, source, session);
    if (values == null) throw const PluginException('source_config_required');
    var expired = false;
    bool valid() => !expired && identical(uiSession(expected.id),session) &&
        sourceEditors(source).any((item) => identical(item,expected));
    try {
      final result = await _manager.request(expected.id, 'provider', 'ui.source.action',
        {'sourceId':source.id,'action':action,'values':values},
        executionBudget: const Duration(seconds:20), stillValid: valid,
      ).timeout(const Duration(seconds:25));
      final current = await _db.source(source.id);
      if (!valid() || current == null || !_sameSource(current,source)) {
        throw const PluginException('cancelled');
      }
      if (result == null) return null;
      if (result is! String || result.length > 4096) throw const PluginException('invalid_ui_result');
      return result;
    } finally { expired = true; }
  }

  Future<Map<String,Object?>> loadProviderConfig(InstalledPlugin expected, String providerId,
      SourceProfile source) async {
    if (!identical(_sourceProvider(expected.id,providerId),expected) ||
        source.kind != SourceKind.plugin ||
        source.url != sourceProviderBinding(expected.id,providerId)) {
      throw const PluginException('source_provider_unavailable');
    }
    final fields = expected.manifest.sourceConfiguration[providerId] ?? const <PluginConfigField>[];
    return await _readSourceValues(expected.id,source.id,'provider.'+providerId,fields) ??
        PluginConfigField.resolve(fields,null);
  }

  bool sourceProviderAvailable(SourceProfile profile) {
    if (profile.kind != SourceKind.plugin) return true;
    if (!enabled) return false;
    try {
      final binding = parseSourceProviderBinding(profile.url);
      return _sourceProvider(binding.pluginId, binding.providerId) != null;
    } catch (_) { return false; }
  }

  MusicAdapter createSourceAdapter(SourceProfile profile, {Map<String,Object?>? draftConfiguration}) {
    final binding = parseSourceProviderBinding(profile.url);
    final record = _sourceProvider(binding.pluginId, binding.providerId);
    final session = uiSession(binding.pluginId);
    bool valid() => record != null && session != null &&
        identical(uiSession(binding.pluginId), session) &&
        identical(_sourceProvider(binding.pluginId, binding.providerId), record);
    return PluginSourceAdapter(profile, (operation, arguments, isCurrent) async {
      var expired = false;
      bool current() => !expired && valid() && isCurrent();
      if (!current()) throw const PluginException('source_provider_unavailable');
      try {
        final fields = record!.manifest.sourceConfiguration[binding.providerId] ?? const <PluginConfigField>[];
        final configuration = draftConfiguration ?? (fields.isEmpty ? const <String,Object?>{} :
          await _readSourceValues(binding.pluginId,profile.id,'provider.'+binding.providerId,fields) ?? PluginConfigField.resolve(fields,null));
        if (!current()) throw const PluginException('cancelled');
        final result = await _manager.request(binding.pluginId, 'provider',
          sourceProviderHandler(binding.providerId),
          {'operation': operation, 'sourceId': profile.id, 'configuration':configuration, ...arguments},
          executionBudget: const Duration(seconds: 20), stillValid: current,
        ).timeout(const Duration(seconds: 25));
        if (!current()) throw const PluginException('cancelled');
        return result;
      } on TimeoutException {
        throw const PluginException('source_provider_timeout');
      } finally {
        expired = true;
      }
    }, valid);
  }

  /// Called only by trusted UI after the user selects a declared provider.
  Future<void> addPluginSource(InstalledPlugin expected, String providerId, String name, {Map<String,Object?>? configuration}) async {
    final profile = await _lock.synchronized(() async {
      _requireEnabled();
      final record = _sourceProvider(expected.id, providerId);
      if (!identical(record, expected)) throw const PluginException('source_provider_unavailable');
      name = name.trim();
      if (name.isEmpty || name.length > 80) throw const PluginException('invalid_argument');
      final candidate = SourceProfile(
        id: const Uuid().v4(), name: name, kind: SourceKind.plugin,
        url: sourceProviderBinding(expected.id, providerId), username: '',
      );
      final fields = expected.manifest.sourceConfiguration[providerId] ?? const <PluginConfigField>[];
      final checked = PluginConfigField.resolve(fields,configuration,strict: configuration != null);
      final adapter = createSourceAdapter(candidate,draftConfiguration: checked) as PluginSourceAdapter;
      try {
        final identity = await adapter.validateIdentity();
        if (!identical(_sourceProvider(expected.id, providerId), expected)) {
          throw const PluginException('cancelled');
        }
        final source = SourceProfile(
          id: candidate.id, name: candidate.name, kind: candidate.kind,
          url: candidate.url, username: '', remoteUserId: identity,
        );
        await _db.db.transaction((tx) async {
          if (!identical(_sourceProvider(expected.id,providerId),expected)) throw const PluginException('cancelled');
          await tx.insert('sources',source.toRow());
          await tx.rawInsert('INSERT OR REPLACE INTO settings(key,value) VALUES(?,?)',
            [_sourceKey(expected.id,source.id,'provider.'+providerId),jsonEncode(checked)]);
        });
        return source;
      } finally {
        adapter.close();
      }
    });
    try { await onPluginSourceAdded?.call(profile); }
    catch (_) {
      // Source was already committed. Do not present an index failure as a
      // failed creation; users may retry sync without adding a duplicate.
      _manager.diagnostics.add(expected.id,'warn','source_initial_sync_failed');
    }
  }

  /// Edit while disabled so no active source reader can observe mixed config.
  /// Existing identity is immutable; a changed account must be added anew.
  Future<void> editPluginSource(InstalledPlugin expected, String providerId,
      SourceProfile source, String name, Map<String,Object?> configuration) async {
    await _lock.synchronized(() async {
      if (source.enabled || source.kind != SourceKind.plugin ||
          source.url != sourceProviderBinding(expected.id,providerId) ||
          !identical(_sourceProvider(expected.id,providerId),expected)) {
        throw const PluginException('source_provider_unavailable');
      }
      name = name.trim();
      if (name.isEmpty || name.length > 80) throw const PluginException('invalid_argument');
      final fields = expected.manifest.sourceConfiguration[providerId] ?? const <PluginConfigField>[];
      final checked = PluginConfigField.resolve(fields,configuration,strict:true);
      final current = await _db.source(source.id);
      if (current == null || !_sameSource(current,source)) throw const PluginException('source_changed');
      final adapter = createSourceAdapter(source,draftConfiguration:checked) as PluginSourceAdapter;
      try { await adapter.validateIdentity(); } finally { adapter.close(); }
      await _db.db.transaction((tx) async {
        final rows = await tx.query('sources',where:'id=?',whereArgs:[source.id]);
        if (!identical(_sourceProvider(expected.id,providerId),expected) ||
            rows.isEmpty || !_sameSource(SourceProfile.fromRow(rows.single),source)) {
          throw const PluginException('source_changed');
        }
        await tx.update('sources',{'name':name},where:'id=?',whereArgs:[source.id]);
        await tx.rawInsert('INSERT OR REPLACE INTO settings(key,value) VALUES(?,?)',
          [_sourceKey(expected.id,source.id,'provider.'+providerId),jsonEncode(checked)]);
      });
    });
    await onPluginSourceEdited?.call();
  }

  final uiInvalidations = PluginUiInvalidations();
  final playerComponentRevision = ValueNotifier<int>(0);
  List<({InstalledPlugin record, Object session})> _activeComponents = [];

  List<InstalledPlugin> get playerComponentPlugins => enabled
      ? List.unmodifiable(_records.where((record) =>
        record.enabled && record.manifest.playerComponents.values.any((component) =>
          _manager.canUsePlayerComponent(record.id, component.handler,
              requiresProvider: component.requiresProvider))))
      : const [];

  PluginPlayerComponent? playerComponent(String? pluginId, String? componentId) {
    if (!enabled || pluginId == null || componentId == null) return null;
    final record = _records.where((item) => item.id == pluginId).firstOrNull;
    if (record == null || !record.enabled) return null;
    final component = record.manifest.playerComponents[componentId];
    return component != null && _manager.canUsePlayerComponent(pluginId, component.handler,
        requiresProvider: component.requiresProvider)
        ? component : null;
  }

  static const _shortcutKey='plugins.player.shortcuts.v1';
  List<String>? _shortcutOrder;
  List<String>? get playerShortcutOrder=>_shortcutOrder==null?null:List.unmodifiable(_shortcutOrder!);
  static String shortcutId(String pluginId,String componentId)=>'$pluginId:$componentId';

  Future<void> _loadPlayerShortcuts() async {
    try {
      final raw=await _db.setting(_shortcutKey);
      final value=raw==null||raw.isEmpty?null:jsonDecode(raw);
      _shortcutOrder=value is List && value.length<=4 && value.every((id)=>id is String && id.length<=161)
        ? List.unmodifiable(value.cast<String>().toSet()):null;
    }catch(_){_shortcutOrder=null;}
  }

  Future<void> setPlayerShortcutOrder(List<String>? order) => _lock.synchronized(() async {
    _requireEnabled();
    if(order!=null && (order.length>4 || order.toSet().length!=order.length ||
        order.any((id)=>!playerShortcuts.any((s)=>shortcutId(s.pluginId,s.componentId)==id)))){
      throw const PluginException('invalid_argument');
    }
    await _db.setSetting(_shortcutKey,jsonEncode(order));
    _shortcutOrder=order==null?null:List.unmodifiable(order);
    _notify();
  });

  List<({String pluginId,String componentId,String label,String icon})> get pinnedPlayerShortcuts {
    final available=playerShortcuts;
    final order=_shortcutOrder;
    if(order==null)return available.take(2).toList();
    final byId={for(final s in available)shortcutId(s.pluginId,s.componentId):s};
    return [for(final id in order)if(byId[id]!=null)byId[id]!];
  }

  List<({String pluginId,String componentId,String label,String icon})> get playerShortcuts {
    final result=<({String pluginId,String componentId,String label,String icon})>[];
    for(final record in playerComponentPlugins){
      if(!record.grantedPermissions.contains('ui.contribute'))continue;
      for(final c in record.manifest.playerComponents.values){
        if(c.quickIcon==null || playerComponent(record.id,c.id)==null)continue;
        result.add((pluginId:record.id,componentId:c.id,label:c.label,icon:c.quickIcon!));
      }
    }
    return result;
  }

  bool canRefreshComponentOnTrack(String? id,String? componentId){
    if(id==null)return false;
    final component=playerComponent(id,componentId),session=uiSession(id);
    return component!=null && session!=null && _canRefreshComponentOnTrack(id,session,component);
  }

  bool _canRefreshComponentOnTrack(String id,Object session,PluginPlayerComponent component) =>
      component.refreshOnTrackChange &&
      _manager.activeSession(id,session)?.permissions.contains('player.read')==true;

  Future<Map<String,Object>?> loadVisualData({
    required String pluginId,required String componentId,required String instanceId,
    required String event,required bool Function() isCurrent,
    Map<String,Object> parameters=const {},
  }) async {
    final component=playerComponent(pluginId,componentId);
    final schema=component?.visual?.data;
    final session=uiSession(pluginId);
    if(component==null || schema==null || schema.isEmpty || session==null ||
        !const {'open','refresh','trackChanged'}.contains(event) ||
        (event=='trackChanged' && !_canRefreshComponentOnTrack(pluginId,session,component)))return null;
    final values=<String,Object>{for(final field in component.visual!.parameterFields)
      field.key:field.accepts(parameters[field.key])?parameters[field.key]!:field.initial};
    var expired=false;
    bool valid()=>!expired && isCurrent() &&
        identical(uiSession(pluginId),session) && identical(playerComponent(pluginId,componentId),component);
    if(!valid())return null;
    try{
      final result=await _manager.request(pluginId,'provider',component.handler,
        {'instanceId':instanceId,'event':event,'surface':'visual',
          if(values.isNotEmpty)'parameters':values},
        executionBudget:const Duration(seconds:2),stillValid:valid).timeout(const Duration(seconds:4));
      if(!valid() || result==null)return null;
      return schema.snapshot(result);
    }on FormatException{
      _manager.diagnostics.add(pluginId,'warn','component_result_rejected');return null;
    }catch(_){return null;}finally{expired=true;}
  }

  Future<PluginComponentModel?> loadPlayerComponent({
    required String pluginId, required String componentId, required String instanceId,
    required String event, required bool Function() isCurrent,
    bool shortcut=false,PluginComponentModel? previous,String? action,Object? value,
  }) async {
    final component = playerComponent(pluginId, componentId);
    final session = uiSession(pluginId);
    if (component == null || component.visual != null || session == null ||
        (!shortcut && !component.canvas) ||
        !['open', 'refresh', 'trackChanged','action'].contains(event) ||
        (event == 'trackChanged' && !_canRefreshComponentOnTrack(pluginId,session,component)) ||
        (shortcut && !playerShortcuts.any((s)=>s.pluginId==pluginId && s.componentId==componentId))) return null;
    if(event=='action' ? action==null || previous?.acceptsAction(action,value)!=true : action!=null || previous!=null || value!=null)return null;
    final revision = playerComponentRevision.value;
    var expired = false;
    bool valid() => !expired && isCurrent() &&
        playerComponentRevision.value == revision &&
        identical(uiSession(pluginId), session) &&
        identical(playerComponent(pluginId, componentId), component) &&
        (!shortcut || playerShortcuts.any((s)=>s.pluginId==pluginId && s.componentId==componentId));
    if (!valid()) return null;
    try {
      final result = await _manager.request(pluginId, 'provider', component.handler,
        {'instanceId': instanceId, 'event': event,
          if(shortcut)'surface':'shortcut',
          if(action!=null)'action':action,if(value!=null)'value':value},
        executionBudget: const Duration(seconds: 2), stillValid: valid,
      ).timeout(const Duration(seconds: 4));
      if (!valid()) return null;
      if(result==null)return null;
      try{
        final model=PluginComponentModel.parse(result,shortcut:shortcut);
        final record=_records.firstWhere((r)=>r.id==pluginId);
        if(model.layout?.tree?.descendants.any((n)=>n.page!=null && !record.manifest.ui.pages.containsKey(n.page))==true){
          throw const FormatException('Unknown page');
        }
        return model;
      }
      on FormatException{_manager.diagnostics.add(pluginId,'warn','component_result_rejected');return null;}
    } catch (_) {
      return null;
    } finally {
      expired = true;
    }
  }

  final extensionRevision = ValueNotifier<int>(0);
  final librarySortStatus = ValueNotifier(
    const PluginLibrarySortProgress(PluginLibrarySortStatus.idle),
  );
  List<({InstalledPlugin record, Object session})?> _activeExtensions = [];

  List<InstalledPlugin> extensionCandidates(PluginExtensionPoint point) =>
      enabled ? List.unmodifiable(_records.where((record) =>
        record.enabled && _manager.canUseExtension(record.id, point))) : const [];

  InstalledPlugin? selectedExtension(PluginExtensionPoint point) {
    if (!enabled) return null;
    final selected = _records.where((record) => record.selectedExtensions.contains(point.pointName));
    // Corrupt or ambiguous settings must not select an arbitrary provider.
    return selected.length == 1 ? selected.single : null;
  }

  bool hasActiveExtension(PluginExtensionPoint point) => _activeExtension(point) != null;

  ({InstalledPlugin record, Object session})? _activeExtension(PluginExtensionPoint point) {
    final record = selectedExtension(point);
    if (record == null || !record.enabled || !_manager.canUseExtension(record.id, point)) return null;
    final session = _manager.sessionIdentity(record.id);
    return session == null ? null : (record: record, session: session);
  }

  Future<void> selectExtension(PluginExtensionPoint point, InstalledPlugin? selected) =>
      _lock.synchronized(() async {
    _requireEnabled();
    if (selected != null && !extensionCandidates(point).contains(selected)) {
      throw const PluginException('extension_unavailable');
    }
    await _save([
      for (final record in _records)
        if (record.selectedExtensions.contains(point.pointName) || identical(record, selected))
          record.withExtensions({
            ...record.selectedExtensions.where((name) => name != point.pointName),
            if (identical(record, selected)) point.pointName,
          })
        else record,
    ]);
  });

  Future<Object?> invokeSelectedExtension(PluginExtensionPoint point, Object? payload) async {
    final active = _activeExtension(point);
    if (active == null) return null;
    final revision = extensionRevision.value;
    final result = await _manager.invokeExtension(active.record.id, point, payload);
    if (extensionRevision.value != revision || _activeExtension(point) != active) return null;
    return result;
  }

  void _notify() {
    if (_closed) return;
    _endpoints.pruneRoutes();
    final active = [for (final point in PluginExtensionPoint.values) _activeExtension(point)];
    // Initial empty state and unrelated management changes do not invalidate UI.
    final changed = _activeExtensions.isEmpty
        ? active.any((item) => item != null)
        : !listEquals(_activeExtensions, active);
    _activeExtensions = active;
    if (changed) extensionRevision.value++;
    final components = <({InstalledPlugin record, Object session})>[];
    for (final record in playerComponentPlugins) {
      final session = uiSession(record.id);
      if (session != null) components.add((record: record, session: session));
    }
    if (!listEquals(_activeComponents, components)) {
      _activeComponents = components;
      playerComponentRevision.value++;
    }
    notifyListeners();
  }

  void _requireEnabled() {
    if (!enabled) throw StateError('插件系统未启用');
  }

  Future<void> startup() async {
    try {
      // The initial OHOS HAP has no compatible QuickJS-NG runtime.
      // Never restore a persisted enabled switch into an unsupported engine.
      if (!kIsWeb && Platform.operatingSystem == 'ohos') {
        _notice = 'HarmonyOS 实验版暂不支持插件运行。';
        return;
      }
      await _lock.synchronized(() async {
        if (_closed) return;
        if (await _db.setting(_globalKey) != 'true' || _closed) return;
        if (await _db.setting(_activationKey) == 'true') {
          // A previous process stopped during activation. Fail closed.
          await _saveRoot(null);
          await _db.setSetting(_globalKey, 'false');
          await _db.setSetting(_activationKey, 'false');
          _notice = '上次插件启动未正常结束，插件系统已关闭。';
          return;
        }
        final records = _store.decode(await _db.setting(_registryKey));
        if (_closed) return;
        _records = records;
        await _loadLegacyPluginNotice();
        await _loadPlayerShortcuts();
        if(_closed)return;
        await _restoreRoot();
        if (!_closed) _enabled = true;
      });
    } catch (_) {
      _enabled = false;
      _notice = '无法读取插件设置，已跳过插件加载。';
    } finally {
      _ready = true;
      _notify();
    }
    if (enabled) await _activateEnabled();
  }

  Future<void> setGlobalEnabled(bool value) async {
    if (value && !kIsWeb && Platform.operatingSystem == 'ohos') {
      throw StateError('HarmonyOS 实验版暂不支持插件运行。');
    }
    if (_closed || !_ready || _switching) return;
    _switching = true;
    try {
      await _setGlobalEnabled(value);
    } finally {
      _switching = false;
      _notify();
    }
  }

  Future<void> _setGlobalEnabled(bool value) async {
    if (!value) {
      rootAccess.enable(false);
      // Revoke access before waiting for a queued settings write.
      _enabled = false;
      _endpoints.clearRoutes();
      _generation++;
      _distribution.cancel();
      _notify();
      final stopped = _manager.stopAll().then<bool>(
        (_) => true,
        onError: (Object _, StackTrace __) => false,
      );
      await _lock.synchronized(() async {
        // Shutdown drains this lock before closing the database. Do not
        // discard an explicit disable just because shutdown has started.
        await _db.setSetting(_globalKey, 'false');
        await _saveRoot(null);
        final clean = await stopped;
        _records = [];
        _legacyNames=const {};
        _legacyUnreadable=false;
        _errors.clear();
        _manager.diagnostics.clearAll();
        _notice = clean ? null : '部分插件未正常结束，请重启应用。';
        _notify();
      });
      return;
    }
    await _lock.synchronized(() async {
      if (_closed || _enabled) return;
      if (_manager.hasQuarantined) {
        _notice = '存在未正常结束的插件，请重启应用。';
        _notify();
        return;
      }
      final records = _store.decode(await _db.setting(_registryKey));
      await _saveRoot(null);
      await _db.setSetting(_globalKey, 'true');
      if (_closed) return;
      _records = records;
      await _loadLegacyPluginNotice();
      await _loadPlayerShortcuts();
      if(_closed)return;
      _notice = null;
      _enabled = true;
      _notify();
    });
    if (enabled) unawaited(_activateEnabled());
  }

  Future<void> _save(List<InstalledPlugin> records) async {
    final encoded = _store.encode(records);
    await _pruneRootGrants(records);
    await _db.setSetting(_registryKey, encoded);
    _records = records;
    _notify();
  }

  Future<void> _activateEnabled() async {
    final generation = _generation;
    try {
      // Each activation has a separate lock acquisition so disabling the
      // feature doesn't have to wait for the whole saved plugin list.
      for (final record in List<InstalledPlugin>.of(_records)) {
        if (!enabled || generation != _generation || _manager.hasQuarantined) break;
        await _lock.synchronized(() async {
          if (!enabled || generation != _generation) return;
          final current = _records.where((p) => p.id == record.id).firstOrNull;
          if (current != null && current.enabled) await _activate(current);
        });
      }
    } catch (_) {
      if (enabled) {
        _notice = '部分插件未能启动，请在插件管理中检查。';
        _notify();
      }
    }
  }

  void _runtimeFault(String id, String code) {
    if (!enabled) return;
    _errors[id] = '运行时异常，插件已停止。';
    final generation = _generation;
    final record = _records.where((item) => item.id == id).firstOrNull;
    _notify();
    // Serialize with replacement, uninstall and user preferences. Never
    // disable a newly installed release because an older session failed.
    unawaited(_lock.synchronized(() async {
      if (!enabled || generation != _generation || record == null) return;
      final current = _records.where((item) => item.id == id).firstOrNull;
      if (!identical(current, record) || running(id) || !record.enabled) return;
      await _save([
        for (final item in _records) item.id == id ? item.withEnabled(false) : item,
      ]);
    }).catchError((Object _) {
      if (enabled) {
        _notice = '无法保存故障插件的停用状态，请检查设置。';
        _notify();
      }
    }));
  }

  Future<void> _activate(InstalledPlugin plugin) async {
    if (!enabled || _manager.isRunning(plugin.id) ||
        plugin.manifest.requiresRetiredCapabilities) return;
    if (_manager.hasQuarantined) {
      _notice = '存在未正常结束的插件，重启应用后才能启动其它插件。';
      _notify();
      return;
    }
    _errors.remove(plugin.id);
    var marker = false;
    try {
      final source = await _store.verifiedSource(plugin);
      if (!enabled) return;
      await _db.setSetting(_activationKey, 'true');
      marker = true;
      if (!enabled) return;
      await _manager.startScript(
        id: plugin.id,
        entry: plugin.id,
        verifiedSource: source,
        grantedPermissions: plugin.grantedPermissions,
        networkOrigins: plugin.networkOrigins,
      );
      if (!enabled) {
        await _manager.stop(plugin.id);
        return;
      }
      // Manifest commands are public contributions. Detect typos at activation
      // instead of displaying buttons that silently do nothing.
      for (final name in plugin.manifest.commands.keys) {
        if (!_manager.hasHandler(plugin.id, 'command', name)) {
          throw StateError('manifest_command_missing');
        }
      }
      if(plugin.grantedPermissions.contains('services.provide')) {
        for(final name in plugin.manifest.serviceExports.keys) {
          if(!_manager.hasHandler(plugin.id,'provider','service.$name')) {
            throw const PluginException('manifest_service_missing');
          }
        }
      }
      for (final page in plugin.manifest.ui.pages.keys) {
        if (!_manager.hasHandler(plugin.id, 'provider', 'ui.page.' + page)) {
          throw const PluginException('manifest_page_missing');
        }
      }
      for (final component in plugin.grantedPermissions.contains('player.components')
          ? plugin.manifest.playerComponents.values : const <PluginPlayerComponent>[]) {
        if (component.requiresProvider &&
            !_manager.hasHandler(plugin.id, 'provider', component.handler)) {
          throw const PluginException('manifest_component_missing');
        }
      }
      for (final id in plugin.grantedPermissions.contains('sources.provide')
          ? plugin.manifest.sourceProviders.keys : const <String>[]) {
        if (!_manager.hasHandler(plugin.id, 'provider', sourceProviderHandler(id))) {
          throw const PluginException('manifest_source_provider_missing');
        }
      }
      if (plugin.grantedPermissions.contains('sources.configure') &&
          plugin.manifest.sourceEditor?.actions.isNotEmpty == true &&
          !_manager.hasHandler(plugin.id,'provider','ui.source.action')) {
        throw const PluginException('manifest_source_action_missing');
      }
      await _manager.request(plugin.id, 'event', 'app.started', null);
      if (enabled) {
        _manager.enableEvents(plugin.id);
        if (rootAccess.enabled && _rootGrants[plugin.id] == plugin.digest) {
          rootAccess.grant(_manager.readySession(plugin.id)!);
        }
      }
    } catch (error) {
      _errors[plugin.id] = '启动失败：${pluginFailureMessage(error)}';
      try {
        await _manager.stop(plugin.id);
      } catch (_) {
        _errors[plugin.id] = '插件未正常结束，请重启应用。';
      }
      if (enabled) {
        await _save([
          for (final record in _records)
            record.id == plugin.id ? record.withEnabled(false) : record,
        ]);
      }
    } finally {
      if (marker && !_manager.isQuarantined(plugin.id)) {
        await _db.setSetting(_activationKey, 'false');
      }
      _notify();
    }
  }

  Future<PluginCatalog> fetchCatalog(String url) async {
    _requireEnabled();
    final generation = _generation;
    final catalog = await _distribution.catalog(url);
    if (!enabled || generation != _generation) {
      throw const PluginException('cancelled');
    }
    return catalog;
  }

  Future<List<String>> marketplaceRepositories() async {
    _requireEnabled();
    final generation = _generation;
    final raw = await _db.setting('plugins.marketplace.repositories.v1');
    if (!enabled || generation != _generation) throw const PluginException('cancelled');
    return parseMarketplaceRepositories(raw);
  }

  Future<void> saveMarketplaceRepositories(List<String> urls) => _lock.synchronized(() async {
    _requireEnabled();
    final checked = parseMarketplaceRepositories(jsonEncode(urls));
    final old = parseMarketplaceRepositories(await _db.setting('plugins.marketplace.repositories.v1'));
    _requireEnabled();
    await _db.setSetting('plugins.marketplace.repositories.v1', jsonEncode(checked));
    for (final source in old.where((item) => !checked.contains(item))) {
      await _db.setSetting('plugins.marketplace.cache.v1.$source', '');
    }
  });

  Future<MarketplaceSnapshot?> marketplaceCache(String source) async {
    _requireEnabled();
    final generation = _generation;
    final raw = await _db.setting('plugins.marketplace.cache.v1.$source');
    if (!enabled || generation != _generation) throw const PluginException('cancelled');
    return MarketplaceSnapshot.fromCache(raw, source);
  }

  Future<MarketplaceSnapshot> refreshMarketplace(String source) async {
    _requireEnabled();
    final generation = _generation;
    final catalog = source == officialMarketplaceUrl
        ? await _distribution.officialCatalog(source, publicKey: marketplacePublicKey,
            githubMirror: _githubMirror())
        : await _distribution.catalog(source);
    if (!enabled || generation != _generation) throw const PluginException('cancelled');
    final snapshot = MarketplaceSnapshot(catalog, DateTime.now(), cached: false);
    await _lock.synchronized(() async {
      if (!enabled || generation != _generation) throw const PluginException('cancelled');
      final encoded = snapshot.encode();
      // Signed query parameters in package URLs may contain temporary secrets.
      // Such catalogs remain browsable but are not persisted.
      if (catalog.releases.every((release) => !release.url.hasQuery) &&
          utf8.encode(encoded).length <= 1024 * 1024) {
        await _db.setSetting('plugins.marketplace.cache.v1.$source', encoded);
      }
    });
    if (!enabled || generation != _generation) throw const PluginException('cancelled');
    return snapshot;
  }

  Future<DownloadedPlugin> fetchPackage(String url, {PluginRelease? release,
      bool accelerateGithub = false}) async {
    _requireEnabled();
    final generation = _generation;
    final result = await _distribution.package(url, release: release,
      accelerateGithub: accelerateGithub, githubMirror: _githubMirror());
    if (!enabled || generation != _generation) {
      throw const PluginException('cancelled');
    }
    return result;
  }

  /// The trusted UI confirms the parsed manifest, grants and optional
  /// activation in one interaction. Commit the installation before starting.
  Future<void> install(PluginPackage package, {String? catalogSource,
      Set<String>? grants, bool enable = false}) => _lock.synchronized(() async {
    _requireEnabled();
    if (_records.any((item) => item.id == package.manifest.id)) {
      throw StateError('已安装同 ID 插件，请先卸载旧版本');
    }
    final record = InstalledPlugin(
      manifest: package.manifest,
      digest: package.digest,
      enabled: enable,
      catalogSource: catalogSource,
      grantedPermissions: grants,
    );
    if (grants != null && (grants.contains('host.root') ||
        !package.manifest.permissions.containsAll(grants))) {
      throw const PluginException('permission_denied');
    }
    final next = [..._records, record.withValues(
      PluginConfigField.resolve(record.manifest.configuration, null),
    )];
    // A fresh installation never inherits orphaned data from a removed ID.
    await _capabilities.clearStorage(record.id);
    await _endpoints.clear(record.id);
    await _store.write(record, package);
    if (!enabled) {
      await _store.remove(record);
      return;
    }
    try {
      await _save(next);
    } catch (_) {
      await _store.remove(record);
      rethrow;
    }
    if (enable && enabled) await _activate(next.last);
  });

  /// User-approved replacement. Registry replacement is the commit point.
  /// Newly requested capabilities require an explicit grant from trusted UI.
  Future<void> replace(InstalledPlugin expected, PluginPackage package, {
      String? catalogSource, Set<String>? grants, bool enable = false}) =>
      _lock.synchronized(() async {
    _requireEnabled();
    final current = _records.firstWhere((item) => item.id == expected.id);
    if (!identical(current, expected) || package.manifest.id != current.id ||
        package.manifest.version == current.manifest.version) {
      throw StateError('插件版本已变化或版本号相同');
    }
    if (current.catalogSource != catalogSource) {
      throw StateError('插件更新来源不同，请勿覆盖原有授权');
    }
    if (grants != null && (grants.contains('host.root') ||
        !package.manifest.permissions.containsAll(grants))) {
      throw const PluginException('permission_denied');
    }
    final next = InstalledPlugin(
      catalogSource: catalogSource,
      manifest: package.manifest,
      digest: package.digest,
      enabled: enable,
      values: PluginConfigField.resolve(package.manifest.configuration, current.values),
      previous: current.snapshot(),
      // Omitted grants retain the old restricted set. Explicit trusted UI
      // consent can grant newly declared capabilities in the same dialog.
      grantedPermissions: grants ??
          current.grantedPermissions.intersection(package.manifest.permissions),
      networkOrigins: current.networkOrigins,
    );
    final records = [for (final item in _records) item.id == current.id ? next : item];
    await _store.write(next, package);
    _requireEnabled();
    await _manager.stop(current.id);
    _requireEnabled();
    await _save(records);

    _errors.remove(current.id);
    _manager.diagnostics.clear(current.id);
    final obsolete = current.previous;
    if (obsolete != null && obsolete.digest != current.digest &&
        obsolete.digest != next.digest) {
      try { await _store.remove(obsolete); } catch (_) {}
    }
    if (enable && enabled) await _activate(next);
    _notify();
  });

  /// Restore the saved release and its declared configuration. Private
  /// storage and other external effects are not versioned or rolled back.
  Future<void> rollback(InstalledPlugin expected) => _lock.synchronized(() async {
    _requireEnabled();
    final current = _records.firstWhere((item) => item.id == expected.id);
    final previous = current.previous;
    if (!identical(current, expected) || previous == null) {
      throw StateError('没有可回滚版本');
    }
    await _store.verifiedSource(previous);
    await _manager.stop(current.id);
    _requireEnabled();
    final restored = InstalledPlugin(
      manifest: previous.manifest, digest: previous.digest, enabled: false,
      catalogSource: previous.catalogSource,
      values: previous.values, previous: current.snapshot(),
      grantedPermissions: current.grantedPermissions.intersection(previous.grantedPermissions),
      networkOrigins: PluginNetworkScope.intersect(current.networkOrigins, previous.networkOrigins),
    );
    await _save([for (final item in _records) item.id == current.id ? restored : item]);

    _errors.remove(current.id);
    _manager.diagnostics.clear(current.id);
    _notify();
  });

  Future<void> saveConfiguration(
    InstalledPlugin expected, Map<String, Object?> values,
  ) => _lock.synchronized(() async {
    _requireEnabled();
    final current = _records.firstWhere((item) => item.id == expected.id);
    if (!identical(current, expected)) throw StateError('插件配置已变化');
    final checked = PluginConfigField.resolve(
      current.manifest.configuration, values, strict: true,
    );
    await _save([
      for (final item in _records)
        item.id == current.id ? current.withValues(checked) : item,
    ]);
    if (enabled && _manager.hasHandler(current.id, 'event', 'config.changed')) {
      unawaited(_manager.request(current.id, 'event', 'config.changed', null)
          .then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    }
  });

  /// Trusted UI only. Revoke the old session before starting with new grants.
  Future<void> setGrantedPermissions(InstalledPlugin expected, Set<String> grants,
      {Set<String>? networkOrigins, bool replaceNetworkOrigins = false}) =>
      _lock.synchronized(() async {
    _requireEnabled();
    final current = _records.firstWhere((item) => item.id == expected.id);
    if (!identical(current, expected)) throw StateError('插件授权已变化');
    if (grants.contains('host.root') || !current.manifest.permissions.containsAll(grants)) {
      throw const PluginException('permission_denied');
    }
    final origins = replaceNetworkOrigins
        ? PluginNetworkScope.parse(networkOrigins?.toList()) : current.networkOrigins;
    if (setEquals(current.grantedPermissions, grants) &&
        setEquals(current.networkOrigins, origins)) return;
    await _manager.stop(current.id);
    _requireEnabled();

    final updated = current.withGrantedPermissions(grants, origins: origins, replaceOrigins: true);
    await _save([for (final item in _records) item.id == current.id ? updated : item]);

    if (updated.enabled && enabled) await _activate(updated);
  });

  Future<void> setPluginEnabled(String id, bool value) =>
      _lock.synchronized(() async {
    _requireEnabled();
    final record = _records.firstWhere((item) => item.id == id);
    if (value && record.manifest.requiresRetiredCapabilities) {
      throw StateError('此插件需要更新后才能启用');
    }
    if (!value) {
      // stop() revokes synchronously, even if runtime cleanup takes longer.
      try {
        await _manager.stop(id);
      } catch (_) {
        _errors[id] = '插件未正常结束，请重启应用。';
      }
    }
    final updated = record.withEnabled(value);
    await _save([
      for (final item in _records) item.id == id ? updated : item,
    ]);
    if (value) await _activate(updated);
  });

  Future<void> uninstall(String id) => _lock.synchronized(() async {
    _requireEnabled();
    final record = _records.firstWhere((item) => item.id == id);
    // A quarantined worker must not be silently replaced under the same ID.
    await _manager.stop(id);
    await _save(_records.where((item) => item.id != id).toList());
    _errors.remove(id);
    _manager.diagnostics.clear(id);
    try {
      await _endpoints.clear(id);
      await _capabilities.clearStorage(id);
      await _db.db.delete('settings',where:'substr(key,1,?)=? AND instr(key,?)>0',
        whereArgs:['plugins.source.v1.'.length,'plugins.source.v1.','/'+id+'/']);
      await _store.remove(record);
      if (record.previous != null) await _store.remove(record.previous!);
    } catch (_) {
      // No registry entry remains, so orphan bytes cannot be activated.
      _notice = '插件已卸载，但本地数据清理失败。';
    }
    _notify();
  });

  void _requireEndpointPermission(String id) {
    _requireEnabled();
    final plugin = _records.where((item) => item.id == id).firstOrNull;
    if (plugin == null ||
        !plugin.grantedPermissions.contains(endpointProbePermission)) {
      throw StateError('插件未获得端点探测权限');
    }
  }

  Future<List<SourceProfile>> endpointSources(String id) =>
      _lock.synchronized(() async {
        _requireEndpointPermission(id);
        return _endpoints.eligibleSources();
      });

  Future<List<EndpointGrant>> endpointGrants(String id) =>
      _lock.synchronized(() async {
        _requireEndpointPermission(id);
        return _endpoints.grants(id);
      });

  MusicAdapter? routedRead(SourceProfile source) => enabled ? _endpoints.routedRead(source) : null;
  void invalidateSourceRoute(String id) => _endpoints.invalidateSource(id);
  void beginSourceChange(String id) => _endpoints.beginSourceChange(id);
  void endSourceChange(String id) => _endpoints.endSourceChange(id);

  Future<void> grantEndpoint(
    String id, SourceProfile source, Uri endpoint, {bool allowRouting = false, bool replaceRouting = false}
  ) => _lock.synchronized(() async {
    _requireEndpointPermission(id);
    if (allowRouting && !_records.any((item) => item.id == id &&
        item.grantedPermissions.contains(endpointRoutePermission))) {
      throw const PluginException('permission_denied');
    }
    await _endpoints.grant(id, source, endpoint, allowRouting: allowRouting,
        replaceRouting: replaceRouting);
    if (replaceRouting && _manager.hasHandler(id, 'event', 'sources.config.changed')) {
      unawaited(_manager.request(id, 'event', 'sources.config.changed',
        {'sourceId': source.id}).then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    }
  });

  Future<void> revokeEndpoint(String id, EndpointGrant grant) =>
      _lock.synchronized(() async {
        _requireEndpointPermission(id);
        await _endpoints.revoke(id, grant);
      });

  Future<PluginPageModel> loadPage({
    required String pluginId,
    required String pageId,
    required Object session,
    PluginPageModel? previous,
    String? action,
    Object? value,
    Map<String, Object?> values = const {},
    bool Function()? isCurrent,
  }) async {
    _requireEnabled();
    final record = _records.firstWhere((item) => item.id == pluginId);
    if (!identical(uiSession(pluginId), session) ||
        !record.manifest.ui.pages.containsKey(pageId)) {
      throw const PluginException('page_unavailable');
    }
    if (action != null) {
      if (previous == null || !previous.acceptsAction(action,value)) {
        throw const PluginException('invalid_ui_action');
      }
      values = PluginConfigField.resolve(previous.fields, values, strict: true);
    } else if (previous != null || values.isNotEmpty || value!=null) {
      throw const PluginException('invalid_ui_action');
    }
    var expired=false;
    bool valid()=>!expired && enabled && identical(uiSession(pluginId),session) &&
        (isCurrent?.call()??true);
    try {
      final result=await _manager.request(pluginId,'provider','ui.page.$pageId',{
        'event':action==null?'open':'action',
        if(action!=null)'action':action,if(value!=null)'value':value,'values':values,
      },stillValid:valid,executionBudget:const Duration(seconds:5)).timeout(const Duration(seconds:10));
      if(!valid())throw const PluginException('cancelled');
      final model=PluginPageModel.parse(result);
      if(model.tree?.descendants.any((n)=>n.page!=null && !record.manifest.ui.pages.containsKey(n.page))==true){
        throw const PluginException('invalid_ui_action');
      }
      return model;
    } finally {expired=true;_notify();}
  }

  Future<Object?> runCommand(String id, String command) async {
    _requireEnabled();
    final record = _records.firstWhere((item) => item.id == id);
    if (!record.manifest.commands.containsKey(command) ||
        !hasCommand(id, command)) {
      throw StateError('插件命令不可用');
    }
    try {
      return await _manager.request(id, 'command', command, null);
    } finally {
      _notify();
    }
  }

  bool hasSubscribers(String name) => enabled && _manager.hasSubscribers(name);

  void emit(String name, [Object? payload]) {
    if (enabled) _manager.emit(name, payload);
  }

  /// Optional transforms only; the application owns point-specific semantics.
  /// With the global switch off, no guest invocation or allocation of a
  /// worker occurs and the original value is returned.
  Future<Object?> transform({
    required String name,
    required Object? value,
    required Object? context,
    required Iterable<String> orderedPluginIds,
    required bool Function(Object?) accepts,
    Duration budget = const Duration(milliseconds: 750),
  }) async {
    if (!enabled) return value;
    final generation = _generation;
    final result = await _manager.transform(
      name: name,
      value: value,
      context: context,
      orderedPluginIds: orderedPluginIds,
      accepts: accepts,
      budget: budget,
    );
    return enabled && generation == _generation ? result : value;
  }

  Future<Object?> invokeProvider({
    required String pluginId,
    required String name,
    required Object? payload,
    required bool Function(Object?) accepts,
  }) async {
    _requireEnabled();
    final generation = _generation;
    final result = await _manager.invokeProvider(
      pluginId: pluginId, name: name, payload: payload, accepts: accepts,
    );
    if (!enabled || generation != _generation) {
      throw const PluginException('cancelled');
    }
    return result;
  }

  Future<void> shutdown() => _shutdownTask ??= _shutdown();

  Future<void> _shutdown() async {
    _closed = true;
    _enabled = false;
    rootAccess.enable(false);
    librarySortStatus.dispose();
    uiInvalidations.dispose();
    prompts.dispose();
    _endpoints.clearRoutes();
    _manager.onStateChanged = null;
    _manager.onFault = null;
    onPluginSourceAdded = null;
    onPluginSourceEdited = null;
    _distribution.cancel();
    try {
      await _manager.shutdown();
      await resources.drain();
    } finally {
      // Finish pending registry operations before AppDb is closed.
      await _lock.synchronized(() async {});
    }
  }
}
