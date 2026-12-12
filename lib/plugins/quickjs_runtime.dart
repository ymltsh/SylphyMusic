import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'plugin_host.dart';
import 'plugin_runtime.dart';

const _maxEntryBytes = 1024 * 1024;
const _maxInputBytes = 4 * 1024 * 1024;
const _maxResultBytes = 1024 * 1024;

/// A bundled classic script runs in a private QuickJS context on a worker
/// isolate. No Flutter/native objects or operating-system modules are exposed.
/// Native engine faults are NOT isolated from the application process.
class QuickJsRuntime implements PluginRuntime, PluginRuntimeInventory, PluginRuntimeHealth {
  QuickJsRuntime({String? verifiedSource}) : _verifiedSource = verifiedSource;
  final String? _verifiedSource;
  String? _registrationJson;

  @override
  String get registrationJson => _registrationJson ??
      (throw const PluginException('runtime_unavailable'));
  ReceivePort? _port;
  SendPort? _commands;
  Future<String> Function(String)? _callHost;
  final _ready = Completer<void>();
  final _exit = Completer<void>();
  Completer<String>? _reply;
  bool _started = false;
  bool _active = false;
  bool _closing = false;
  bool _fatalReported = false;
  @override
  void Function(String code)? onFatal;
  Future<void>? _closingTask;

  @override
  Future<void> start({
    required String entry,
    required Future<String> Function(String message) callHost,
  }) async {
    if (_started || _closing) {
      throw const PluginException('runtime_unavailable');
    }
    _started = true;
    // The trusted installer will supply the verified entry file. Read with a
    // hard size cap even if the file is replaced during the read.
    final String source;
    final approved = _verifiedSource;
    if (approved != null) {
      if (utf8.encode(approved).length > _maxEntryBytes) {
        throw const PluginException('entry_too_large');
      }
      source = approved;
    } else {
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in File(entry).openRead()) {
        if (_closing) throw const PluginException('cancelled');
        if (bytes.length + chunk.length > _maxEntryBytes) {
          throw const PluginException('entry_too_large');
        }
        bytes.add(chunk);
      }
      source = utf8.decode(bytes.takeBytes());
    }
    if (_closing) throw const PluginException('cancelled');
    final port = ReceivePort();
    _port = port;
    _callHost = callHost;
    // A failure can arrive before Isolate.spawn returns.
    unawaited(_ready.future.then<void>((_) {}, onError: (Object _) {}));
    port.listen(_receive);
    try {
      await Isolate.spawn<List<Object?>>(
        _runQuickJsWorker,
        [port.sendPort, source],
        onExit: port.sendPort,
        onError: port.sendPort,
        errorsAreFatal: true,
      );
    } catch (_) {
      _finish();
      throw const PluginException('runtime_failed');
    }
    await _ready.future;
  }

  void _fail(String code) {
    _active = false;
    if (!_ready.isCompleted) {
      _ready.completeError(PluginException(code));
    }
    final reply = _reply;
    _reply = null;
    if (reply != null) reply.completeError(PluginException(code));
    if (!_closing && !_fatalReported) {
      _fatalReported = true;
      onFatal?.call(code);
    }
  }

  void _finish() {
    _fail(_closing ? 'cancelled' : 'runtime_failed');
    _port?.close();
    _commands = null;
    _callHost = null;
    if (!_exit.isCompleted) _exit.complete();
  }

  void _receive(Object? message) {
    if (message == null) {
      _finish();
      return;
    }
    if (message is! List || message.isEmpty) {
      _fail('runtime_failed');
      return;
    }
    switch (message[0]) {
      case 'port':
        _commands = message[1] as SendPort;
        if (_closing) _commands?.send(['close']);
      case 'ready':
        if (_closing) {
          _fail('cancelled');
        } else if (!_ready.isCompleted) {
          if (message.length != 2 || message[1] is! String) {
            _fail('invalid_registration');
            break;
          }
          _registrationJson = message[1] as String;
          _active = true;
          _ready.complete();
        }
      case 'host':
        unawaited(_respond(message[1] as int, message[2] as String));
      case 'result':
        final reply = _reply;
        _reply = null;
        reply?.complete(message[1] as String);
      case 'failure':
        final reply = _reply;
        _reply = null;
        reply?.completeError(PluginException(message[1] as String));
      case 'fatal':
        _fail(message[1] as String);
      default:
        // Isolate onError contains private stack/error text; do not forward it.
        _fail('runtime_failed');
    }
  }

  Future<void> _respond(int id, String message) async {
    final handler = _callHost;
    if (_closing || handler == null) return;
    String reply;
    try {
      reply = await handler(message);
    } catch (_) {
      reply = '{"ok":false,"error":"bridge_failed"}';
    }
    if (_active && !_closing && !_exit.isCompleted) {
      _commands?.send(['hostReply', id, reply]);
    }
  }

  @override
  Future<String> dispatch(String message) {
    if (!_active || _closing || _commands == null) {
      return Future<String>.error(const PluginException('runtime_failed'));
    }
    if (_reply != null) {
      return Future<String>.error(const PluginException('busy'));
    }
    final reply = Completer<String>();
    _reply = reply;
    _commands!.send(['dispatch', message]);
    return reply.future;
  }

  @override
  Future<void> close() => _closingTask ??= _close();

  Future<void> _close() async {
    _closing = true;
    if (_port == null) return;
    _fail('cancelled');
    _commands?.send(['close']);
    // Normal close returns after worker releases its C runtime. Do not
    // pretend Isolate.kill can safely unwind blocked native code.
    try {
      await _exit.future.timeout(const Duration(seconds: 4));
    } on TimeoutException {
      throw const PluginException('runtime_close_timeout');
    }
  }
}

Future<void> _runQuickJsWorker(List<Object?> input) async {
  final output = input[0] as SendPort;
  final source = input[1] as String;
  final commands = ReceivePort();
  final iterator = StreamIterator<Object?>(commands);
  _NativeVm? vm;
  output.send(['port', commands.sendPort]);
  try {
    final engine = _NativeVm();
    vm = engine;
    engine.evaluate(_guestBootstrap);
    engine.evaluate(source);
    final registrationJson = engine.evaluate('__sylphyRuntime.seal()');
    output.send(['ready', registrationJson]);
    var requestId = 0;
    while (await iterator.moveNext()) {
      final command = iterator.current as List;
      if (command[0] == 'close') return;
      if (command[0] != 'dispatch') {
        throw const PluginException('runtime_failed');
      }
      engine.evaluate(
        '__sylphyRuntime.begin(' + jsonEncode(command[1]) + ')',
      );
      var hostCalls = 0;
      var finished = false;
      while (!finished) {
        final state = jsonDecode(engine.evaluate('__sylphyRuntime.poll()'));
        if (state is! Map) throw const PluginException('runtime_failed');
        switch (state['state']) {
          case 'call':
            if (++hostCalls > 256 || state['id'] is! int ||
                state['request'] is! String) {
              throw const PluginException('runtime_failed');
            }
            final id = ++requestId;
            output.send(['host', id, state['request']]);
            if (!await iterator.moveNext()) return;
            final reply = iterator.current as List;
            if (reply[0] == 'close') return;
            if (reply[0] != 'hostReply' || reply[1] != id ||
                reply[2] is! String) {
              throw const PluginException('runtime_failed');
            }
            engine.evaluate(
              '__sylphyRuntime.reply(' + state['id'].toString() + ',' +
                  jsonEncode(reply[2]) + ')',
            );
          case 'done':
            output.send(['result', jsonEncode(state['value'])]);
            finished = true;
          case 'error':
            output.send(['failure', 'plugin_handler_failed']);
            finished = true;
          default:
            // No timers yet: a promise without a host request cannot progress.
            throw const PluginException('runtime_failed');
        }
      }
    }
  } on PluginException catch (error) {
    output.send(['fatal', error.code]);
  } catch (_) {
    output.send(['fatal', 'runtime_failed']);
  } finally {
    vm?.dispose();
    await iterator.cancel();
    commands.close();
  }
}

DynamicLibrary _openQuickJs() {
  if (Platform.isAndroid) return DynamicLibrary.open('libsylphy_qjs.so');
  final directory = File(Platform.resolvedExecutable).parent.path;
  if (Platform.isWindows) {
    return DynamicLibrary.open(directory + r'\sylphy_qjs.dll');
  }
  if (Platform.isLinux) {
    return DynamicLibrary.open(directory + '/lib/libsylphy_qjs.so');
  }
  throw const PluginException('runtime_unsupported_platform');
}

class _NativeVm {
  _NativeVm() {
    final lib = _openQuickJs();
    final create = lib.lookupFunction<
      Pointer<Void> Function(Int32, Int32),
      Pointer<Void> Function(int, int)
    >('sq_new');
    _delete = lib.lookupFunction<Void Function(Pointer<Void>),
        void Function(Pointer<Void>)>('sq_delete');
    _allocate = lib.lookupFunction<Pointer<Uint8> Function(Int32),
        Pointer<Uint8> Function(int)>('sq_alloc');
    _free = lib.lookupFunction<Void Function(Pointer<Void>),
        void Function(Pointer<Void>)>('sq_free');
    _eval = lib.lookupFunction<
      Int32 Function(Pointer<Void>, Pointer<Uint8>, Int32, Int32),
      int Function(Pointer<Void>, Pointer<Uint8>, int, int)
    >('sq_eval');
    _result = lib.lookupFunction<
      Pointer<Uint8> Function(Pointer<Void>),
      Pointer<Uint8> Function(Pointer<Void>)
    >('sq_result');
    _length = lib.lookupFunction<Int32 Function(Pointer<Void>),
        int Function(Pointer<Void>)>('sq_result_length');
    _vm = create(64 * 1024 * 1024, 256 * 1024);
    if (_vm == nullptr) throw const PluginException('runtime_failed');
  }

  late final Pointer<Void> _vm;
  late final void Function(Pointer<Void>) _delete, _free;
  late final Pointer<Uint8> Function(int) _allocate;
  late final int Function(Pointer<Void>, Pointer<Uint8>, int, int) _eval;
  late final Pointer<Uint8> Function(Pointer<Void>) _result;
  late final int Function(Pointer<Void>) _length;

  String evaluate(String source) {
    final bytes = utf8.encode(source);
    if (bytes.length > _maxInputBytes) {
      throw const PluginException('runtime_failed');
    }
    final buffer = _allocate(bytes.length + 1);
    if (buffer == nullptr) throw const PluginException('runtime_failed');
    try {
      final view = buffer.asTypedList(bytes.length + 1);
      view.setAll(0, bytes);
      view[bytes.length] = 0;
      final status = _eval(_vm, buffer, bytes.length, 250);
      if (status != 0) {
        throw PluginException(status == -2 ? 'runtime_timeout' : 'runtime_failed');
      }
      final result = _result(_vm);
      final length = _length(_vm);
      if (result == nullptr || length < 0 || length > _maxResultBytes) {
        throw const PluginException('runtime_failed');
      }
      return utf8.decode(result.asTypedList(length));
    } finally {
      _free(buffer.cast<Void>());
    }
  }

  void dispose() => _delete(_vm);
}

// Only the host invokes begin/poll/reply. A guest can interfere with its own
// runtime, but these controls grant no permissions or direct native access.
const _guestBootstrap = r'''
(() => {
  "use strict";
  const handlers = new Map();
  const waiting = new Map();
  const queue = [];
  let active = false;
  let sealed = false;
  let settled = null;
  let nextId = 0;
  const key = (kind, name) => kind + ":" + name;
  const register = (kind, name, fn) => {
    if (sealed || typeof name !== "string" || !name || name.length > 256 ||
        !/^[A-Za-z0-9_.-]+$/.test(name) || typeof fn !== "function" ||
        handlers.size >= 256 || handlers.has(key(kind, name))) {
      throw new Error("invalid registration");
    }
    handlers.set(key(kind, name), fn);
  };
  const call = (method, args = {}) => {
    if (!active) return Promise.reject(new Error("no active dispatch"));
    if (waiting.size >= 32) return Promise.reject(new Error("busy"));
    if (typeof method !== "string" || !method || typeof args !== "object" ||
        args === null || Array.isArray(args)) {
      return Promise.reject(new Error("invalid request"));
    }
    const request = JSON.stringify({method, arguments: args});
    return new Promise((resolve, reject) => {
      const id = ++nextId;
      waiting.set(id, {resolve, reject});
      queue.push({state: "call", id, request});
    });
  };
  const api = Object.freeze({
    call,
    on: (name, fn) => register("event", name, fn),
    command: (name, fn) => register("command", name, fn),
    hook: (name, fn) => register("hook", name, fn),
    provider: (name, fn) => register("provider", name, fn)
  });
  const control = Object.freeze({
    seal() {
      sealed = true;
      const inventory = {event: [], command: [], hook: [], provider: []};
      for (const entry of handlers.keys()) {
        const split = entry.indexOf(":");
        inventory[entry.slice(0, split)].push(entry.slice(split + 1));
      }
      return JSON.stringify(inventory);
    },
    begin(message) {
      if (!sealed) throw new Error("runtime not initialized");
      if (active) throw new Error("dispatch already active");
      const input = JSON.parse(message);
      active = true;
      settled = null;
      const fn = handlers.get(key(input.kind, input.name));
      Promise.resolve().then(() => fn ? fn(input.payload) : null).then(
        value => { settled = {state: "done", value: value === undefined ? null : value}; },
        () => { settled = {state: "error"}; }
      );
    },
    poll() {
      if (queue.length) return JSON.stringify(queue.shift());
      if (settled !== null) {
        active = false;
        const value = settled;
        settled = null;
        waiting.clear();
        try { return JSON.stringify(value); }
        catch (_) { return '{"state":"error"}'; }
      }
      return '{"state":"pending"}';
    },
    reply(id, message) {
      const item = waiting.get(id);
      if (!item) throw new Error("unknown request");
      waiting.delete(id);
      try {
        const result = JSON.parse(message);
        if (result.ok === true) item.resolve(result.value);
        else item.reject(new Error(String(result.error || "host_failed")));
      } catch (_) { item.reject(new Error("invalid reply")); }
    }
  });
  Object.defineProperty(globalThis, "sylphy", {value: api});
  Object.defineProperty(globalThis, "__sylphyRuntime", {value: control});
})();
''';
