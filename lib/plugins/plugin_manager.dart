import 'dart:async';

import 'plugin_host.dart';
import 'plugin_runtime.dart';
import 'quickjs_runtime.dart';
import 'plugin_diagnostics.dart';

class _RunningPlugin {
  _RunningPlugin(this.session, this.runtime);
  final PluginSession session;
  final PluginRuntime runtime;
  bool ready = false;
  PluginRegistrations? registrations;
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
  final diagnostics = PluginDiagnostics();
  bool _closed = false;
  Future<void>? _shutdown;

  bool isRunning(String id) => _plugins[id]?.ready == true;

  /// Opaque identity of one active session, for revoking open UI surfaces.
  Object? sessionIdentity(String id) {
    final slot = _plugins[id];
    return slot != null && slot.ready && slot.session.active ? slot : null;
  }

  PluginRegistrations? registrations(String id) {
    final slot = _plugins[id];
    return slot != null && slot.ready && slot.session.active
        ? slot.registrations : null;
  }

  bool hasHandler(String id, String kind, String name) =>
      registrations(id)?.contains(kind, name) ?? false;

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
      if (runtime is PluginRuntimeInventory) {
        final inventory = runtime as PluginRuntimeInventory;
        slot.registrations = PluginRegistrations.parse(
          codec.decode(inventory.registrationJson),
        );
      }
      slot.ready = true;
      diagnostics.add(id, 'info', 'activated');
    } catch (_) {
      diagnostics.add(id, 'error', 'activation_failed');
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
    Object? payload, {
    Duration? executionBudget,
  }) {
    final slot = _plugins[id];
    if (_closed || slot == null || !slot.ready || !slot.session.active) {
      return Future<Object?>.error(const PluginException('plugin_unavailable'));
    }
    if (slot.registrations != null &&
        !slot.registrations!.contains(kind, name)) {
      return kind == 'event'
          ? Future<Object?>.value(null)
          : Future<Object?>.error(const PluginException('handler_not_found'));
    }
    if (executionBudget != null && executionBudget <= Duration.zero) {
      return Future<Object?>.error(const PluginException('timeout'));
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
        final budget = executionBudget != null && executionBudget < dispatchBudget
            ? executionBudget : dispatchBudget;
        final reply = await slot.runtime.dispatch(message).timeout(budget);
        if (!slot.session.active) throw const PluginException('cancelled');
        return codec.decode(reply);
      } on TimeoutException {
        diagnostics.add(id, 'error', 'dispatch_timeout');
        // Revoke immediately; close must actually interrupt the engine.
        unawaited(stop(id).catchError((Object _) {}));
        throw const PluginException('timeout');
      } on PluginException catch (error) {
        diagnostics.add(id, 'error', error.code);
        if (error.code == 'runtime_failed' || error.code == 'runtime_timeout' ||
            error.code == 'runtime_unsupported_platform') {
          unawaited(stop(id).catchError((Object _) {}));
        }
        rethrow;
      } catch (_) {
        diagnostics.add(id, 'error', 'dispatch_failed');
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
      if (!isRunning(id) || !hasHandler(id, 'event', name)) continue;
      unawaited(request(id, 'event', name, payload).then<void>(
        (_) {},
        onError: (Object _, StackTrace __) {},
      ));
    }
  }

  /// Optional transform hook, invoked only by trusted app code. Caller
  /// supplies a stable ordered selection and a domain-specific validator.
  /// No queue waiting: busy or absent handlers are skipped. Null means pass.
  /// Failure, invalid output or exhausted budget preserves the last accepted
  /// value; this is NOT a mandatory policy/authorization hook.
  Future<Object?> transform({
    required String name,
    required Object? value,
    required Object? context,
    required Iterable<String> orderedPluginIds,
    required bool Function(Object?) accepts,
    Duration budget = const Duration(milliseconds: 750),
  }) async {
    if (_closed || budget <= Duration.zero || _plugins.isEmpty) return value;
    final watch = Stopwatch()..start();
    var current = value;
    for (final id in orderedPluginIds.toSet()) {
      final remaining = budget - watch.elapsed;
      if (_closed || remaining <= Duration.zero) break;
      final slot = _plugins[id];
      if (slot == null || slot.queued != 0 || !hasHandler(id, 'hook', name)) {
        continue;
      }
      try {
        final output = await request(id, 'hook', name, {
          'value': current,
          'context': context,
        }, executionBudget: remaining);
        if (watch.elapsed <= budget && slot.session.active &&
            identical(_plugins[id], slot) && output != null) {
          if (accepts(output)) {
            current = output;
          } else {
            diagnostics.add(id, 'warn', 'hook_result_rejected');
          }
        }
      } catch (_) {
        // Optional enhancements may fail without changing the native result.
      }
    }
    return current;
  }

  /// Explicit provider selection. Unlike an optional transform, missing,
  /// invalid or failed output is an error, never a fabricated native result.
  Future<Object?> invokeProvider({
    required String pluginId,
    required String name,
    required Object? payload,
    required bool Function(Object?) accepts,
  }) async {
    if (!hasHandler(pluginId, 'provider', name)) {
      throw const PluginException('provider_unavailable');
    }
    final slot = _plugins[pluginId]!;
    final result = await request(pluginId, 'provider', name, payload);
    if (!slot.session.active || !identical(_plugins[pluginId], slot)) {
      throw const PluginException('cancelled');
    }
    if (!accepts(result)) {
      diagnostics.add(pluginId, 'warn', 'provider_result_rejected');
      throw const PluginException('invalid_provider_result');
    }
    return result;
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
      } catch (_) {
        diagnostics.add(id, 'error', 'runtime_close_failed');
        rethrow;
      } finally {
        await slot.tail;
        await host.drain(slot.session);
      }
      if (identical(_plugins[id], slot)) _plugins.remove(id);
      diagnostics.add(id, 'info', 'stopped');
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
