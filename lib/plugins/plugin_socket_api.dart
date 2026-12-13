import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../services/device_transfer_transport.dart' show requireTransferLanPermission,isLanAddress;
import 'plugin_host.dart';
import 'plugin_network_scope.dart';

/// Pull from a paused stream. A polling timeout retains at most one pending
/// item; it is not a transport failure or an application heartbeat policy.
class _Pull<T extends Object> {
  _Pull(Stream<T> stream):iterator=StreamIterator(stream);
  final StreamIterator<T> iterator;
  Future<T?>? pending;
  bool closed=false;

  Future<T?> peek(){
    if(closed)return Future.error(const PluginException('socket_unavailable'));
    return pending??=iterator.moveNext().then<T?>((ok)=>ok?iterator.current:null);
  }

  Future<({bool ready,T? value})> read(Duration wait)async{
    if(closed)throw const PluginException('socket_unavailable');
    final work=peek();
    final result=await work.then<({bool ready,T? value})>((v)=>(ready:true,value:v))
        .timeout(wait,onTimeout:()=>(ready:false,value:null));
    if(result.ready)pending=null;
    return result;
  }

  void close({void Function(T)? discard}){
    if(closed)return;
    closed=true;
    final work=pending;
    pending=null;
    if(work!=null && discard!=null){
      unawaited(work.then<void>((value){if(value!=null)discard(value);},onError:(Object _,StackTrace __){}));
    }
    unawaited(iterator.cancel().then<void>((_) {},onError:(Object _,StackTrace __){}));
  }
}

class _Handle {
  _Handle(this.owner,this.kind);
  final PluginSession owner;
  final String kind;
  final id=const Uuid().v4();
  Socket? tcp;
  ServerSocket? server;
  RawDatagramSocket? udp;
  _Pull<Uint8List>? bytes;
  _Pull<Socket>? accepts;
  Completer<Datagram?>? datagram;
  Uint8List? chunk;
  int offset=0,watchGeneration=0;
  bool watching=false;
  bool reading=false,writing=false,closed=false,readEnded=false,writeEnded=false;
  void Function()? unregister;
  void Function()? cancelConnect;
}

/// Raw transport primitives, independent of the optional paired LAN
/// protocol. One ownership table and a live descriptor budget, no arbitrary
/// per-plugin listener count, message framing or peer trust policy.
class PluginSocketApi {
  PluginSocketApi({this.maxHandles=64,this.emit});
  final Future<void> Function(PluginSession,String,JsonObject)? emit;
  final int maxHandles;
  static const chunkLimit=64*1024;
  static const _pollBudget=Duration(seconds:20);
  final _handles=<String,_Handle>{};
  int _closing=0;

  void register(PluginHost host){
    const tcp='network.tcp', udp='network.udp';
    host.register('socket.watch',_watch);
    host.register('tcp.connect',_connect,permission:tcp,timeout:_pollBudget);
    host.register('tcp.listen',_listen,permission:'network.listen');
    host.register('tcp.accept',_accept,permission:'network.listen',timeout:_pollBudget);
    host.register('tcp.stopListen',(call,args)async{
      _close(_owned(call,args,'listener'));return true;
    },permission:'network.listen');
    // Accepted sockets carry the listener's authority; outgoing sockets
    // carry the client grant. Both are checked against the owning session.
    host.register('tcp.read',_read,timeout:_pollBudget);
    host.register('tcp.write',_write,timeout:_pollBudget);
    host.register('tcp.shutdownWrite',_shutdownWrite,timeout:_pollBudget);
    host.register('tcp.close',(call,args)async{
      _close(_owned(call,args,'tcp'));return true;
    });
    host.register('udp.bind',_bind,permission:udp);
    host.register('udp.send',_sendDatagram,permission:udp);
    host.register('udp.receive',_receiveDatagram,permission:udp,timeout:_pollBudget);
    host.register('udp.joinMulticast',(call,args)async{
      final h=_owned(call,args,'udp'),group=_address(args['group']);
      if(!group.isMulticast)throw const PluginException('invalid_argument');
      await _localPermission(call);_check(call,h);
      h.udp!.joinMulticast(group);return true;
    },permission:udp);
    host.register('udp.leaveMulticast',(call,args)async{
      final h=_owned(call,args,'udp'),group=_address(args['group']);
      if(!group.isMulticast)throw const PluginException('invalid_argument');
      h.udp!.leaveMulticast(group);return true;
    },permission:udp);
    host.register('udp.close',(call,args)async{
      _close(_owned(call,args,'udp'));return true;
    },permission:udp);
  }

  _Handle _reserve(PluginCall call,String kind){
    call.checkActive();
    if(_handles.length+_closing>=maxHandles)throw const PluginException('socket_capacity');
    final h=_Handle(call.session,kind);
    _handles[h.id]=h;
    h.unregister=call.session.onRevoke(()=>_close(h));
    return h;
  }

  _Handle _owned(PluginCall call,JsonObject args,String? kind){
    call.checkActive();
    final h=_handles[args['id']];
    if(h==null || h.closed || (kind!=null && h.kind!=kind) || !identical(h.owner,call.session)){
      throw const PluginException('socket_unavailable');
    }
    return h;
  }

  void _notify(_Handle h,String name,JsonObject data){
    final send=emit;
    if(send==null || !h.owner.active)return;
    unawaited(send(h.owner,name,{'id':h.id,'kind':h.kind,...data}).then<void>((_) {},onError:(Object _,StackTrace __){}));
  }
  void _disarm(_Handle h){
    h.watching=false;h.watchGeneration++;
    if(h.udp!=null && h.datagram==null && !h.closed)h.udp!.readEventsEnabled=false;
  }
  void _ready(_Handle h,int generation,String state){
    if(h.closed || !h.watching || generation!=h.watchGeneration)return;
    _disarm(h);
    _notify(h,'socket.ready',{'state':state});
  }
  Future<Object?> _watch(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,null),enabled=args['enabled']??true;
    if(enabled is! bool)throw const PluginException('invalid_argument');
    if(!enabled){_disarm(h);return true;}
    if(h.watching)return true;
    if(h.reading || h.datagram!=null)throw const PluginException('busy');
    h.watching=true;
    final generation=++h.watchGeneration;
    if(h.kind=='udp'){
      h.udp!.readEventsEnabled=true;
    }else if(h.kind=='tcp' && (h.chunk!=null || h.readEnded)){
      _ready(h,generation,h.readEnded?'eof':'readable');
    }else{
      final Future<Object?> work=h.kind=='listener'?h.accepts!.peek():h.bytes!.peek();
      unawaited(work.then<void>((value){
        _ready(h,generation,value==null?'eof':h.kind=='listener'?'accept':'readable');
      },onError:(Object _,StackTrace __){if(!h.closed)_close(h);}));
    }
    return true;
  }

  int _int(Object? value,int min,int max){
    if(value is! int || value<min || value>max)throw const PluginException('invalid_argument');
    return value;
  }
  Duration _wait(JsonObject args)=>Duration(milliseconds:_int(args['waitMs']??1000,1,15000));
  InternetAddress _address(Object? raw){
    final address=raw is String?InternetAddress.tryParse(raw):null;
    if(address==null)throw const PluginException('invalid_argument');
    return address;
  }
  String _host(Object? raw){
    if(raw is! String || raw.isEmpty || raw.length>253 ||
        raw.contains(RegExp(r'[\s/\\?#@\[\]]')) ||
        (InternetAddress.tryParse(raw)==null && !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(raw))){
      throw const PluginException('invalid_argument');
    }
    return raw;
  }
  // Reuse the application's existing Android local-network permission. Do
  // not request it for loopback or ordinary public network clients.
  bool _local(InternetAddress a){
    if(a.isLoopback)return false;
    if(a.isLinkLocal || a.isMulticast || isLanAddress(a))return true;
    final bytes=a.rawAddress;
    return a.type==InternetAddressType.IPv6 && (bytes[0]&0xfe)==0xfc ||
        a.type==InternetAddressType.IPv4 && bytes.every((b)=>b==255);
  }
  Future<void> _localPermission(PluginCall call)async{
    try{await requireTransferLanPermission();}
    catch(_){call.checkActive();throw const PluginException('local_network_permission_denied');}
    call.checkActive();
  }
  void _scope(PluginCall call,String scheme,String host,int port){
    if(!PluginNetworkScope.allows(call.session.networkOrigins,Uri(scheme:scheme,host:host,port:port))){
      throw const PluginException('permission_denied');
    }
  }
  Uint8List _data(JsonObject args,int max){
    final raw=args['base64'];
    if(raw is! String || raw.length>((max+2)~/3)*4)throw const PluginException('invalid_argument');
    try{
      final bytes=base64Decode(raw);
      if(bytes.length>max)throw const PluginException('message_too_large');
      return bytes;
    }on FormatException{throw const PluginException('invalid_argument');}
  }
  void _check(PluginCall call,_Handle h){
    call.checkActive();
    if(h.closed)throw const PluginException('socket_unavailable');
  }
  Never _failure(PluginCall call,Object error){
    call.checkActive();
    if(error is PluginException)throw error;
    if(error is SocketException){
      final code=error.osError?.errorCode;
      // Stable common bind error across supported desktop/mobile OSes.
      if(const {48,98,10048}.contains(code))throw const PluginException('address_in_use');
    }
    throw const PluginException('network_failed');
  }

  JsonObject _attach(_Handle h,Socket socket){
    h.tcp=socket;
    h.bytes=_Pull(socket);
    unawaited(socket.done.then<void>((_) {},onError:(Object _,StackTrace __)=>_close(h)));
    return {'id':h.id,'address':socket.address.address,'port':socket.port,
      'remoteAddress':socket.remoteAddress.address,'remotePort':socket.remotePort};
  }

  Future<Object?> _connect(PluginCall call,JsonObject args)async{
    final host=_host(args['host']),port=_int(args['port'],1,65535);
    _scope(call,'tcp',host,port);
    final h=_reserve(call,'tcp'),cancel=call.onCancel(()=>_close(h));
    try{
      final address=InternetAddress.tryParse(host);
      if(address!=null && _local(address) || host.toLowerCase().endsWith('.local'))await _localPermission(call);
      final task=await Socket.startConnect(host,port);
      // Even if revocation raced with DNS/connect setup, observe the socket
      // future and destroy any late successful connection.
      h.cancelConnect=task.cancel;
      if(h.closed || call.cancelled)task.cancel();
      final socket=await task.socket;
      h.cancelConnect=null;
      if(h.closed || call.cancelled){socket.destroy();throw const PluginException('cancelled');}
      return _attach(h,socket);
    }catch(e){_close(h);_failure(call,e);}
    finally{cancel();}
  }

  Future<Object?> _listen(PluginCall call,JsonObject args)async{
    final address=_address(args['address']??'127.0.0.1'),port=_int(args['port'],0,65535);
    final shared=args['shared']??false;
    if(shared is! bool)throw const PluginException('invalid_argument');
    final h=_reserve(call,'listener'),cancel=call.onCancel(()=>_close(h));
    try{
      if(!address.isLoopback)await _localPermission(call);
      final server=await ServerSocket.bind(address,port,shared:shared);
      if(h.closed || call.cancelled){await server.close();throw const PluginException('cancelled');}
      h.server=server;h.accepts=_Pull(server);
      return {'id':h.id,'address':server.address.address,'port':server.port};
    }catch(e){_close(h);_failure(call,e);}
    finally{cancel();}
  }

  Future<Object?> _accept(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,'listener'),wait=_wait(args);
    if(h.reading)throw const PluginException('busy');
    _disarm(h);
    h.reading=true;
    final cancel=call.onCancel(()=>_close(h));
    try{
      final result=await h.accepts!.read(wait);
      if(h.closed || call.cancelled){result.value?.destroy();_check(call,h);}
      if(!result.ready)return null;
      final socket=result.value;
      if(socket==null){_close(h);throw const PluginException('socket_unavailable');}
      try{return _attach(_reserve(call,'tcp'),socket);}
      catch(_){socket.destroy();rethrow;}
    }catch(e){
      if(e is! PluginException || e.code!='socket_capacity')_close(h);
      _failure(call,e);
    }
    finally{cancel();h.reading=false;}
  }

  Future<Object?> _read(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,'tcp'),wait=_wait(args),limit=_int(args['limit']??chunkLimit,1,chunkLimit);
    if(h.readEnded)return {'base64':'','bytes':0,'done':true,'idle':false};
    if(h.reading)throw const PluginException('busy');
    _disarm(h);
    h.reading=true;
    final cancel=call.onCancel(()=>_close(h));
    try{
      if(h.chunk==null){
        final result=await h.bytes!.read(wait);
        _check(call,h);
        if(!result.ready)return {'base64':'','bytes':0,'done':false,'idle':true};
        if(result.value==null){h.readEnded=true;return {'base64':'','bytes':0,'done':true,'idle':false};}
        h.chunk=result.value;h.offset=0;
      }
      final chunk=h.chunk!;
      final count=math.min(limit,chunk.length-h.offset);
      final data=base64Encode(chunk.sublist(h.offset,h.offset+count));
      h.offset+=count;
      if(h.offset==chunk.length){h.chunk=null;h.offset=0;}
      return {'base64':data,'bytes':count,'done':false,'idle':false};
    }catch(e){_close(h);_failure(call,e);}
    finally{cancel();h.reading=false;}
  }

  Future<Object?> _write(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,'tcp'),data=_data(args,chunkLimit);
    if(h.writeEnded)throw const PluginException('socket_write_closed');
    if(h.writing)throw const PluginException('busy');
    h.writing=true;
    final cancel=call.onCancel(()=>_close(h));
    try{
      await h.tcp!.addStream(Stream<List<int>>.value(data));
      _check(call,h);return data.length;
    }catch(e){_close(h);_failure(call,e);}
    finally{cancel();h.writing=false;}
  }

  Future<Object?> _shutdownWrite(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,'tcp');
    if(h.writeEnded)return true;
    if(h.writing)throw const PluginException('busy');
    h.writing=true;
    final cancel=call.onCancel(()=>_close(h));
    try{
      await h.tcp!.close();
      _check(call,h);h.writeEnded=true;return true;
    }catch(e){_close(h);_failure(call,e);}
    finally{cancel();h.writing=false;}
  }

  Future<Object?> _bind(PluginCall call,JsonObject args)async{
    final address=_address(args['address']??'127.0.0.1'),port=_int(args['port'],0,65535);
    final broadcast=args['broadcast']??false,reuseAddress=args['reuseAddress']??false,reusePort=args['reusePort']??false;
    if(broadcast is! bool || reuseAddress is! bool || reusePort is! bool)throw const PluginException('invalid_argument');
    final h=_reserve(call,'udp'),cancel=call.onCancel(()=>_close(h));
    try{
      if(!address.isLoopback || broadcast)await _localPermission(call);
      final socket=await RawDatagramSocket.bind(address,port,reuseAddress:reuseAddress,reusePort:reusePort);
      if(h.closed || call.cancelled){socket.close();throw const PluginException('cancelled');}
      h.udp=socket;
      socket.broadcastEnabled=broadcast;
      socket.readEventsEnabled=false;socket.writeEventsEnabled=false;
      socket.listen((event){
        if(event!=RawSocketEvent.read || h.closed)return;
        final pending=h.datagram;
        if(pending==null || pending.isCompleted){
          socket.readEventsEnabled=false;
          _ready(h,h.watchGeneration,'readable');return;
        }
        final packet=socket.receive();
        if(packet!=null){socket.readEventsEnabled=false;pending.complete(packet);}
      },onError:(Object _)=>_close(h),onDone:()=>_close(h));
      return {'id':h.id,'address':socket.address.address,'port':socket.port};
    }catch(e){_close(h);_failure(call,e);}
    finally{cancel();}
  }

  Future<Object?> _sendDatagram(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,'udp'),address=_address(args['address']),port=_int(args['port'],1,65535);
    final data=_data(args,65507);
    _scope(call,'udp',address.address,port);
    try{
      if(_local(address))await _localPermission(call);
      _check(call,h);
      return h.udp!.send(data,address,port);
    }
    catch(e){_failure(call,e);}
  }

  Future<Object?> _receiveDatagram(PluginCall call,JsonObject args)async{
    final h=_owned(call,args,'udp'),wait=_wait(args);
    if(h.datagram!=null)throw const PluginException('busy');
    _disarm(h);
    final pending=Completer<Datagram?>();
    h.datagram=pending;
    final cancel=call.onCancel(()=>_close(h));
    try{
      final immediate=h.udp!.receive();
      if(immediate!=null)pending.complete(immediate);
      else h.udp!.readEventsEnabled=true;
      final packet=await pending.future.timeout(wait,onTimeout:()=>null);
      _check(call,h);
      if(packet==null)return null;
      return {'address':packet.address.address,'port':packet.port,'base64':base64Encode(packet.data),'bytes':packet.data.length};
    }catch(e){_failure(call,e);}
    finally{
      if(!h.closed)h.udp!.readEventsEnabled=false;
      h.datagram=null;cancel();
    }
  }

  void _close(_Handle h){
    if(h.closed)return;
    h.closed=true;h.watching=false;_handles.remove(h.id);h.unregister?.call();
    _notify(h,'socket.closed',{});
    h.cancelConnect?.call();h.cancelConnect=null;
    h.bytes?.close();h.accepts?.close(discard:(socket)=>socket.destroy());
    h.tcp?.destroy();h.chunk=null;
    final pending=h.datagram;
    if(pending!=null && !pending.isCompleted)pending.complete(null);
    h.udp?.close();
    final server=h.server;
    if(server!=null){
      _closing++;
      unawaited(server.close().then<void>((_) {},onError:(Object _,StackTrace __){})
          .whenComplete(()=>_closing--));
    }
  }
}
