import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_lan_api.dart';
import '../../lib/plugins/plugin_manager.dart';
import '../../lib/plugins/plugin_peer_trust.dart';
import '../../lib/plugins/plugin_runtime.dart';

const plugin='test.lan';
class _Runtime implements PluginRuntime{
  final events=<Map>[];
  @override Future<void> start({required String entry,required Future<String> Function(String) callHost})async{}
  @override Future<String> dispatch(String message)async{events.add(jsonDecode(message) as Map);return 'null';}
  @override Future<void> close()async{}
}
class _Device {
  _Device(Map<String,String> disk){
    trust=PluginPeerTrust.withStorage(readSeed:()async=>disk['seed'],writeSeed:(v)async{disk['seed']=v;},readPins:(id)async=>disk[id],writePins:(id,v)async{disk[id]=v;});
    api=PluginLanApi(manager,(){},trust:trust);
    api.register(manager.host);
  }
  final manager=PluginManager();
  final runtime=_Runtime();
  late final PluginPeerTrust trust;
  late final PluginLanApi api;
  late PluginSession session;
  Future<void> start()async{
    await manager.start(id:plugin,entry:'test',grantedPermissions:{'lan.connect','lan.advertise'},runtime:runtime);
    session=manager.activeSession(plugin,manager.sessionIdentity(plugin)!)!;
    manager.enableEvents(plugin);
  }
  Future<Object?> call(String name,[Map<String,Object?> args=const {}])=>manager.host.invoke(session,name,args);
  List<Map<String,Object?>> get connections=>api.connections(plugin);
  Future<void> close()=>manager.shutdown();
}
Future<void> waitFor(bool Function() condition)async{
  final watch=Stopwatch()..start();
  while(!condition()){
    if(watch.elapsed>const Duration(seconds:8))fail('LAN state did not arrive');
    await Future<void>.delayed(const Duration(milliseconds:20));
  }
}
Future<int> listen(_Device d)async=>(await d.call('lan.advertise',{'name':'Computer'}) as Map)['port'] as int;
Future<void> connect(_Device a,int port,{String? peerId})async{
  await a.call('lan.connect',{'address':'127.0.0.1','port':port,'name':'Phone',if(peerId!=null)'peerId':peerId});
}
bool state(_Device d,String value)=>d.connections.length==1 && d.connections.single['state']==value;
void approve(_Device d){
  final c=d.connections.single;
  d.api.approve(plugin,c['id'] as String,c['fingerprint'] as String,remember:true);
}

void main(){
  test('multiple plugin listeners share discovery and stop independently',()async{
    final device=_Device({});
    try{
      await device.start();
      final first=await listen(device);
      const other='test.other';
      await device.manager.start(id:other,entry:'test',grantedPermissions:{'lan.connect','lan.advertise'},runtime:_Runtime());
      final owner=device.manager.activeSession(other,device.manager.sessionIdentity(other)!)!;
      final second=await device.manager.host.invoke(owner,'lan.advertise',{'name':'Other'}) as Map;
      expect(second['port'],isNot(first));
      expect(await device.call('lan.stopAdvertise'),isTrue);
      expect(await device.manager.host.invoke(owner,'lan.stopAdvertise',{}),isTrue);
      expect(await listen(device),isPositive);
    }finally{await device.close();}
  });
  test('real LAN pairing, remembered reconnect, forget and changed identity',()async{
    final diskA=<String,String>{},diskB=<String,String>{};
    var a=_Device(diskA),b=_Device(diskB);
    try{
      await a.start();await b.start();
      var port=await listen(b);
      await connect(a,port);
      await waitFor(()=>state(a,'pending')&&state(b,'pending'));
      expect(a.connections.single['fingerprint'],b.connections.single['fingerprint']);
      expect((await a.call('lan.connections') as List).single.containsKey('fingerprint'),isFalse);
      final peerB=a.connections.single['peerId'] as String;
      final peerA=b.connections.single['peerId'] as String;
      approve(a);approve(b);
      await waitFor(()=>state(a,'connected')&&state(b,'connected'));
      expect(await a.call('lan.peers'),[{'id':peerB,'name':'Computer'}]);
      expect(await b.call('lan.peers'),[{'id':peerA,'name':'Phone'}]);
      await a.close();await b.close();
      a=_Device(diskA);b=_Device(diskB);
      await a.start();await b.start();
      port=await listen(b);
      await connect(a,port,peerId:peerB);
      await waitFor(()=>state(a,'connected')&&state(b,'connected'));
      expect(a.connections.single['remembered'],isTrue);
      final id=a.connections.single['id'] as String;
      await a.call('lan.send',{'id':id,'data':{'hello':1}});
      await waitFor(()=>b.runtime.events.any((e)=>e['name']=='lan.message'));
      await a.api.forget(a.session,peerB);
      await waitFor(()=>a.connections.isEmpty && b.connections.isEmpty);
      expect(await a.call('lan.peers'),isEmpty);
      await connect(a,port);
      await waitFor(()=>state(a,'pending')&&state(b,'approving'));
      approve(a);
      await waitFor(()=>state(a,'connected')&&state(b,'connected'));
      await a.close();await b.close();
      // Device B was reset: A's pin must not authenticate its new key.
      diskB.clear();
      a=_Device(diskA);b=_Device(diskB);
      await a.start();await b.start();
      port=await listen(b);
      await connect(a,port,peerId:peerB);
      await waitFor(()=>a.runtime.events.any((e)=>e['name']=='lan.disconnected'));
      expect(a.connections,isEmpty);
      expect(a.runtime.events.any((e)=>e['name']=='lan.connected'),isFalse);
    }finally{await a.close();await b.close();}
  });
}
