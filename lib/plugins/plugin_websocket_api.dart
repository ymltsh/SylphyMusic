import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import 'plugin_host.dart';
import 'plugin_network_scope.dart';

typedef PluginSocketEvent = Future<void> Function(
  PluginSession owner, String name, JsonObject data,
);

class _Connection {
  _Connection(this.owner);
  final PluginSession owner;
  final id = const Uuid().v4();
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5)
    ..findProxy = ((_) => 'DIRECT')
    ..autoUncompress = false;
  Socket? transport;
  WebSocket? socket;
  void Function()? unregister;
  bool closed = false, writing = false, connected = false;
}

/// Generic outbound WebSocket clients. All handles are session-owned, not
/// globally reusable. No redirects, shared credentials, compression or
/// unbounded guest event queue.
class PluginWebSocketApi {
  PluginWebSocketApi(this.emit);
  final PluginSocketEvent emit;
  final _connections = <String, _Connection>{};
  static const permission = 'network.websocket';
  static const maxMessageBytes = 32 * 1024;
  static const _maxGlobal = 16, _maxPerSession = 4;

  void register(PluginHost host) {
    host.register('network.websocket.open', _open,
      permission: permission, timeout: const Duration(seconds: 10));
    host.register('network.websocket.send', _send, permission: permission);
    host.register('network.websocket.close', (call, args) async {
      final connection = _owned(call, args);
      _close(connection, 'local');
      return true;
    }, permission: permission);
  }

  Future<Object?> _open(PluginCall call, JsonObject args) async {
    final raw = args['url'];
    final uri = raw is String && raw.length <= 8192 ? Uri.tryParse(raw) : null;
    if (uri == null || !const {'ws','wss'}.contains(uri.scheme)) {
      throw const PluginException('invalid_argument');
    }
    // New persistent network capability requires explicit destination grants.
    final origins = call.session.networkOrigins;
    if (origins == null || !PluginNetworkScope.allows(origins, uri)) {
      throw const PluginException('permission_denied');
    }
    final headers = _headers(args['headers']);
    final protocols = _protocols(args['protocols']);
    if (_connections.length >= _maxGlobal ||
        _connections.values.where((c) => identical(c.owner, call.session)).length >= _maxPerSession) {
      throw const PluginException('connection_limit');
    }
    final connection = _Connection(call.session);
    _connections[connection.id] = connection;
    connection.unregister = call.session.onRevoke(() => _close(connection, 'revoked'));
    final cancel = call.onCancel(() => _close(connection, 'cancelled'));
    try {
      call.checkActive();
      // Do the upgrade explicitly: HttpClient automatic redirects must not
      // send the request or its headers to an unapproved destination.
      final httpUri = uri.replace(scheme: uri.scheme == 'wss' ? 'https' : 'http',
        port: uri.hasPort ? uri.port : (uri.scheme == 'wss' ? 443 : 80));
      final request = await connection.client.getUrl(httpUri);
      call.checkActive();
      request.followRedirects = false;
      final random = Random.secure();
      final key = base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
      request.headers.set('Connection', 'Upgrade');
      request.headers.set('Upgrade', 'websocket');
      request.headers.set('Sec-WebSocket-Version', '13');
      request.headers.set('Sec-WebSocket-Key', key);
      if (protocols.isNotEmpty) request.headers.set('Sec-WebSocket-Protocol', protocols.join(', '));
      for (final entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      final response = await request.close();
      call.checkActive();
      final accept = base64Encode(sha1.convert(utf8.encode(
        key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11')).bytes);
      bool hasToken(String name, String token) =>
          (response.headers[name] ?? const <String>[])
            .expand((s) => s.split(',')).any((s) => s.trim().toLowerCase() == token);
      final selected = response.headers.value('Sec-WebSocket-Protocol');
      if (response.statusCode != HttpStatus.switchingProtocols ||
          !hasToken('Connection', 'upgrade') || !hasToken('Upgrade', 'websocket') ||
          response.headers.value('Sec-WebSocket-Accept') != accept ||
          response.headers['Sec-WebSocket-Extensions'] != null ||
          (selected != null && !protocols.contains(selected))) {
        throw const PluginException('websocket_upgrade_failed');
      }
      final transport = await response.detachSocket();
      connection.transport = transport;
      if (connection.closed || call.cancelled) {
        transport.destroy();
        throw const PluginException('cancelled');
      }
      final socket = WebSocket.fromUpgradedSocket(transport, serverSide: false,
        protocol: selected, compression: CompressionOptions.compressionOff,
        maxPayloadLength: maxMessageBytes);
      connection.socket = socket;
      socket.pingInterval = const Duration(seconds: 30);
      connection.connected = true;
      unawaited(_receive(connection));
      return {'id': connection.id, 'protocol': selected};
    } on PluginException {
      _close(connection, 'open_failed');
      rethrow;
    } catch (_) {
      _close(connection, 'open_failed');
      call.checkActive();
      throw const PluginException('network_failed');
    } finally {
      cancel();
    }
  }

  static final _token = RegExp(r"^[!#$%&'*+.^_\x60|~0-9A-Za-z-]+$");

  Map<String, String> _headers(Object? raw) {
    if (raw == null) return {};
    if (raw is! Map || raw.length > 16) throw const PluginException('invalid_argument');
    final result = <String, String>{};
    var size = 0;
    for (final entry in raw.entries) {
      final name = entry.key, value = entry.value;
      if (name is! String || name.length > 128 || !_token.hasMatch(name) ||
          value is! String || value.length > 4096 ||
          value.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
        throw const PluginException('invalid_argument');
      }
      final lower = name.toLowerCase();
      if (lower.startsWith('sec-websocket-') || lower.startsWith('proxy-') ||
          const {'host','connection','upgrade','content-length','transfer-encoding',
            'expect','te','trailer','accept-encoding','keep-alive'}.contains(lower) ||
          result.containsKey(lower)) throw const PluginException('invalid_argument');
      size += name.length + value.length;
      if (size > 8192) throw const PluginException('message_too_large');
      result[lower] = value;
    }
    return result;
  }

  List<String> _protocols(Object? raw) {
    if (raw == null) return [];
    if (raw is! List || raw.length > 8 ||
        raw.any((p) => p is! String || p.length > 128 || !_token.hasMatch(p))) {
      throw const PluginException('invalid_argument');
    }
    return raw.cast<String>().toSet().toList();
  }

  _Connection _owned(PluginCall call, JsonObject args) {
    call.checkActive();
    final connection = _connections[args['id']];
    if (connection == null || connection.closed ||
        !identical(connection.owner, call.session) || !connection.connected) {
      throw const PluginException('connection_unavailable');
    }
    return connection;
  }

  Future<Object?> _send(PluginCall call, JsonObject args) async {
    final connection = _owned(call, args);
    final text = args['text'], binary = args['base64'];
    if ((text == null) == (binary == null)) throw const PluginException('invalid_argument');
    Object data;
    if (text is String && binary == null) {
      if (text.length > maxMessageBytes || utf8.encode(text).length > maxMessageBytes) {
        throw const PluginException('message_too_large');
      }
      data = text;
    } else if (binary is String && text == null && binary.length <= maxMessageBytes * 2) {
      try { data = base64Decode(binary); } catch (_) { throw const PluginException('invalid_argument'); }
      if ((data as List<int>).length > maxMessageBytes) throw const PluginException('message_too_large');
    } else { throw const PluginException('invalid_argument'); }
    if (connection.writing) throw const PluginException('busy');
    connection.writing = true;
    final cancel = call.onCancel(() => _close(connection, 'cancelled'));
    try {
      await connection.socket!.addStream(Stream<Object>.value(data));
      call.checkActive();
      if (connection.closed) throw const PluginException('connection_unavailable');
      return true;
    } catch (_) {
      _close(connection, 'send_failed');
      call.checkActive();
      throw const PluginException('network_failed');
    } finally {
      cancel();
      connection.writing = false;
    }
  }

  Future<void> _receive(_Connection connection) async {
    try {
      await for (final message in connection.socket!) {
        if (connection.closed || !connection.owner.active) return;
        final payload = <String, Object?>{'id': connection.id};
        if (message is String && utf8.encode(message).length <= maxMessageBytes) {
          payload['text'] = message;
        } else if (message is List<int> && message.length <= maxMessageBytes) {
          payload['base64'] = base64Encode(message);
        } else {
          _close(connection, 'message_too_large');
          return;
        }
        // Await dispatch; a slow or overloaded guest cannot grow the mailbox.
        await emit(connection.owner, 'network.websocket.message', payload);
      }
      _close(connection, 'remote');
    } catch (_) {
      _close(connection, 'receive_failed');
    }
  }

  void _close(_Connection connection, String reason) {
    if (connection.closed) return;
    connection.closed = true;
    _connections.remove(connection.id);
    connection.unregister?.call();
    // Force-close detached sockets as well as in-progress HTTP handshakes.
    connection.transport?.destroy();
    connection.client.close(force: true);
    if (connection.connected && connection.owner.active) {
      unawaited(Future<void>.sync(() => emit(connection.owner,
        'network.websocket.closed', {'id':connection.id, 'reason':reason}))
        .catchError((Object _) {}));
    }
  }
}
