import 'package:flutter_test/flutter_test.dart';

import '../../lib/plugins/plugin_store.dart';

void main() {
  test('approvals persist independently from declarations', () {
    final manifest = PluginManifest.parse({
      'id': 'example.test', 'name': 'Example', 'version': '1.0.0',
      'apiVersion': pluginApiVersion,
      'permissions': ['player.read', 'player.control'],
    });
    final record = InstalledPlugin(
      manifest: manifest, digest: List.filled(64, 'a').join(), enabled: true,
    );
    expect(record.grantedPermissions, manifest.permissions);
    final restricted = record.withGrantedPermissions({'player.read'});
    expect(restricted.manifest.permissions, contains('player.control'));
    expect(restricted.withEnabled(false).grantedPermissions, {'player.read'});
    expect(restricted.withValues({}).grantedPermissions, {'player.read'});
    expect(restricted.withExtensions({}).grantedPermissions, {'player.read'});
    expect(restricted.snapshot().grantedPermissions, {'player.read'});
    expect(InstalledPlugin.parse(restricted.toJson()).grantedPermissions, {'player.read'});
    expect(InstalledPlugin.parse(record.withGrantedPermissions({}).toJson()).grantedPermissions, isEmpty);
    final legacy = record.toJson()..remove('grantedPermissions');
    expect(InstalledPlugin.parse(legacy).grantedPermissions, manifest.permissions);
    expect(() => InstalledPlugin.parse({...legacy, 'grantedPermissions': ['network.access']}), throwsFormatException);
    expect(() => InstalledPlugin.parse({...legacy, 'grantedPermissions': null}), throwsFormatException);
  });
}
