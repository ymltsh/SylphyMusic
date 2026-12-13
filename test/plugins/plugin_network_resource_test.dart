import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/data/app_db.dart';
import '../../lib/plugins/plugin_capabilities.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_network_scope.dart';
import '../../lib/plugins/plugin_resources.dart';

void main() {
  test('large HTTP responses use bounded resources and separate origin grants', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4,0);
    server.listen((req) async {
      if (req.uri.path == '/large') {
        req.response.contentLength=PluginResources.resourceLimit+1;
        await req.response.close().catchError((Object _) {});
        return;
      }
      req.response.headers.contentType=ContentType.binary;
      req.response.add(List.filled(256*1024,42));
      await req.response.close();
    });
    final root=await Directory.systemTemp.createTemp('plugin-http-resource-');
    final host=PluginHost(), resources=PluginResources();
    resources.register(host);
    PluginCapabilities(AppDb(root)).register(host,resources:resources);
    final url='http://127.0.0.1:${server.port}';
    final origins=PluginNetworkScope.parse([url]);
    final a=host.open('test.a',{'network.download'},networkOrigins:origins);
    final b=host.open('test.b',{'network.access'},networkOrigins:origins);
    final broad=host.open('test.c',{'network.download'});
    try {
      await expectLater(host.invoke(b,'network.requestResource',{'url':url}),throwsA(isA<PluginException>()));
      await expectLater(host.invoke(broad,'network.requestResource',{'url':url}),throwsA(isA<PluginException>()));
      await expectLater(host.invoke(b,'network.request',{'url':url}),throwsA(isA<PluginException>()));
      final result=await host.invoke(a,'network.requestResource',{'url':url}) as Map;
      final item=result['resource'] as Map;
      expect(result['status'],200);
      expect(item['bytes'],256*1024);
      expect(item['sealed'],true);
      expect((await host.invoke(a,'resource.read',{'id':item['id']}) as Map)['bytes'],65536);
      await expectLater(host.invoke(a,'network.requestResource',{'url':'$url/large'}),throwsA(isA<PluginException>()));
      expect(resources.list(a),hasLength(1));
      host.revoke(a);
      expect(resources.list(a),isEmpty);
    } finally {host.close();await server.close(force:true);await root.delete(recursive:true);}
  });
}
