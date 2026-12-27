import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/app_controller.dart';
import 'package:sylphy_music/core/appearance.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/plugins/plugin_service.dart';
import 'package:sylphy_music/ui/design_system/iconography.dart';
import 'package:sylphy_music/ui/design_system/miuix_adaptive.dart';
import 'package:sylphy_music/ui/music_sources_panel.dart';

class _Appearance extends ChangeNotifier implements Appearance {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Plugins extends ChangeNotifier implements PluginService {
  @override
  bool sourceProviderAvailable(SourceProfile profile) => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _App extends ChangeNotifier implements SylphyApp {
  @override
  final appearance = _Appearance();
  @override
  final plugins = _Plugins();
  @override
  List<SourceProfile> sources = const [
    SourceProfile(
      id: 'fixture',
      name: 'Emby',
      kind: SourceKind.emby,
      url: 'https://music.example.invalid',
      username: 'demo',
    ),
  ];
  @override
  final sourceSyncMessages = <String, String>{'fixture': '已同步 42 首'};
  @override
  bool sourceSyncing(String id) => false;
  @override
  bool sourceChanging(String id) => false;
  @override
  bool busy = false;
  void setBusy(bool value) {
    busy = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void dispose() {
    appearance.dispose();
    plugins.dispose();
    super.dispose();
  }
}

void main() {
  for (final (miuix, material) in [
    (false, UiSurfaceMaterial.standard),
    (true, UiSurfaceMaterial.standard),
    (true, UiSurfaceMaterial.liquidGlass),
  ]) {
    testWidgets('source management header actions: $miuix / ${material.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = _App();
      addTearDown(app.dispose);
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: MiuixTheme(
              data: MiuixThemeData.dark(),
              child: SylphyMiuixStyle(
                active: miuix,
                child: SylphyIconScope(
                  family: UiIconFamily.material,
                  surfaceMaterial: material,
                  child: child!,
                ),
              ),
            ),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => MusicSourcesPanel(
                      app: app,
                      onAdd: () {
                        calls.add('add');
                        Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              appBar: AppBar(),
                              body: const Text('connection route'),
                            ),
                          ),
                        );
                      },
                      onSyncAll: () => calls.add('sync'),
                      onImportFiles: () => calls.add('files'),
                      onImportFolder: () => calls.add('folder'),
                      onSelect: (_) => calls.add('browse'),
                      onAction: (_, action) async => calls.add(action),
                    ),
                  ),
                ),
                child: const Text('音乐源管理入口'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('音乐源管理入口'));
      await tester.pumpAndSettle();
      final sync = find.byTooltip('同步全部');
      final add = find.byTooltip('添加音乐来源');
      expect(sync, findsOneWidget);
      expect(add, findsOneWidget);
      expect(find.text('已连接的音乐源'), findsOneWidget);
      expect(find.text('1 个来源'), findsOneWidget);
      expect(find.text('Emby'), findsWidgets);
      for (final title in ['添加来源', '导入文件', '添加文件夹', '同步全部']) {
        expect(find.text(title), findsNothing);
      }
      final rect = tester.getRect(find.byType(AppBar));
      expect(rect.contains(tester.getCenter(sync)), isTrue);
      expect(rect.contains(tester.getCenter(add)), isTrue);
      await tester.tap(sync);
      await tester.pumpAndSettle();
      expect(calls, ['sync']);
      for (final (label, result) in [
        ('导入文件', 'files'),
        ('添加文件夹', 'folder'),
        ('添加来源', 'add'),
      ]) {
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(find.text('添加来源'), findsOneWidget);
        expect(find.text('导入文件'), findsOneWidget);
        expect(find.text('添加文件夹'), findsOneWidget);
        await tester.tap(find.widgetWithText(MenuItemButton, label));
        await tester.pumpAndSettle();
        expect(calls.last, result);
        expect(find.text('添加来源'), findsNothing);
      }
      expect(find.text('connection route'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MusicSourcesPanel), findsOneWidget);
      expect(calls, ['sync', 'files', 'folder', 'add']);

      // A busy operation can begin even after a glass popup has opened.
      await tester.tap(add);
      await tester.pumpAndSettle();
      app.setBusy(true);
      await tester.pumpAndSettle();
      final file = find.widgetWithText(MenuItemButton, '导入文件');
      if (file.evaluate().isNotEmpty) {
        await tester.tap(file, warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(calls, ['sync', 'files', 'folder', 'add']);
      await tester.tapAt(const Offset(5, 550));
      await tester.pumpAndSettle();
      await tester.tap(sync, warnIfMissed: false);
      await tester.tap(add, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('添加来源'), findsNothing);
      expect(calls, ['sync', 'files', 'folder', 'add']);
      app.setBusy(false);
      await tester.pumpAndSettle();
      await tester.tap(sync);
      await tester.pumpAndSettle();
      expect(calls.last, 'sync');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
