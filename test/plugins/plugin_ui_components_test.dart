import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/plugins/plugin_ui.dart';
import 'package:sylphy_music/ui/plugin_ui_components.dart';

void main() {
  test('legacy models need no blocks', () {
    expect(PluginPageModel.parse({'text': ['hello']}).blocks, isEmpty);
  });

  test('bounded preset schema rejects unknown or unsafe shapes', () {
    for (final invalid in [
      {'type': 'webview', 'url': 'https://example.org'},
      {'type': 'status', 'label': 'State', 'value': 'OK', 'tone': 'fake'},
      {'type': 'status', 'label': 'State', 'value': 'OK', 'action': 'run'},
      {'type': 'progress', 'label': 'Work', 'progress': 1.1},
      {'type': 'section', 'label': ''},
    ]) {
      expect(() => PluginPageModel.parse({'blocks': [invalid]}), throwsFormatException);
    }
    expect(() => PluginPageModel.parse({
      'blocks': List.filled(25, {'type': 'divider'}),
    }), throwsFormatException);
  });

  testWidgets('renders reusable blocks with native theme', (tester) async {
    final model = PluginPageModel.parse({
      'blocks': [
        {'type': 'section', 'label': 'Connection'},
        {'type': 'status', 'label': 'Current', 'value': 'Primary', 'tone': 'success'},
        {'type': 'keyValue', 'label': 'Version', 'value': '1.0'},
        {'type': 'notice', 'value': 'Ready'},
        {'type': 'progress', 'label': 'Sync', 'progress': 0.5},
        {'type': 'divider'},
      ],
    });
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: Column(children: [
        for (final block in model.blocks) PluginPresentationBlock(block: block),
      ]),
    )));
    expect(find.text('Primary'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator)).value, 0.5);
    expect(tester.takeException(), isNull);
  });
}
