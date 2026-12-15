import 'dart:async';

import 'plugin_host.dart';
import 'plugin_runtime.dart';
import 'quickjs_runtime.dart';
import 'plugin_diagnostics.dart';
import 'plugin_event_contract.dart';
import 'plugin_extension_points.dart';

class _ScheduledTask {
  _ScheduledTask(this.id, this.delay, this.interval, this.payload);
  final String id;
  final Duration delay;
  final Duration? interval;
  final Object? payload;
  Timer? timer;
  bool running = false;
}

class _RunningPlugin {
  _RunningPlugin(this.session, this.runtime);
  final PluginSession session;
  final PluginRuntime runtime;
  bool ready = false;
  bool eventsReady = false;
  bool quarantined = false;
  bool faulted = false;
  final tasks = <String, _ScheduledTask>{};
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
    this.maxRunning = 32,
  }) : host = host ?? PluginHost() {
    if (maxQueued < 1 || maxRunning < 1 || startBudget <= Duration.zero ||
        dispatchBudget <= Duration.zero) {
      throw ArgumentError('Invalid plugin budgets');
    }
    _registerTasks();
  }

  final PluginHost host;
  final PluginWireCodec codec;
  final Duration startBudget, dispatchBudget;
  final int maxQueued, maxRunning;
  final _plugins = <String, _RunningPlugin>{};
  final diagnostics = PluginDiagnostics();
  void Function()? onStateChanged;
  void Function(String id, String code)? onFault;

  void _notifyState() {
    try { onStateChanged?.call(); } catch (_) {}
  }
  bool _closed = false;
  Future<void>? _shutdown;

  bool isRunning(String id) => sessionIdentity(id) != null;

  bool isQuarantined(String id) => _plugins[id]?.quarantined == true;
  bool get hasQuarantined => _plugins.values.any((slot) => slot.quarantined);

  /// Opaque identity of one active session, for revoking open UI surfaces.
  Object? sessionIdentity(String id) {
    final slot = _plugins[id];
    return slot != null && slot.ready && slot.session.active ? slot : null;
  }

  /// Trusted host access only. Never expose a session object to the bridge.
  PluginSession? activeSession(String id, Object identity) {
    final slot = _plugins[id];
    return identical(slot, identity) && slot != null && slot.ready && slot.session.active
        ? slot.session : null;
  }

  PluginSession? readySession(String id) {
    final slot=_plugins[id];
    return slot!=null && slot.eventsReady && slot.session.active ? slot.session : null;
  }

  PluginRegistrations? registrations(String id) {
    final slot = _plugins[id];
    return slot != null && slot.ready && slot.session.active
        ? slot.registrations : null;
  }

  bool idle(String id) => _plugins[id]?.queued == 0;

  bool hasHandler(String id, String kind, String name) =>
      registrations(id)?.contains(kind, name) ?? false;

  bool canUseSourceEditor(String id) {
    final slot = _plugins[id];
    return slot != null && slot.eventsReady && slot.session.active &&
        slot.session.permissions.contains('sources.configure');
  }

  bool canUseSourceProvider(String id, String handler) {
    final slot = _plugins[id];
    return slot != null && slot.eventsReady && slot.session.active &&
        slot.session.permissions.contains('sources.provide') &&
        hasHandler(id, 'provider', handler);
  }

  bool canUsePlayerComponent(String id, String handler, {bool requiresProvider = true}) {
    final slot = _plugins[id];
    return slot != null && slot.eventsReady && slot.session.active &&
        slot.session.permissions.contains('player.components') &&
        (!requiresProvider || hasHandler(id, 'provider', handler));
  }

  bool canUseExtension(String id, PluginExtensionPoint point) {
    final slot = _plugins[id];
    return slot != null && slot.eventsReady && slot.session.active &&
        slot.session.permissions.contains(point.permission) &&
        hasHandler(id, point.kind, point.pointName);
  }

  /// Non-critical extension invocation. Never queues behind other work.
  Future<Object?> invokeExtension(String id, PluginExtensionPoint point, Object? payload) async {
    final slot = _plugins[id];
    if (slot == null || slot.queued != 0 || !canUseExtension(id, point)) return null;
    try {
      final value = await request(id, point.kind, point.pointName, payload,
          executionBudget: point.budget);
      if (!identical(_plugins[id], slot) || !canUseExtension(id, point)) return null;
      if (value != null && !point.accepts(value)) {
        diagnostics.add(id, 'warn', 'extension_result_rejected');
        return null;
      }
      return value;
    } catch (_) {
      return null;
    }
  }

  /// Starts a bundled classic JS script through the real worker backend.
  /// Trusted installation code must validate the package and approved grants.
  Future<void> startScript({
    required String id,
    required String entry,
    String? verifiedSource,
    required Set<String> grantedPermissions,
    Set<String>? networkOrigins,
  }) => start(
    id: id,
    entry: entry,
    grantedPermissions: grantedPermissions,
    networkOrigins: networkOrigins,
    runtime: QuickJsRuntime(verifiedSource: verifiedSource),
  );

  /// The caller is trusted host code and has already verified the package,
  /// entry path and user grants. Ownership transfers once the slot is created.
  Future<void> start({
    required String id,
    required String entry,
    required Set<String> grantedPermissions,
    required PluginRuntime runtime,
    Set<String>? networkOrigins,
  }) async {
    if (_closed || hasQuarantined || _plugins.containsKey(id)) {
      throw const PluginException('plugin_unavailable');
    }
    // Installed packages do not consume runtime slots. This is the previous
    // active-instance ceiling, not an installation or business restriction.
    if (_plugins.length >= maxRunning) throw const PluginException('runtime_capacity');
    final session = host.open(id, grantedPermissions, networkOrigins: networkOrigins);
    final slot = _RunningPlugin(session, runtime);
    _plugins[id] = slot;
    if (runtime is PluginRuntimeHealth) {
      (runtime as PluginRuntimeHealth).onFatal = (code) => _fault(slot, code);
    }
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
    bool Function()? stillValid,
  }) {
    final slot = _plugins[id];
    if (_closed || slot == null || !slot.ready || !slot.session.active) {
      return Future<Object?>.error(const PluginException('plugin_unavailable'));
    }
    if (kind == 'event') {
      final permission = pluginEvents[name];
      if (!pluginEvents.containsKey(name) ||
          (permission != null && !slot.session.permissions.contains(permission))) {
        return Future<Object?>.value(null);
      }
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
      if (!slot.session.active || (stillValid != null && !stillValid())) {
        throw const PluginException('cancelled');
      }
      try {
        final budget = executionBudget != null && executionBudget < dispatchBudget
            ? executionBudget : dispatchBudget;
        final reply = await slot.runtime.dispatch(message).timeout(budget);
        if (!slot.session.active) throw const PluginException('cancelled');
        return codec.decode(reply);
      } on TimeoutException {
        diagnostics.add(id, 'error', 'dispatch_timeout');
        // Revoke immediately; close must actually interrupt the engine.
        _fault(slot, 'dispatch_timeout');
        throw const PluginException('timeout');
      } on PluginException catch (error) {
        diagnostics.add(id, 'error', error.code);
        if (error.code == 'runtime_failed' || error.code == 'runtime_timeout' ||
            error.code == 'runtime_unsupported_platform') {
          _fault(slot, error.code);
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
  void enableEvents(String id) {
    final slot = _plugins[id];
    if (slot == null || !slot.ready || !slot.session.active) {
      throw const PluginException('plugin_unavailable');
    }
    slot.eventsReady = true;
  }

  bool _subscribed(_RunningPlugin slot, String name) {
    if (!broadcastPluginEvents.contains(name) || !slot.eventsReady ||
        !slot.ready || !slot.session.active ||
        !(slot.registrations?.events.contains(name) ?? false)) return false;
    final permission = pluginEvents[name];
    return permission == null || slot.session.permissions.contains(permission);
  }

  bool hasSubscribers(String name) =>
      !_closed && _plugins.values.any((slot) => _subscribed(slot, name));

  void emit(String name, [Object? payload]) {
    if (_closed) return;
    for (final slot in _plugins.values.toList()) {
      if (!_subscribed(slot, name)) continue;
      unawaited(request(slot.session.id, 'event', name, payload).then<void>(
        (_) {}, onError: (Object _, StackTrace __) {},
      ));
    }
  }

  _RunningPlugin _taskOwner(PluginCall call) {
    call.checkActive();
    final slot = _plugins[call.session.id];
    if (slot == null || !identical(slot.session, call.session) ||
        !slot.ready || !(slot.registrations?.events.contains('task.fired') ?? false)) {
      throw const PluginException('task_handler_required');
    }
    return slot;
  }

  String _taskId(Object? raw) {
    if (raw is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,96}$').hasMatch(raw)) {
      throw const PluginException('invalid_argument');
    }
    return raw;
  }

  Duration _taskDuration(Object? raw, int min) {
    if (raw is! int || raw < min || raw > 604800000) {
      throw const PluginException('invalid_argument');
    }
    return Duration(milliseconds: raw);
  }

  void _registerTasks() {
    host.register('tasks.schedule', (call, args) async {
      final slot = _taskOwner(call);
      final id = _taskId(args['id']);
      final delay = _taskDuration(args['delayMs'], 50);
      final interval = args['intervalMs'] == null ? null :
          _taskDuration(args['intervalMs'], 1000);
      final payload = args['payload'];
      // Bound retained payload independently from the general wire limit.
      const taskCodec = PluginWireCodec(maxBytes: 16384, maxDepth: 16, maxNodes: 2048);
      taskCodec.encode(payload);
      if (slot.tasks.containsKey(id)) {
        throw const PluginException('task_exists');
      }
      if (slot.tasks.length >= 16) throw const PluginException('task_limit');
      final task = _ScheduledTask(id, delay, interval, payload);
      slot.tasks[id] = task;
      _arm(slot, task, delay);
      return true;
    }, permission: 'tasks.schedule');
    host.register('tasks.cancel', (call, args) async {
      final slot = _taskOwner(call);
      final task = slot.tasks.remove(_taskId(args['id']));
      task?.timer?.cancel();
      return task != null;
    }, permission: 'tasks.schedule');
    host.register('tasks.list', (call, args) async {
      final slot = _taskOwner(call);
      return [
        for (final task in slot.tasks.values) {
          'id': task.id, 'delayMs': task.delay.inMilliseconds,
          'intervalMs': task.interval?.inMilliseconds, 'running': task.running,
        },
      ];
    }, permission: 'tasks.schedule');
  }

  bool _taskValid(_RunningPlugin slot, _ScheduledTask task) =>
      !_closed && slot.ready && slot.session.active &&
      identical(_plugins[slot.session.id], slot) &&
      identical(slot.tasks[task.id], task);

  void _arm(_RunningPlugin slot, _ScheduledTask task, Duration delay) {
    if (!_taskValid(slot, task)) return;
    task.timer = Timer(delay, () => unawaited(_fire(slot, task)));
  }

  Future<void> _fire(_RunningPlugin slot, _ScheduledTask task) async {
    if (!_taskValid(slot, task)) return;
    task.timer = null;
    task.running = true;
    try {
      await request(slot.session.id, 'event', 'task.fired', {
        'id': task.id, 'payload': task.payload,
      }, stillValid: () => _taskValid(slot, task));
    } catch (_) {
      if (_taskValid(slot, task)) {
        diagnostics.add(slot.session.id, 'warn', 'task_delivery_failed');
      }
    } finally {
      task.running = false;
      if (_taskValid(slot, task)) {
        final interval = task.interval;
        if (interval == null) {
          slot.tasks.remove(task.id);
        } else {
          // Fixed delay after completion, not fixed-rate catch-up.
          _arm(slot, task, interval);
        }
      }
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

  void _fault(_RunningPlugin slot, String code) {
    if (slot.faulted || !slot.session.active ||
        !identical(_plugins[slot.session.id], slot)) return;
    slot.faulted = true;
    final id = slot.session.id;
    diagnostics.add(id, 'error', code);
    // Revoke synchronously before notifying observers or waiting for cleanup.
    final stopped = stop(id);
    try { onFault?.call(id, code); } catch (_) {}
    unawaited(stopped.catchError((Object _) {}));
  }

  Future<void> stop(String id) {
    final slot = _plugins[id];
    if (slot == null) return Future<void>.value();
    if (slot.stopping != null) return slot.stopping!;
    slot.ready = false;
    slot.eventsReady = false;
    for (final task in slot.tasks.values) { task.timer?.cancel(); }
    slot.tasks.clear();
    host.revoke(slot.session);
    final task = Future<void>.microtask(() async {
      // A close failure leaves a revoked slot quarantined, not reusable.
      try {
        await slot.runtime.close();
      } catch (_) {
        slot.quarantined = true;
        diagnostics.add(id, 'error', 'runtime_close_failed');
        _notifyState();
        rethrow;
      } finally {
        await slot.tail;
        await host.drain(slot.session);
      }
      if (identical(_plugins[id], slot)) _plugins.remove(id);
      diagnostics.add(id, 'info', 'stopped');
      _notifyState();
    });
    slot.stopping = task;
    _notifyState();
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
