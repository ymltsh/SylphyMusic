import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:synchronized/synchronized.dart';

import '../data/app_db.dart';
import '../core/models.dart';
import '../services/sources.dart';
import 'plugin_manager.dart';
import 'plugin_capabilities.dart';
import 'plugin_store.dart';
import 'plugin_endpoints.dart';

/// The global switch is an execution gate, separate from each approved
/// plugin's saved preference. No package discovery or engine startup when off.
class PluginService extends ChangeNotifier {
  PluginService(this._db, Directory root, this._manager, AuthVault vault)
      : _store = PluginStore(root),
        _capabilities = PluginCapabilities(_db),
        _endpoints = PluginEndpoints(_db, vault) {
    _capabilities.register(_manager.host);
    _endpoints.register(_manager.host);
  }

  static const _globalKey = 'plugins.enabled.v1';
  static const _registryKey = 'plugins.registry.v1';
  static const _activationKey = 'plugins.activating.v1';
  final AppDb _db;
  final PluginStore _store;
  final PluginManager _manager;
  final PluginCapabilities _capabilities;
  final PluginEndpoints _endpoints;
  final _lock = Lock();
  final _errors = <String, String>{};
  List<InstalledPlugin> _records = [];
  bool _enabled = false;
  bool _ready = false;
  bool _closed = false;
  String? _notice;

  bool get enabled => _enabled && !_closed;
  bool get ready => _ready;
  String? get notice => _notice;
  List<InstalledPlugin> get installed => List.unmodifiable(_records);
  bool running(String id) => enabled && _manager.isRunning(id);
  String? failure(String id) => _errors[id];

  void _notify() {
    if (!_closed) notifyListeners();
  }

  void _requireEnabled() {
    if (!enabled) throw StateError('插件系统未启用');
  }

  Future<void> startup() async {
    try {
      await _lock.synchronized(() async {
        if (_closed) return;
        if (await _db.setting(_globalKey) != 'true' || _closed) return;
        if (await _db.setting(_activationKey) == 'true') {
          // A previous process stopped during activation. Fail closed.
          await _db.setSetting(_globalKey, 'false');
          await _db.setSetting(_activationKey, 'false');
          _notice = '上次插件启动未正常结束，插件系统已关闭。';
          return;
        }
        final records = _store.decode(await _db.setting(_registryKey));
        if (_closed) return;
        _records = records;
        _enabled = true;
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
    if (_closed || !_ready) return;
    if (!value) {
      // Revoke access before waiting for a queued settings write.
      _enabled = false;
      _notify();
      final stopped = _manager.stopAll().then<bool>(
        (_) => true,
        onError: (Object _, StackTrace __) => false,
      );
      await _lock.synchronized(() async {
        if (_closed) return;
        await _db.setSetting(_globalKey, 'false');
        final clean = await stopped;
        _records = [];
        _errors.clear();
        _notice = clean ? null : '部分插件未正常结束，请重启应用。';
        _notify();
      });
      return;
    }
    await _lock.synchronized(() async {
      if (_closed || _enabled) return;
      final records = _store.decode(await _db.setting(_registryKey));
      await _db.setSetting(_globalKey, 'true');
      if (_closed) return;
      _records = records;
      _notice = null;
      _enabled = true;
      _notify();
    });
    if (enabled) unawaited(_activateEnabled());
  }

  Future<void> _save(List<InstalledPlugin> records) async {
    await _db.setSetting(_registryKey, _store.encode(records));
    _records = records;
    _notify();
  }

  Future<void> _activateEnabled() async {
    try {
      // Each activation has a separate lock acquisition so disabling the
      // feature doesn't have to wait for the whole saved plugin list.
      for (final record in List<InstalledPlugin>.of(_records)) {
        if (!enabled) break;
        await _lock.synchronized(() async {
          if (!enabled) return;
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

  Future<void> _activate(InstalledPlugin plugin) async {
    if (!enabled || _manager.isRunning(plugin.id)) return;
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
        grantedPermissions: plugin.manifest.permissions,
      );
      if (!enabled) {
        await _manager.stop(plugin.id);
        return;
      }
      await _manager.request(plugin.id, 'event', 'app.started', null);
    } catch (_) {
      _errors[plugin.id] = '启动失败，插件已停止。';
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
      if (marker) await _db.setSetting(_activationKey, 'false');
      _notify();
    }
  }

  /// The UI must show the exact parsed manifest and obtain user confirmation.
  /// Installation never executes a script and never silently replaces one.
  Future<void> install(PluginPackage package) => _lock.synchronized(() async {
    _requireEnabled();
    if (_records.any((item) => item.id == package.manifest.id)) {
      throw StateError('已安装同 ID 插件，请先卸载旧版本');
    }
    final record = InstalledPlugin(
      manifest: package.manifest,
      digest: package.digest,
      enabled: false,
    );
    final next = [..._records, record];
    _store.encode(next);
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
  });

  Future<void> setPluginEnabled(String id, bool value) =>
      _lock.synchronized(() async {
    _requireEnabled();
    final record = _records.firstWhere((item) => item.id == id);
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
    try {
      await _endpoints.clear(id);
      await _capabilities.clearStorage(id);
      await _store.remove(record);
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
        !plugin.manifest.permissions.contains(endpointProbePermission)) {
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

  Future<void> grantEndpoint(
    String id, SourceProfile source, Uri endpoint,
  ) => _lock.synchronized(() async {
    _requireEndpointPermission(id);
    await _endpoints.grant(id, source, endpoint);
  });

  Future<void> revokeEndpoint(String id, EndpointGrant grant) =>
      _lock.synchronized(() async {
        _requireEndpointPermission(id);
        await _endpoints.revoke(id, grant);
      });

  Future<Object?> runCommand(String id, String command) async {
    _requireEnabled();
    final record = _records.firstWhere((item) => item.id == id);
    if (!record.manifest.commands.containsKey(command) || !running(id)) {
      throw StateError('插件命令不可用');
    }
    try {
      return await _manager.request(id, 'command', command, null);
    } finally {
      _notify();
    }
  }

  void emit(String name) {
    if (enabled) _manager.emit(name);
  }

  Future<void> shutdown() async {
    if (_closed) return;
    _closed = true;
    _enabled = false;
    try {
      await _manager.shutdown();
    } finally {
      // Finish pending registry operations before AppDb is closed.
      await _lock.synchronized(() async {});
    }
  }
}
