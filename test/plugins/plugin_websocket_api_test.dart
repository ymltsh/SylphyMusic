import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_network_scope.dart';
import '../../lib/plugins/plugin_websocket_api.dart';

void main() {
  test('scoped socket exchanges data, rejects foreign handles, revokes transport', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final serverClosed = Completer<void>();
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request,
        compression: CompressionOptions.compressionOff);
      socket.listen(socket.add, onDone: () { if (!serverClosed.isCompleted) serverClosed.complete(); },
        onError: (Object _) { if (!serverClosed.isCompleted) serverClosed.complete(); });
    });
    final host = PluginHost();
    final received = Completer<JsonObject>();
    PluginWebSocketApi((owner, name, data) async {
      if (name == 'network.websocket.message' && !received.isCompleted) received.complete(data);
    }).register(host);
    final url = 'ws://127.0.0.1:${server.port}';
    final owner = host.open('owner', {'network.websocket'}, networkOrigins: PluginNetworkScope.parse([url]));
    final other = host.open('other', {'network.websocket'}, networkOrigins: PluginNetworkScope.parse([url]));
    final broad = host.open('broad', {'network.websocket'});
    final denied = host.open('denied', {'network.access'}, networkOrigins: PluginNetworkScope.parse([url]));
    final empty = host.open('empty', {'network.websocket'}, networkOrigins: {});
    try {
      for (final session in [broad, denied, empty]) {
        await expectLater(host.invoke(session, 'network.websocket.open', {'url':url}), throwsA(isA<PluginException>()));
      }
      final result = await host.invoke(owner, 'network.websocket.open', {'url':url}) as Map;
      final id = result['id'];
      await expectLater(host.invoke(owner, 'network.websocket.send', {
        'id':id,'text':List.filled(PluginWebSocketApi.maxMessageBytes + 1, 'a').join(),
      }), throwsA(isA<PluginException>()));
      await expectLater(host.invoke(other, 'network.websocket.send', {'id':id,'text':'foreign'}), throwsA(isA<PluginException>()));
      expect(await host.invoke(owner, 'network.websocket.send', {'id':id,'text':'hello'}), isTrue);
      expect(await received.future.timeout(const Duration(seconds:5)), {'id':id,'text':'hello'});
      host.revoke(owner);
      await serverClosed.future.timeout(const Duration(seconds:5));
    } finally { host.close(); await server.close(force:true); }
  });

  test('upgrade redirects are not followed, including with explicit grant', () async {
    final target = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final source = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var reached = false;
    target.listen((r) { reached = true; r.response.close(); });
    source.listen((r) {
      r.response.statusCode = 302;
      r.response.headers.set('Location', 'http://127.0.0.1:${target.port}/');
      r.response.close();
    });
    final host = PluginHost();
    PluginWebSocketApi((_,__,___) async {}).register(host);
    final url = 'ws://127.0.0.1:${source.port}';
    final session = host.open('test', {'network.websocket'}, networkOrigins: PluginNetworkScope.parse([url]));
    try {
      await expectLater(host.invoke(session, 'network.websocket.open', {'url':url}), throwsA(isA<PluginException>()));
      expect(reached, isFalse);
    } finally { host.close(); await source.close(force:true); await target.close(force:true); }
  });
}
