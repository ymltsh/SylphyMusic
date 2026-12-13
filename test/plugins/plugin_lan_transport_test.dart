import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../lib/plugins/plugin_host.dart';
import '../../lib/services/device_transfer_transport.dart';

void main() {
  test('session-owned resources close exactly once on revocation', () {
    final host = PluginHost();
    final session = host.open('example.lan', {'network.tcp'});
    var closed = 0;
    session.onRevoke(() { closed++; });
    final remove = session.onRevoke(() { closed += 100; });
    remove();
    host.revoke(session);
    host.revoke(session);
    expect(closed, 1);
    session.onRevoke(() { closed++; });
    expect(closed, 2);
  });

  test('shared device-transfer handshake and bidirectional approval', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final accepted = server.first;
    final client = await Socket.connect(InternetAddress.loopbackIPv4, server.port);
    final peer = await accepted;
    TransferSession? a, b;
    try {
      final sessions = await Future.wait([
        TransferSession.connect(client, purpose: 'SylphyMusic-device-transfer-test'),
        TransferSession.accept(peer, purpose: 'SylphyMusic-device-transfer-test'),
      ]);
      a = sessions[0];
      b = sessions[1];
      expect(a.code, b.code);
      expect(a.code, hasLength(32));
      await Future.wait([a.approve(), b.approve()]);
      await a.send({'type': 'message', 'data': 'hello'});
      expect(await b.receive(maxBytes: 2048), {'type': 'message', 'data': 'hello'});
    } finally {
      await a?.close();
      await b?.close();
      client.destroy();
      peer.destroy();
      await server.close();
    }
  });
}
