import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_peer_trust.dart';

void main(){
  test('identity survives restart, isolated by plugin and proves fresh transcript and role',()async{
    final data=<String,String>{};
    PluginPeerTrust store()=>PluginPeerTrust(read:(id)async=>data[id],write:(id,value)async{if(value==null){data.remove(id);}else{data[id]=value;}});
    final a=await store().identity('a.test'),b=await store().identity('b.test');
    expect(a.id,isNot(b.id));
    expect((await store().identity('a.test')).id,a.id);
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
    expect((await store().identity('a.test')).id,isNot(a.id));
  });
}
