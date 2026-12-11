import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/plugins/plugin_host.dart';
import 'package:sylphy_music/plugins/endpoint_overrides.dart';

void main() {
  test('permissions are session-bound; revocation rejects future calls', () async {
    final host = PluginHost();
    host.register('sources.read', (_, __) async => 'ok', permission: 'sources.read');
    final denied = host.open('denied', {});
    final allowed = host.open('allowed', {'sources.read'});
    await expectLater(host.invoke(denied, 'sources.read', {}), throwsA(isA<PluginException>()));
    expect(await host.invoke(allowed, 'sources.read', {}), 'ok');
    host.revoke(allowed);
    await expectLater(host.invoke(allowed, 'sources.read', {}), throwsA(isA<PluginException>()));
    host.close();
  });

  test('timeout marks cancellation and keeps underlying work charged', () async {
    final host = PluginHost(maxConcurrentCalls: 1);
    final finish = Completer<Object?>();
    late PluginCall captured;
    host.register('slow', (call, _) { captured = call; return finish.future; },
      timeout: const Duration(milliseconds: 10));
    final session = host.open('test', {});
    await expectLater(host.invoke(session, 'slow', {}), throwsA(isA<PluginException>()));
    expect(captured.cancelled, isTrue);
    await expectLater(host.invoke(session, 'slow', {}), throwsA(isA<PluginException>()));
    host.revoke(session);
    expect(() => host.open('test', {}), throwsStateError);
    finish.complete(null);
    await Future<void>.delayed(Duration.zero);
    expect(host.open('test', {}).active, isTrue);
    host.close();
  });

  test('endpoint fallback, ownership and stale revisions', () {
    final overrides = EndpointOverrides();
    final original = Uri.parse('http://nas.local/music');
    final external = Uri.parse('https://example.org/music');
    expect(overrides.resolve('s', original), original);
    expect(overrides.commit(sourceId: 's', owner: 'a', expectedRevision: 0, verifiedEndpoint: external), isTrue);
    expect(overrides.resolve('s', original), external);
    expect(overrides.commit(sourceId: 's', owner: 'b', expectedRevision: 1, verifiedEndpoint: original), isFalse);
    overrides.releaseOwner('a');
    expect(overrides.resolve('s', original), original);
    expect(overrides.commit(sourceId: 's', owner: 'a', expectedRevision: 1, verifiedEndpoint: external), isFalse);
  });
}
