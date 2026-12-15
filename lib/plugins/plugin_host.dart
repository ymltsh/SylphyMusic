import 'dart:async';

/// Experimental host contract. The runtime must never expose host/session
/// objects or registration methods to guest code.
typedef JsonObject = Map<String, Object?>;
typedef PluginHandler = Future<Object?> Function(
  PluginCall call,
  JsonObject arguments,
);

class PluginException implements Exception {
  const PluginException(this.code);
  final String code;
  @override
  String toString() => 'PluginException($code)';
}

class PluginSession {
  PluginSession._(this.id, Set<String> permissions, Set<String>? origins)
    : permissions = Set.unmodifiable(permissions),
      networkOrigins = origins == null ? null : Set.unmodifiable(origins);
  final String id;
  final Set<String> permissions;
  final Set<String>? networkOrigins;
  bool _active = true;
  bool get active => _active;
  final _revokeHandlers = <void Function()>{};

  /// Host-only ownership hook for resources that outlive a single API call.
  void Function() onRevoke(void Function() handler) {
    if (!_active) {
      handler();
      return () {};
    }
    _revokeHandlers.add(handler);
    return () { _revokeHandlers.remove(handler); };
  }
}

class PluginCall {
  PluginCall._(this.session);
  final PluginSession session;
  bool _cancelled = false;
  final _cancelHandlers = <void Function()>{};
  final _cancellation = Completer<void>();

  /// Host-only cancellation hook. The returned function unregisters it.
  void Function() onCancel(void Function() handler) {
    if (cancelled) {
      handler();
      return () {};
    }
    _cancelHandlers.add(handler);
    return () { _cancelHandlers.remove(handler); };
  }

  void _cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _cancellation.complete();
    final handlers = _cancelHandlers.toList();
    _cancelHandlers.clear();
    for (final handler in handlers) {
      try { handler(); } catch (_) {}
    }
  }

  bool get cancelled => _cancelled || !session.active;
  void checkActive() {
    if (cancelled) throw const PluginException('cancelled');
  }
}

class _Method {
  const _Method(this.permission, this.handler, this.timeout);
  final String? permission;
  final PluginHandler handler;
  final Duration timeout;
}

/// Host-side permission dispatch; not a JS sandbox.
class PluginHost {
  PluginHost({this.maxConcurrentCalls = 8}) {
    if (maxConcurrentCalls < 1) throw ArgumentError.value(maxConcurrentCalls);
  }
  final int maxConcurrentCalls;

  bool Function(PluginSession)? rootAccess;
  bool _allows(PluginSession session, String? permission) =>
      permission == 'host.root'
          ? rootAccess?.call(session) == true
          : permission == null || session.permissions.contains(permission);

  /// Only methods visible to this active, host-issued session are advertised.
  List<String> availableMethods(PluginSession session) {
    if (_closed || !identical(_sessions[session.id], session)) {
      throw const PluginException('inactive_session');
    }
    return [
      for (final entry in _methods.entries)
        if (_allows(session, entry.value.permission)) entry.key,
    ]..sort();
  }
  final _methods = <String, _Method>{};
  final _sessions = <String, PluginSession>{};
  final _calls = <PluginSession, Set<PluginCall>>{};
  final _running = <PluginCall, Future<void>>{};
  bool _closed = false;

  void register(
    String name,
    PluginHandler handler, {
    String? permission,
    Duration timeout = const Duration(seconds: 5),
  }) {
    if (_closed || name.isEmpty || _methods.containsKey(name) ||
        timeout <= Duration.zero) {
      throw StateError('Invalid or duplicate host method');
    }
    _methods[name] = _Method(permission, handler, timeout);
  }

  /// Only trusted host code supplies user-approved permissions.
  PluginSession open(String id, Set<String> grantedPermissions, {Set<String>? networkOrigins}) {
    if (_closed || id.isEmpty || _sessions.containsKey(id) ||
        _calls.keys.any((session) => session.id == id)) {
      throw StateError('Invalid, duplicate or draining plugin session');
    }
    final session = PluginSession._(id, grantedPermissions, networkOrigins);
    _sessions[id] = session;
    return session;
  }

  void revoke(PluginSession session) {
    if (!identical(_sessions[session.id], session)) return;
    session._active = false;
    _sessions.remove(session.id);
    final handlers = session._revokeHandlers.toList();
    session._revokeHandlers.clear();
    for (final handler in handlers) {
      try { handler(); } catch (_) {}
    }
    for (final call in _calls[session] ?? const <PluginCall>{}) {
      call._cancel();
    }
  }

  Future<Object?> invoke(
    PluginSession session,
    String method,
    JsonObject arguments,
  ) async {
    if (_closed || !identical(_sessions[session.id], session)) {
      throw const PluginException('inactive_session');
    }
    final entry = _methods[method];
    if (entry == null) throw const PluginException('unknown_method');
    if (!_allows(session, entry.permission)) {
      throw const PluginException('permission_denied');
    }
    final pending = _calls.putIfAbsent(session, () => <PluginCall>{});
    if (pending.length >= maxConcurrentCalls) {
      throw const PluginException('busy');
    }
    final call = PluginCall._(session);
    pending.add(call);
    // Charge unfinished work even if the caller timed out.
    // Register real work before entering the handler, even if it synchronously
    // triggers a lifecycle transition. A revoked queued call never starts.
    final work = Future<Object?>.microtask(() {
      call.checkActive();
      // Keep nested public API calls out of the Root hook chain. A guest
      // waiting on the bridge cannot service a new synchronous request.
      return runZoned(() => entry.handler(call, arguments), zoneValues: {PluginCall: true});
    });
    void release() {
      call._cancelHandlers.clear();
      pending.remove(call);
      if (pending.isEmpty) _calls.remove(session);
    }
    final completion = work.then<void>((_) {
      release();
    }, onError: (Object _, StackTrace __) {
      release();
    });
    _running[call] = completion;
    unawaited(completion.then<void>((_) {
      _running.remove(call);
    }));
    try {
      final value = await Future.any<Object?>([
        work,
        call._cancellation.future.then<Object?>((_) {
          throw const PluginException('cancelled');
        }),
      ]).timeout(entry.timeout);
      call.checkActive();
      return value;
    } on TimeoutException {
      call._cancel();
      throw const PluginException('timeout');
    } on PluginException {
      rethrow;
    } catch (_) {
      // Do not propagate private host exception details across the bridge.
      throw const PluginException('handler_failed');
    }
  }

  /// After revocation, wait for real host work to settle before disposing
  /// dependencies. Handlers must implement cooperative cancellation.
  Future<void> drain(PluginSession session) async {
    await Future.wait<void>([
      for (final entry in _running.entries)
        if (identical(entry.key.session, session)) entry.value,
    ]);
  }

  void close() {
    _closed = true;
    for (final session in _sessions.values.toList()) {
      revoke(session);
    }
    _methods.clear();
  }
}
