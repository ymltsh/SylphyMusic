import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/plugins/plugin_source_ui.dart';

void main() {
  const permissions = {
    'sources.configure',
    'sources.endpoint.probe',
    'sources.endpoint.route',
  };
  const manifest = {
    'kinds': ['emby'],
    'fields': [],
    'endpointMode': 'preferred',
  };

  test('preferred endpoint mode survives serialization', () {
    final editor = PluginSourceEditor.parse(manifest, permissions)!;
    expect(editor.preferredEndpoint, isTrue);
    expect(editor.toJson()['endpointMode'], 'preferred');
    expect(PluginSourceEditor.parse(editor.toJson(), permissions)!
        .preferredEndpoint, isTrue);
  });

  test('legacy source editor retains normal controls', () {
    final editor = PluginSourceEditor.parse({
      'kinds': ['emby'],
      'fields': [
        {'key': 'enabled', 'label': 'Enabled', 'type': 'boolean', 'default': false},
      ],
    }, {'sources.configure'})!;
    expect(editor.preferredEndpoint, isFalse);
    expect(editor.toJson().containsKey('endpointMode'), isFalse);
  });

  test('preferred mode requires probe and route permissions and no extra fields', () {
    expect(() => PluginSourceEditor.parse(manifest, {'sources.configure'}),
        throwsFormatException);
    expect(() => PluginSourceEditor.parse({
      ...manifest,
      'actions': {'check': 'Check'},
    }, permissions), throwsFormatException);
    expect(() => PluginSourceEditor.parse({
      ...manifest,
      'fields': [
        {'key': 'enabled', 'label': 'Enabled', 'type': 'boolean', 'default': false},
      ],
    }, permissions), throwsFormatException);
    expect(() => PluginSourceEditor.parse({
      ...manifest, 'endpointMode': 'unknown',
    }, permissions), throwsFormatException);
  });
}
