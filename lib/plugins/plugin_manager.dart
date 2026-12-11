import 'dart:async';

import 'plugin_host.dart';
import 'plugin_runtime.dart';
import 'quickjs_runtime.dart';

class _RunningPlugin {
  _RunningPlugin(this.session, this.runtime);
  final PluginSession session;
  final PluginRuntime runtime;
  bool ready = false;
  int queued = 0;
  Future<void> tail = Future<void>.value();
  Future<void>? stopping;
}

/// Manages trusted runtime instances; package discovery and engine creation
/// are separate. An empty manager has no timers, I/O or native dependencies.
class PluginManager {
  PluginManager({
    PluginHost? host,
    this.codec = const PluginWireCodec(),
    this.startBudget = const Duration(seconds: 5),
    this.dispatchBudget = const Duration(seconds: 30),
    this.maxQueued = 32,
  }) : host = host ?? PluginHost() {
    if (maxQueued < 1 || startBudget <= Duration.zero ||
        dispatchBudget <= Duration.zero) {
      throw ArgumentError('Invalid plugin budgets');
    }
  }

  final PluginHost host;
  final PluginWireCodec codec;
  final Duration startBudget, dispatchBudget;
  final int maxQueued;
  final _plugins = <String, _RunningPlugin>{};
  bool _closed = false;
  Future<void>? _shutdown;

  bool isRunning(String id) => _plugins[id]?.ready == true;

  /// Starts a bundled classic JS script through the real worker backend.
  /// Trusted installation code must validate the package and approved grants.
  Future<void> startScript({
    required String id,
    required String entry,
    String? verifiedSource,
    required Set<String> grantedPermissions,
  }) => start(
    id: id,
    entry: entry,
    grantedPermissions: grantedPermissions,
    runtime: QuickJsRuntime(verifiedSource: verifiedSource),
  );

  /// The caller is trusted host code and has already verified the package,
  /// entry path and user grants. Ownership transfers once the slot is created.
  Future<void> start({
    required String id,
    required String entry,
    required Set<String> grantedPermissions,
    required PluginRuntime runtime,
  }) async {
    if (_closed || _plugins.containsKey(id)) {
      throw const PluginException('plugin_unavailable');
    }
    final session = host.open(id, grantedPermissions);
    final slot = _RunningPlugin(session, runtime);
    _plugins[id] = slot;
    final bridge = PluginWireBridge(host, session, codec);
    try {
      await Future<void>.sync(
        () => runtime.start(entry: entry, callHost: bridge.call),
      ).timeout(startBudget);
      if (!session.active) throw const PluginException('cancelled');
      slot.ready = true;
    } catch (_) {
      if (identical(_plugins[id], slot)) await stop(id);
      throw const PluginException('activation_failed');
    }
  }

  /// A bounded per-plugin mailbox keeps guest callbacks serial, while
  /// different plugins run independently. Hooks/commands may use request;
  /// their ordering and failure policies belong to the extension registry.
  Future<Object?> request(
    String id,
    String kind,
    String name,
    Object? payload,
  ) {
    final slot = _plugins[id];
    if (_closed || slot == null || !slot.ready || !slot.session.active) {
      return Future<Object?>.error(const PluginException('plugin_unavailable'));
    }
    if (slot.queued >= maxQueued) {
      return Future<Object?>.error(const PluginException('busy'));
    }
    late final String message;
    try {
      message = codec.encode({'kind': kind, 'name': name, 'payload': payload});
    } catch (error, stack) {
      return Future<Object?>.error(error, stack);
    }
    slot.queued++;
    final result = slot.tail.then<Object?>((_) async {
      if (!slot.session.active) throw const PluginException('cancelled');
      try {
        final reply = await slot.runtime.dispatch(message).timeout(dispatchBudget);
        if (!slot.session.active) throw const PluginException('cancelled');
        return codec.decode(reply);
      } on TimeoutException {
        // Revoke immediately; close must actually interrupt the engine.
        unawaited(stop(id).catchError((Object _) {}));
        throw const PluginException('timeout');
      } on PluginException catch (error) {
        if (error.code == 'runtime_failed' || error.code == 'runtime_timeout' ||
            error.code == 'runtime_unsupported_platform') {
          unawaited(stop(id).catchError((Object _) {}));
        }
        rethrow;
      } catch (_) {
        throw const PluginException('dispatch_failed');
      }
    });
    slot.tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result.whenComplete(() {
      slot.queued--;
    });
  }

  /// Best-effort notifications do not block app operations. A full mailbox
  /// drops new notifications; callers needing a result use request instead.
  void emit(String name, [Object? payload]) {
    for (final id in _plugins.keys.toList()) {
      if (!isRunning(id)) continue;
      unawaited(request(id, 'event', name, payload).then<void>(
        (_) {},
        onError: (Object _, StackTrace __) {},
      ));
    }
  }

  Future<void> stop(String id) {
    final slot = _plugins[id];
    if (slot == null) return Future<void>.value();
    if (slot.stopping != null) return slot.stopping!;
    slot.ready = false;
    host.revoke(slot.session);
    final task = Future<void>.microtask(() async {
      // A close failure leaves a revoked slot quarantined, not reusable.
      try {
        await slot.runtime.close();
      } finally {
        await slot.tail;
        await host.drain(slot.session);
      }
      if (identical(_plugins[id], slot)) _plugins.remove(id);
    });
    slot.stopping = task;
    return task;
  }

  Future<void> stopAll() => Future.wait<void>(
    _plugins.keys.toList().map(stop),
  ).then<void>((_) {});

  Future<void> shutdown() {
    if (_shutdown != null) return _shutdown!;
    _closed = true;
    host.close();
    return _shutdown = Future.wait<void>(
      _plugins.keys.toList().map(stop),
    ).then<void>((_) {});
  }
}
