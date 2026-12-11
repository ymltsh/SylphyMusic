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
