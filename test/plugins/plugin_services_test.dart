import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_services.dart';

void main(){
  test('exports require permission; provider chooses public or restricted access',(){
    expect(()=>parseServiceExports({'test':['a.b']},{}),throwsFormatException);
    final exports=parseServiceExports({'test':['*']},{'services.provide'});
    expect(exports['test'],{'*'});
    final host=PluginHost();
    final owner=host.open('test.provider',{'services.provide'});
    expect(PluginServiceEndpoint(owner,exports).allows('test','any.client'),isTrue);
    host.close();
    expect(parseServiceExports({'test':['a.b']},{'services.provide'})['test'],{'a.b'});
  });
  test('tickets do not wait for provider, replies are scoped and revoked work is suppressed',()async{
    final host=PluginHost();
    final a=host.open('test.a',{'services.call'});
    final b=host.open('test.b',{'services.provide'});
    final c=host.open('test.c',{'services.call'});
    final gate=Completer<Object?>();
    final reply=Completer<JsonObject>();
    final broker=PluginServices((id)=>id==b.id?PluginServiceEndpoint(b,{'echo':{a.id}}):null,
      (target,name,payload,valid)async{
        expect(target,b);expect(name,'service.echo');expect(payload['caller'],a.id);
        final result=await gate.future;
        if(!valid())throw const PluginException('cancelled');
        return result;
      },(owner,result){expect(owner,a);reply.complete(result);});
    broker.register(host);
    try{
      expect(await host.invoke(c,'services.list',{'pluginId':b.id}),isEmpty);
      await expectLater(host.invoke(c,'services.request',{'pluginId':b.id,'service':'echo'}),throwsA(isA<PluginException>()));
      final result=await host.invoke(a,'services.request',{'pluginId':b.id,'service':'echo','payload':1}) as Map;
      expect(reply.isCompleted,isFalse);
      await expectLater(host.invoke(c,'services.cancel',{'id':result['id']}),throwsA(isA<PluginException>()));
      gate.complete(2);
      expect(await reply.future,{'id':result['id'],'status':'ok','value':2});
    }finally{host.close();}
  });
  test('revocation cancels a request even when provider has not returned',()async{
    final host=PluginHost(), gate=Completer<Object?>();
    final a=host.open('test.a',{'services.call'}),b=host.open('test.b',{'services.provide'});
    final results=<JsonObject>[];
    PluginServices((id)=>PluginServiceEndpoint(b,{'echo':{a.id}}),
      (_,__,___,____)=>gate.future,(_,r)=>results.add(r)).register(host);
    final result=await host.invoke(a,'services.request',{'pluginId':b.id,'service':'echo'}) as Map;
    host.revoke(b);
    expect(results,[{'id':result['id'],'status':'unavailable'}]);
    gate.complete('late');
    await Future<void>.delayed(Duration.zero);
    expect(results,hasLength(1));
    host.close();
  });
}
