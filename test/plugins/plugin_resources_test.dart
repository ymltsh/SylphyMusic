import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_resources.dart';

void main() {
  test('bounded binary handles are isolated and sealed', () async {
    final host=PluginHost(), resources=PluginResources();
    resources.register(host);
    final a=host.open('test.a',{}), b=host.open('test.b',{});
    try {
      final item=await host.invoke(a,'resource.create',{'name':'data.bin'}) as Map;
      final id=item['id'];
      await host.invoke(a,'resource.append',{'id':id,'base64':base64Encode(List.filled(65536,7))});
      await host.invoke(a,'resource.append',{'id':id,'base64':base64Encode([8,9])});
      final part=await host.invoke(a,'resource.read',{'id':id,'offset':65535,'limit':2}) as Map;
      expect(base64Decode(part['base64'] as String),[7,8]);
      expect(part['nextOffset'],65537);
      await expectLater(host.invoke(b,'resource.read',{'id':id}),throwsA(isA<PluginException>()));
      await host.invoke(a,'resource.seal',{'id':id});
      await expectLater(host.invoke(a,'resource.append',{'id':id,'base64':'AA=='}),throwsA(isA<PluginException>()));
      expect(resources.export(a,id as String).length,65538);
      host.revoke(a);
      expect(resources.list(a),isEmpty);
      final next=host.open('test.a',{});
      await expectLater(host.invoke(next,'resource.read',{'id':id}),throwsA(isA<PluginException>()));
    } finally {host.close();}
  });

  test('ingestion is atomic and quotas are released on close', () async {
    final host=PluginHost(), resources=PluginResources();
    final owner=host.open('test.a',{});
    try {
      final first=await resources.ingest(owner,Stream.value(List.filled(PluginResources.resourceLimit,1)),name:'a.bin',kind:'test');
      await resources.ingest(owner,Stream.value(List.filled(PluginResources.resourceLimit,2)),name:'b.bin',kind:'test');
      await expectLater(resources.ingest(owner,Stream.value([3]),name:'c.bin',kind:'test'),throwsA(isA<PluginException>()));
      expect(resources.list(owner),hasLength(2));
      resources.close(owner,first['id'] as String);
      await resources.ingest(owner,Stream.value([3]),name:'c.bin',kind:'test');
      expect(resources.list(owner),hasLength(2));
      await expectLater(resources.ingest(owner,Stream.value(List.filled(PluginResources.resourceLimit+1,0)),name:'big.bin',kind:'test'),throwsA(isA<PluginException>()));
      expect(resources.list(owner),hasLength(2));
    } finally {host.close();}
  });
}
