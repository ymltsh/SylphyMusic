import 'dart:convert';

import 'plugin_host.dart';

/// The engine owns actual interruption, memory limits and worker isolation.
/// No native host objects may be exposed to guest code.
abstract interface class PluginRuntime {
  /// Start the worker and register its guest-to-host message transport.
  /// The runtime must be safe to close while start is in flight.
  Future<void> start({
    required String entry,
    required Future<String> Function(String message) callHost,
  });

  /// The worker handles one dispatch at a time. Return a JSON value.
  Future<String> dispatch(String message);

  /// Interrupt guest execution, reject pending dispatches and release resources.
  /// Must be idempotent; merely timing out a Dart Future is not sufficient.
  Future<void> close();
}

/// Optional fatal-exit signal, including exits while no request is pending.
/// The callback belongs to trusted host code, never to guest code.
abstract interface class PluginRuntimeHealth {
  set onFatal(void Function(String code)? callback);
}

/// Optional inventory protocol for engines that discover guest registrations.
/// The returned JSON is untrusted and must be validated by the manager.
abstract interface class PluginRuntimeInventory {
  String get registrationJson;
}

/// Immutable registration snapshot for one running session.
class PluginRegistrations {
  PluginRegistrations._(this.events, this.commands, this.hooks, this.providers);
  final Set<String> events, commands, hooks, providers;

  factory PluginRegistrations.parse(Object? value) {
    if (value is! Map || value.length != 4) {
      throw const PluginException('invalid_registration');
    }
    Set<String> names(String kind) {
      final items = value[kind];
      if (items is! List || items.length > 256) {
        throw const PluginException('invalid_registration');
      }
      final result = <String>{};
      for (final item in items) {
        if (item is! String || item.isEmpty || item.length > 256 ||
            !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(item) ||
            !result.add(item)) {
          throw const PluginException('invalid_registration');
        }
      }
      return Set.unmodifiable(result);
    }
    final events = names('event');
    final commands = names('command');
    final hooks = names('hook');
    final providers = names('provider');
    if (events.length + commands.length + hooks.length + providers.length > 256) {
      throw const PluginException('invalid_registration');
    }
    return PluginRegistrations._(events, commands, hooks, providers);
  }

  bool contains(String kind, String name) => switch (kind) {
    'event' => events.contains(name),
    'command' => commands.contains(name),
    'hook' => hooks.contains(name),
    'provider' => providers.contains(name),
    _ => false,
  };
}

/// Engine-independent JSON boundary, never an object/FFI bridge.
class PluginWireCodec {
  const PluginWireCodec({
    this.maxBytes = 1024 * 1024,
    this.maxDepth = 32,
    this.maxNodes = 20000,
  });
  final int maxBytes, maxDepth, maxNodes;

  Object? decode(String message) {
    if (message.length > maxBytes || utf8.encode(message).length > maxBytes) {
      throw const PluginException('message_too_large');
    }
    try {
      final value = jsonDecode(message);
      _validate(value);
      return value;
    } on PluginException {
      rethrow;
    } catch (_) {
      throw const PluginException('invalid_message');
    }
  }

  String encode(Object? value) {
    _validate(value);
    final message = jsonEncode(value);
    if (message.length > maxBytes || utf8.encode(message).length > maxBytes) {
      throw const PluginException('message_too_large');
    }
    return message;
  }

  void _validate(Object? value) {
    var nodes = 0;
    var characters = 0;
    void visit(Object? node, int depth) {
      if (++nodes > maxNodes || depth > maxDepth) {
        throw const PluginException('message_too_complex');
      }
      if (node == null || node is bool || node is int) return;
      if (node is double && node.isFinite) return;
      if (node is String) {
        characters += node.length;
        if (characters > maxBytes) {
          throw const PluginException('message_too_large');
        }
        return;
      }
      if (node is List) {
        for (final child in node) {
          visit(child, depth + 1);
        }
        return;
      }
      if (node is Map) {
        for (final entry in node.entries) {
          if (entry.key is! String) {
            throw const PluginException('invalid_message');
          }
          visit(entry.key, depth + 1);
          visit(entry.value, depth + 1);
        }
        return;
      }
      throw const PluginException('invalid_message');
    }

    visit(value, 0);
  }
}

/// This closure is bound to one host-issued session, never a guest-supplied ID.
class PluginWireBridge {
  const PluginWireBridge(this.host, this.session, this.codec);
  final PluginHost host;
  final PluginSession session;
  final PluginWireCodec codec;

  Future<String> call(String message) async {
    try {
      final request = codec.decode(message);
      if (request is! Map || request['method'] is! String ||
          request['arguments'] is! Map) {
        throw const PluginException('invalid_message');
      }
      final result = await host.invoke(
        session,
        request['method'] as String,
        Map<String, Object?>.from(request['arguments'] as Map),
      );
      return codec.encode({'ok': true, 'value': result});
    } on PluginException catch (error) {
      return jsonEncode({'ok': false, 'error': error.code});
    } catch (_) {
      return jsonEncode({'ok': false, 'error': 'bridge_failed'});
    }
  }
}
