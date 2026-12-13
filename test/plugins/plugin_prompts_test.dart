import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_prompts.dart';

void main(){
  testWidgets('requests are bounded, session owned and asynchronously answered',(tester)async{
    final host=PluginHost();
    final results=<JsonObject>[];
    final prompts=PluginPrompts((_,result)=>results.add(result));
    prompts.register(host);
    final a=host.open('test.a',{'ui.prompt'}),b=host.open('test.b',{'ui.prompt'});
    final denied=host.open('test.denied',{});
    await expectLater(host.invoke(denied,'ui.prompt',{'title':'Test'}),throwsA(isA<PluginException>()));
    final created=await host.invoke(a,'ui.prompt',{'title':'Test','fields':[{'key':'name','label':'Name','type':'text','default':''}]}) as Map;
    final prompt=prompts.pending.single;
    expect(created['id'],prompt.id);
    await expectLater(host.invoke(a,'ui.prompt',{'title':'Again'}),throwsA(isA<PluginException>()));
    await expectLater(host.invoke(b,'ui.prompt.cancel',{'id':prompt.id}),throwsA(isA<PluginException>()));
    expect(prompts.respond(prompt,accepted:true,values:{'name':'Example'}),isTrue);
    expect(results.single,{'id':prompt.id,'status':'accepted','values':{'name':'Example'}});
    expect(prompts.respond(prompt,accepted:false),isFalse);
    final stale=prompts.create(a,{'title':'Stale'});
    host.revoke(a);
    expect(prompts.respond(stale,accepted:false),isFalse);
    prompts.create(b,{'title':'Expires'});
    await tester.pump(const Duration(minutes:5));
    expect(results.last['status'],'expired');
    expect(prompts.pending,isEmpty);
    prompts.dispose();
    host.close();
  });
}
