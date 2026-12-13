import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_store.dart';

Map<String, Object?> manifest(List<String> permissions) => {
  'id': 'example.menus', 'name': 'Example', 'version': '1.0.0',
  'apiVersion': pluginApiVersion, 'permissions': permissions,
  'commands': {'example.send': 'Send'},
  'ui': {'playerActions': ['example.send'], 'trackActions': ['example.send']},
};

void main() {
  test('native menu contributions require explicit declarations', () {
    expect(() => PluginManifest.parse(manifest([])), throwsFormatException);
    expect(() => PluginManifest.parse(manifest(['ui.contribute'])), throwsFormatException);
    final parsed = PluginManifest.parse(manifest(['ui.contribute', 'library.read']));
    expect(parsed.ui.playerActions, ['example.send']);
    expect(parsed.ui.trackActions, ['example.send']);
    expect(PluginManifest.parse(parsed.toJson()).ui.trackActions, ['example.send']);
  });

  test('unregistered or duplicate contributions are rejected', () {
    final raw = manifest(['ui.contribute', 'library.read']);
    expect(() => PluginManifest.parse({...raw, 'ui': {'playerActions': ['missing']}}), throwsFormatException);
    expect(() => PluginManifest.parse({...raw, 'ui': {'trackActions': ['example.send', 'example.send']}}), throwsFormatException);
  });
}
