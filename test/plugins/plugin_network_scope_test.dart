import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_network_scope.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_store.dart';

void main() {
  test('origin policy matches exact scheme, host and effective port', () {
    final scope = PluginNetworkScope.parse(['https://EXAMPLE.test:443/']);
    expect(PluginNetworkScope.allows(scope, Uri.parse('https://example.test/path?q=1')), isTrue);
    for (final url in ['http://example.test', 'https://sub.example.test',
      'https://example.test:444', 'https://example.test.evil.test',
      'https://user@example.test', 'https://example.test/#fragment']) {
      expect(PluginNetworkScope.allows(scope, Uri.parse(url)), isFalse);
    }
    expect(PluginNetworkScope.allows({}, Uri.parse('https://example.test')), isFalse);
    expect(PluginNetworkScope.allows(null, Uri.parse('http://127.0.0.1:8080')), isTrue);
  });
  test('invalid origins fail closed', () {
    for (final raw in [['https://*.example.test'], ['https://example.test/path'],
      ['https://example.test?token=a'], ['ftp://example.test'], ['https://u:p@example.test'],
      ['https://example.test:99999'], 'https://example.test']) {
      expect(() => PluginNetworkScope.parse(raw), throwsFormatException);
    }
  });
  test('session snapshots and rollback cannot widen a restricted grant', () {
    final scope = PluginNetworkScope.parse(['https://example.test'])!;
    final host = PluginHost();
    final session = host.open('scope.test', {'network.access'}, networkOrigins: scope);
    expect(session.networkOrigins, scope);
    expect(() => session.networkOrigins!.clear(), throwsUnsupportedError);
    expect(PluginNetworkScope.intersect(scope, null), scope);
    expect(PluginNetworkScope.intersect(null, {}), isEmpty);
    host.revoke(session);
    expect(session.active, isFalse);
  });
  test('installed record preserves empty and explicit scopes through copies', () {
    final manifest = PluginManifest.parse({'id':'scope.test','name':'Scope',
      'version':'1.0.0','apiVersion':pluginApiVersion,'permissions':['network.access']});
    final record = InstalledPlugin(manifest:manifest, digest:List.filled(64,'a').join(), enabled:true);
    expect(record.networkOrigins, isNull);
    final restricted = record.withGrantedPermissions({'network.access'}, origins:{}, replaceOrigins:true);
    expect(InstalledPlugin.parse(restricted.toJson()).networkOrigins, isEmpty);
    expect(restricted.withEnabled(false).networkOrigins, isEmpty);
    expect(restricted.snapshot().networkOrigins, isEmpty);
  });
}
