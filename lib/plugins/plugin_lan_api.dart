import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:synchronized/synchronized.dart';
import 'package:uuid/uuid.dart';

import '../services/device_transfer_transport.dart';
import 'plugin_host.dart';
import 'plugin_manager.dart';
import 'plugin_runtime.dart';
import 'plugin_peer_trust.dart';

// Separate discovery and handshake namespaces from configuration migration.
const _discoveryPort = 43873;
const _discoveryProtocol = 'sylphy.plugin.lan.v2';
const _permission = 'lan.connect';
const _maxConnections = 8;
const _maxPerPlugin = 4;
const _codec = PluginWireCodec(maxBytes: 16 * 1024, maxDepth: 16, maxNodes: 2048);

class _Listener {
  _Listener(this.owner, this.name,this.identity,this.requireConfirmation);
  final bool requireConfirmation;
  final PluginPeerIdentity identity;
  final PluginSession owner;
  final String name;
  ServerSocket? server;
  void Function()? unregister;
  bool closed = false;
}

class _Connection {
  _Connection(this.owner, this.incoming, this.address);
  final PluginSession owner;
  final bool incoming;
  final String address;
  final String id = const Uuid().v4();
  final writes = Lock();
  Socket? socket;
  TransferSession? session;
  String? peerId,expectedPeerId,peerName;
  String localName='设备';
  bool remembered=false,requireConfirmation=false;
  Timer? deadline;
  void Function()? unregister;
  String state = 'connecting';
  bool closed = false;

  Map<String, Object?> describe({bool trustedUi = false}) => {
    'id': id, 'address': address, 'incoming': incoming, 'state': state,
    if(peerId!=null)'peerId':peerId,if(peerId!=null)'remembered':remembered,
    if(peerName!=null)'name':peerName,
    if (trustedUi && state == 'pending') 'fingerprint': session!.code,
  };
}

/// Bounded, session-owned, encrypted LAN messages. Guest code never receives
/// the pairing fingerprint, keys, sockets, or an approval method.
class PluginLanApi {
  PluginLanApi(this.manager, this.changed,{required this.trust});
  final PluginPeerTrust trust;
  final _forgetting=<String>{};
  String _trustKey(String plugin,String peer)=>'$plugin:$peer';
  final PluginManager manager;
  final void Function() changed;
  final _connections = <String, _Connection>{};
  final _listeners=<PluginSession,_Listener>{};
  final _discoveryLock=Lock();
  RawDatagramSocket? _discovery;

  void register(PluginHost host) {
    host.register('lan.discover', _discover, permission: 'lan.discover',
        timeout: const Duration(seconds: 15));
    host.register('lan.advertise', _advertise, permission: 'lan.advertise',
        timeout: const Duration(seconds: 15));
    host.register('lan.stopAdvertise', (call, args) async {
      final listener = _listeners[call.session];
      if (listener == null) return false;
      _stopListener(listener);
      return true;
    }, permission: 'lan.advertise');
    host.register('lan.connect', _connect, permission: _permission,
        timeout: const Duration(seconds: 15));
    host.register('lan.connections', (call, args) async => [
      for (final connection in _connections.values)
        if (identical(connection.owner, call.session)) connection.describe(),
    ], permission: _permission);
    host.register('lan.peers',(call,args)async{
      final offset=args['offset']??0,limit=args['limit']??100;
      if(offset is! int || offset<0 || limit is! int || limit<1 || limit>500)throw const PluginException('invalid_argument');
      final peers=await trust.peers(call.session.id,offset:offset,limit:limit);call.checkActive();return peers;
    },permission:_permission);
    host.register('lan.send', _send, permission: _permission);
    host.register('lan.disconnect', (call, args) async {
      final connection = _owned(call, args);
      _close(connection, 'local');
      return true;
    }, permission: _permission);
  }

  void _check(PluginCall call) {
    call.checkActive();
    if (!call.session.permissions.contains(_permission)) {
      throw const PluginException('permission_denied');
    }
  }

  String _purpose(PluginSession owner) => 'SylphyMusic-plugin-lan-v2:${owner.id}';

  Future<Object?> _discover(PluginCall call, JsonObject args) async {
    await requireTransferLanPermission();
    call.checkActive();
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final found = <String, Map<String, Object?>>{};
    var resultBytes=utf8.encode('{"ok":true,"value":[]}').length;
    final nonce = const Uuid().v4();
    final unregister = call.onCancel(socket.close);
    try {
      call.checkActive();
      socket.broadcastEnabled = true;
      socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        Datagram? packet;
        while ((packet = socket.receive()) != null) {
          final item = packet!;
          if (!isLanAddress(item.address) || item.data.length > 2048) continue;
          try {
            final raw = jsonDecode(utf8.decode(item.data));
            if (raw is! Map || raw['protocol'] != _discoveryProtocol ||
                raw['plugin'] != call.session.id || raw['nonce'] != nonce) continue;
            final port = raw['port'], name = raw['name'],peer=raw['peerId'];
            if (port is! int || port < 1 || port > 65535 ||
                name is! String || name.isEmpty || name.length > 48 || !PluginPeerTrust.validId(peer)) continue;
            final key='${item.address.address}:$port';
            if(found.containsKey(key))continue;
            final device=<String,Object?>{
              'address':item.address.address,'port':port,'name':name,'peerId':peer,
            };
            final bytes=utf8.encode(jsonEncode(device)).length+(found.isEmpty?0:1);
            // Each record has one map and four key/value pairs. Bound the
            // actual reply rather than arbitrarily hiding the 33rd device.
            if(resultBytes+bytes>manager.codec.maxBytes ||
                6+(found.length+1)*9>manager.codec.maxNodes)continue;
            found[key]=device;resultBytes+=bytes;
          } catch (_) { /* Ignore malformed datagrams. */ }
        }
      }, onError: (Object _) { /* Network may have changed during discovery. */ });
      socket.send(utf8.encode(jsonEncode({
        'protocol': _discoveryProtocol, 'plugin': call.session.id, 'nonce': nonce,
      })), InternetAddress('255.255.255.255'), _discoveryPort);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      call.checkActive();
      return found.values.toList();
    } finally {
      unregister();
      socket.close();
    }
  }

  Future<Object?> _advertise(PluginCall call, JsonObject args) async {
    _check(call);
    final name = args['name'];
    if (name is! String || name.trim().isEmpty || name.length > 48 ||
        name.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const PluginException('invalid_argument');
    }
    if (_listeners.containsKey(call.session)) throw const PluginException('lan_listener_busy');
    final requireConfirmation=args['requireConfirmation']??false;
    if(requireConfirmation is! bool)throw const PluginException('invalid_argument');
    final identity=await trust.identity();
    call.checkActive();
    if(_listeners.containsKey(call.session))throw const PluginException('lan_listener_busy');
    final listener = _Listener(call.session, name,identity,requireConfirmation);
    _listeners[call.session] = listener;
    listener.unregister = call.session.onRevoke(() => _stopListener(listener));
    final unregister = call.onCancel(() => _stopListener(listener));
    try {
      await requireTransferLanPermission();
      call.checkActive();
      final server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      if (listener.closed || call.cancelled) {
        await server.close();
        throw const PluginException('cancelled');
      }
      listener.server = server;
      await _ensureDiscovery(call);
      call.checkActive();
      if(listener.closed)throw const PluginException('cancelled');
      server.listen((socket) {
        if (listener.closed || !listener.owner.active ||
            !isLanAddress(socket.remoteAddress) || !_hasCapacity(listener.owner)) {
          socket.destroy();
          return;
        }
        final connection = _reserve(listener.owner, true, socket.remoteAddress.address);
        connection.socket = socket;
        connection.localName=listener.name;
        connection.requireConfirmation=listener.requireConfirmation;
        unawaited(_handshake(connection));
      }, onError: (Object _) => _stopListener(listener));
      call.checkActive();
      changed();
      return {'port': server.port, 'name': name};
    } catch (_) {
      _stopListener(listener);
      rethrow;
    } finally {
      unregister();
    }
  }

  // A single UDP discovery socket multiplexes existing plugin namespaces;
  // each active provider owns its own TCP listener and lifetime.
  Future<void> _ensureDiscovery(PluginCall call)=>_discoveryLock.synchronized(()async{
    call.checkActive();
    if(_discovery!=null)return;
    final udp=await RawDatagramSocket.bind(InternetAddress.anyIPv4,_discoveryPort);
    if(_listeners.isEmpty || call.cancelled){udp.close();throw const PluginException('cancelled');}
    _discovery=udp;
    udp.listen((event){
      if(event!=RawSocketEvent.read || !identical(_discovery,udp))return;
      Datagram? packet;
      while((packet=udp.receive())!=null){
        final item=packet!;
        if(!isLanAddress(item.address)||item.data.length>2048)continue;
        try{
          final raw=jsonDecode(utf8.decode(item.data));
          if(raw is! Map || raw['protocol']!=_discoveryProtocol || raw['plugin'] is! String ||
              raw['nonce'] is! String || (raw['nonce'] as String).length!=36)continue;
          final listener=_listeners.values.where((l)=>l.owner.id==raw['plugin'] &&
              l.owner.active && !l.closed && l.server!=null).firstOrNull;
          if(listener==null)continue;
          udp.send(utf8.encode(jsonEncode({
            'protocol':_discoveryProtocol,'plugin':listener.owner.id,'nonce':raw['nonce'],
            'name':listener.name,'port':listener.server!.port,'peerId':listener.identity.id,
          })),item.address,item.port);
        }catch(_){/* Ignore malformed broadcasts and transient I/O. */}
      }
    },onError:(Object _){
      if(!identical(_discovery,udp))return;
      _discovery=null;udp.close();
      for(final listener in _listeners.values.toList()){_stopListener(listener);}
    });
  });

  void _stopListener(_Listener listener) {
    if (listener.closed) return;
    listener.closed = true;
    if(identical(_listeners[listener.owner],listener))_listeners.remove(listener.owner);
    listener.unregister?.call();
    if(_listeners.isEmpty){_discovery?.close();_discovery=null;}
    final server = listener.server;
    if (server != null) unawaited(server.close().then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    changed();
  }

  bool _hasCapacity(PluginSession owner) => _connections.length < _maxConnections &&
      _connections.values.where((c) => identical(c.owner, owner)).length < _maxPerPlugin;

  _Connection _reserve(PluginSession owner, bool incoming, String address) {
    if (!_hasCapacity(owner)) throw const PluginException('lan_connection_limit');
    final connection = _Connection(owner, incoming, address);
    _connections[connection.id] = connection;
    connection.unregister = owner.onRevoke(() => _close(connection, 'revoked'));
    return connection;
  }

  Future<Object?> _connect(PluginCall call, JsonObject args) async {
    _check(call);
    final raw = args['address'], port = args['port'];
    final address = raw is String && raw.length <= 15 ? InternetAddress.tryParse(raw) : null;
    if (address == null || !isLanAddress(address) || port is! int ||
        port < 1 || port > 65535) throw const PluginException('invalid_argument');
    final name=args['name']??switch(Platform.operatingSystem){'android'=>'手机','ios'=>'手机','windows'=>'电脑','linux'=>'电脑','macos'=>'电脑',_=>'设备'};
    if(!PluginPeerIdentity.validName(name))throw const PluginException('invalid_argument');
    final expected=args['peerId'];
    final requireConfirmation=args['requireConfirmation']??false;
    if((expected!=null && !PluginPeerTrust.validId(expected)) || requireConfirmation is! bool){
      throw const PluginException('invalid_argument');
    }
    call.checkActive();
    final connection = _reserve(call.session, false, address.address);
    connection.expectedPeerId=expected as String?;
    connection.localName=name as String;
    connection.requireConfirmation=requireConfirmation;
    final unregister = call.onCancel(() => _close(connection, 'cancelled'));
    try {
      await requireTransferLanPermission();
      call.checkActive();
      final socket = await Socket.connect(address, port, timeout: const Duration(seconds: 5));
      if (connection.closed || call.cancelled) {
        socket.destroy();
        throw const PluginException('cancelled');
      }
      connection.socket = socket;
      unawaited(_handshake(connection));
      return connection.describe();
    } catch (_) {
      _close(connection, 'connect_failed');
      rethrow;
    } finally {
      unregister();
    }
  }

  Future<void> _handshake(_Connection connection) async {
    try {
      final socket = connection.socket!;
      final purpose = _purpose(connection.owner);
      final session = await (connection.incoming
          ? TransferSession.accept(socket, purpose: purpose)
          : TransferSession.connect(socket, purpose: purpose));
      if (connection.closed || !connection.owner.active) {
        await session.close();
        return;
      }
      connection.session = session;
      final identity=await trust.identity();
      if(connection.closed || !connection.owner.active)return;
      final client=!connection.incoming;
      await session.send(await identity.hello(purpose,session.transcriptId,client,name:connection.localName));
      final hello=await session.receive(maxBytes:4096).timeout(const Duration(seconds:15));
      final peer=await PluginPeerIdentity.verify(hello,purpose,session.transcriptId,!client);
      if(connection.closed || !connection.owner.active)return;
      if(peer==identity.id || (connection.expectedPeerId!=null && connection.expectedPeerId!=peer)){
        throw const PluginException('peer_identity_invalid');
      }
      connection.peerId=peer;
      connection.peerName=hello['name'] as String;
      final remembered=await trust.trusted(connection.owner.id,peer);
      if(connection.closed || !connection.owner.active)return;
      final trusted=remembered && !_forgetting.contains(_trustKey(connection.owner.id,peer));
      connection.remembered=trusted;
      final autoApprove=trusted && !connection.requireConfirmation;
      connection.state = autoApprove?'approving':'pending';
      connection.deadline = Timer(const Duration(seconds: 90),
          () => _close(connection, 'pairing_timeout'));
      changed();
      if(autoApprove){unawaited(_approve(connection));}
      else{
        // No fingerprint or approval data leaves trusted UI.
        unawaited(_event(connection,'lan.pairing',connection.describe()).catchError((Object _){}));
      }
    } catch (_) {
      _close(connection, 'handshake_failed');
    }
  }

  /// Only the native management UI calls these methods. No guest bridge.
  List<Map<String, Object?>> connections(String pluginId) => [
    for (final c in _connections.values)
      if (c.owner.id == pluginId && c.owner.active) c.describe(trustedUi: true),
  ];

  void approve(String pluginId, String id, String fingerprint,{bool remember=false}) {
    final c = _connections[id];
    if (c == null || c.owner.id != pluginId || !c.owner.active ||
        c.state != 'pending' || c.session?.code != fingerprint) {
      throw const PluginException('lan_connection_unavailable');
    }
    c.state = 'approving';
    changed();
    unawaited(_approve(c,remember:remember));
  }

  void disconnect(String pluginId, String id) {
    final c = _connections[id];
    if (c != null && c.owner.id == pluginId) _close(c, 'local');
  }

  Future<void> _approve(_Connection connection,{bool remember=false}) async {
    try {
      await connection.session!.approve();
      if (connection.closed || !connection.owner.active) return;
      if(remember && connection.peerId!=null){
        // Only save after both parties have approved the authenticated session.
        await trust.remember(connection.owner.id,connection.peerId!,connection.peerName??connection.address,
          ()=>!connection.closed && connection.owner.active && !_forgetting.contains(_trustKey(connection.owner.id,connection.peerId!)));
        if(connection.closed || !connection.owner.active)return;
        connection.remembered=true;
      }
      connection.deadline?.cancel();
      connection.state = 'connected';
      changed();
      await _event(connection, 'lan.connected', connection.describe());
      while (!connection.closed && connection.owner.active) {
        // Idle authenticated links are ordinary live sockets, not unfinished
        // handshakes. A plugin chooses heartbeat/reconnect policy.
        final message = await connection.session!.receive(maxBytes: 20 * 1024,timeout:null);
        if (connection.closed || !connection.owner.active) return;
        if (message['type'] != 'message' || !message.containsKey('data')) {
          throw const PluginException('invalid_argument');
        }
        _codec.encode(message['data']);
        // Await delivery to bound guest queue usage and apply TCP backpressure.
        await _event(connection, 'lan.message', {
          'id': connection.id, 'data': message['data'],
        });
      }
    } catch (_) {
      _close(connection, 'connection_failed');
    }
  }

  Future<void> forget(PluginSession owner,String peer)async{
    if(!owner.active || !owner.permissions.contains(_permission) || !PluginPeerTrust.validId(peer))throw const PluginException('permission_denied');
    final key=_trustKey(owner.id,peer);
    if(!_forgetting.add(key))throw const PluginException('busy');
    try{
      for(final c in _connections.values.toList()){
        if(c.owner.id==owner.id && (c.peerId==peer || c.expectedPeerId==peer))_close(c,'forgotten');
      }
      await trust.forget(owner.id,peer);
    }finally{_forgetting.remove(key);changed();}
  }

  Future<void> _event(_Connection c, String name, Object? payload) async {
    if (c.owner.active && !c.closed) {
      await manager.request(c.owner.id, 'event', name, payload,
          stillValid: () => c.owner.active && !c.closed);
    }
  }

  _Connection _owned(PluginCall call, JsonObject args) {
    _check(call);
    final c = _connections[args['id']];
    if (c == null || !identical(c.owner, call.session) || c.closed) {
      throw const PluginException('lan_connection_unavailable');
    }
    return c;
  }

  Future<Object?> _send(PluginCall call, JsonObject args) async {
    final c = _owned(call, args);
    if (c.state != 'connected') throw const PluginException('lan_not_connected');
    if (!args.containsKey('data')) throw const PluginException('invalid_argument');
    _codec.encode(args['data']);
    final unregister = call.onCancel(() => _close(c, 'cancelled'));
    try {
      await c.writes.synchronized(() async {
        call.checkActive();
        if (c.closed) throw const PluginException('lan_connection_unavailable');
        await c.session!.send({'type': 'message', 'data': args['data']});
      });
      call.checkActive();
      return true;
    } catch (_) {
      _close(c, 'send_failed');
      rethrow;
    } finally {
      unregister();
    }
  }

  void _close(_Connection c, String reason) {
    if (c.closed) return;
    c.closed = true;
    _connections.remove(c.id);
    c.deadline?.cancel();
    c.unregister?.call();
    c.socket?.destroy();
    final session = c.session;
    if (session != null) unawaited(session.close().catchError((Object _) {}));
    changed();
    if (c.owner.active) {
      unawaited(manager.request(c.owner.id, 'event', 'lan.disconnected', {
        'id': c.id, 'reason': reason,
      }, stillValid: () => c.owner.active).then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    }
  }
}
