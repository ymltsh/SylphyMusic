import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_peer_trust.dart';

void main(){
  test('device identity survives restart; plugin consent remains separate',()async{
    final data=<String,String>{};
    PluginPeerTrust store()=>PluginPeerTrust.withStorage(readSeed:()async=>data['seed'],writeSeed:(v)async{data['seed']=v;},readPins:(id)async=>data[id],writePins:(id,v)async{data[id]=v;});
    final a=await store().identity();
    final b=await PluginPeerTrust.withStorage(readSeed:()async=>null,writeSeed:(_)async{},readPins:(_)async=>null,writePins:(_,__)async{}).identity();
    expect(a.id,isNot(b.id));
    expect((await store().identity()).id,a.id);
    final hello=await a.hello('purpose','fresh',true);
    expect(await PluginPeerIdentity.verify(Map<String,dynamic>.from(hello),'purpose','fresh',true),a.id);
    await expectLater(PluginPeerIdentity.verify(Map<String,dynamic>.from({...hello,'name':'other'}),'purpose','fresh',true),throwsA(isA<Exception>()));
    for(final proof in [('purpose','other',true),('purpose','fresh',false),('other','fresh',true)]){
      await expectLater(PluginPeerIdentity.verify(Map<String,dynamic>.from(hello),proof.$1,proof.$2,proof.$3),throwsA(isA<Exception>()));
    }
    await store().remember('a.test',b.id,'Computer',()=>true);
    expect(await store().trusted('a.test',b.id),isTrue);
    expect(await store().trusted('b.test',a.id),isFalse);
    await store().forget('a.test',b.id);
    expect(await store().trusted('a.test',b.id),isFalse);
    await store().clear('a.test');
    expect((await store().identity()).id,a.id);
    for(var i=0;i<24;i++){
      await store().remember('a.test',i.toRadixString(16).padLeft(64,'0'),'Device $i',()=>true);
    }
    expect(await store().peers('a.test'),hasLength(24));
    expect(await store().peers('a.test',offset:20,limit:10),hasLength(4));
  });
}
