import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/services/api_settings.dart';
import 'package:sylphy_music/ui/llm_model_settings_ui.dart';

const _longModel =
    'provider/long-model-name-with-many-segments-for-narrow-mobile-screens';
const _current = SavedLlmModel(
  'current',
  '当前使用的模型',
  LlmEndpoint(
    'https://provider.example/v1/chat/completions',
    _longModel,
    keyId: 'example-reference',
  ),
);

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
}

Widget _host(Future<void> Function(BuildContext) open, {double scale = 1}) =>
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => open(context),
            child: const Text('打开'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('320dp editor uses full width and saves with the keyboard up', (
    tester,
  ) async {
    _setViewport(tester, const Size(320, 640));
    LlmModelEdit? result;
    await tester.pumpWidget(
      _host((context) async {
        result = await showLlmModelEditor(context, initial: _current);
      }, scale: 1.5),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    final url = find.widgetWithText(TextFormField, '接口地址');
    expect(tester.getSize(url).width, 288);
    await tester.enterText(url, 'https://new.example/v1/chat/completions');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('保存')).bottom, lessThanOrEqualTo(360));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(result?.url, 'https://new.example/v1/chat/completions');
    expect(result?.model, _longModel);
    expect(result?.token, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('360dp large-text picker scrolls and selects a long model', (
    tester,
  ) async {
    _setViewport(tester, const Size(360, 640));
    String? result;
    final models = [
      _current,
      for (var i = 0; i < 22; i++)
        SavedLlmModel(
          'model-$i',
          '为小屏设备验证名称换行的长名称模型 $i',
          const LlmEndpoint(
            'https://provider.example/v1/chat/completions',
            _longModel,
          ),
        ),
    ];
    await tester.pumpWidget(
      _host((context) async {
        result = await showLlmModelPicker(
          context,
          title: '轻需求 · 备用模型',
          models: models,
          selectedId: null,
          disabledId: 'current',
          backup: true,
        );
      }, scale: 1.5),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    final disabled = find.byKey(const ValueKey('llm-model-option-current'));
    expect(tester.widget<ListTile>(disabled).enabled, isFalse);
    final last = find.byKey(const ValueKey('llm-model-option-model-21'));
    await tester.scrollUntilVisible(last, 450);
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(last), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(last.hitTestable(), findsOneWidget);
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(result, 'model-21');
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide window keeps a bounded editor dialog', (tester) async {
    _setViewport(tester, const Size(1280, 800));
    await tester.pumpWidget(
      _host((context) async {
        await showLlmModelEditor(context);
      }),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(TextFormField, '接口地址')).width,
      544,
    );
    expect(tester.takeException(), isNull);
  });
}
