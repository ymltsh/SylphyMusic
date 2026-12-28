import 'dart:ui' show Tristate;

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
  bool sourceChanging(String id) => changing;
  bool changing = false;
  void setChanging(bool value) {
    changing = value;
    notifyListeners();
  }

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
  for (final (miuix, material, brightness) in [
    (false, UiSurfaceMaterial.standard, Brightness.light),
    (true, UiSurfaceMaterial.standard, Brightness.dark),
    (true, UiSurfaceMaterial.liquidGlass, Brightness.dark),
    (true, UiSurfaceMaterial.standard, Brightness.light),
  ]) {
    testWidgets(
      'source management header actions: $miuix / ${material.name} / ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final app = _App();
        addTearDown(app.dispose);
        final calls = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness, useMaterial3: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(1.3)),
              child: MiuixTheme(
                data: brightness == Brightness.dark
                    ? MiuixThemeData.dark()
                    : MiuixThemeData.light(),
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
        expect(find.text('已连接的音乐源'), findsNothing);
        expect(find.text('1 个来源'), findsOneWidget);
        expect(find.text('Emby'), findsOneWidget);
        expect(find.text('https://music.example.invalid'), findsOneWidget);
        expect(find.text('已同步 42 首'), findsOneWidget);
        expect(find.text('查看曲库'), findsOneWidget);
        expect(find.text('已启用'), findsNothing);
        expect(find.text('已停用'), findsNothing);
        expect(find.byType(Switch), findsOneWidget);
        final semantics = tester.ensureSemantics();
        final enabled = tester.getSemantics(find.bySemanticsLabel('Emby 启用状态'));
        expect(
          enabled.getSemanticsData().flagsCollection.isToggled,
          Tristate.isTrue,
        );
        app.setChanging(true);
        await tester.pump();
        expect(find.text('处理中'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
        app.setChanging(false);
        await tester.pumpAndSettle();
        expect(find.text('处理中'), findsNothing);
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

        // The card keeps all original actions in their original rows.
        await tester.tap(find.text('查看曲库'));
        await tester.pumpAndSettle();
        expect(calls.last, 'browse');
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(calls.last, 'toggle');
        await tester.tap(find.byTooltip('更多来源操作'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(PopupMenuItem<String>, '编辑连接 / 重新登录'),
        );
        await tester.pumpAndSettle();
        expect(calls.last, 'edit');
        app.sources = const [
          SourceProfile(
            id: 'fixture',
            name: '家庭曲库',
            kind: SourceKind.emby,
            url: 'http://music.example.invalid',
            username: 'demo',
            enabled: false,
          ),
        ];
        app.setBusy(false);
        await tester.pumpAndSettle();
        expect(find.text('家庭曲库'), findsOneWidget);
        expect(find.text('http://music.example.invalid'), findsOneWidget);
        expect(find.text('Emby · 未加密连接'), findsOneWidget);
        expect(find.text('已启用'), findsNothing);
        expect(find.text('已停用'), findsNothing);
        final disabled = tester.getSemantics(
          find.bySemanticsLabel('家庭曲库 启用状态'),
        );
        expect(
          disabled.getSemanticsData().flagsCollection.isToggled,
          Tristate.isFalse,
        );

        // Multiple cards update count and retain the full URL and title in
        // their Text widgets while rendering one-line ellipsized entries.
        const longName = '家中服务器的长昵称与多地区音乐收藏';
        const longUrl =
            'https://music.example.invalid/very/long/path/to/private/library';
        app.sources = [
          ...app.sources,
          const SourceProfile(
            id: 'other',
            name: longName,
            kind: SourceKind.emby,
            url: longUrl,
            username: 'demo',
          ),
        ];
        app.sourceSyncMessages['other'] = '已同步 0 首';
        app.setBusy(false);
        await tester.pumpAndSettle();
        expect(find.text('2 个来源'), findsOneWidget);
        for (final text in [longName, longUrl]) {
          final widget = tester.widget<Text>(find.text(text));
          expect(widget.maxLines, 1);
          expect(widget.overflow, TextOverflow.ellipsis);
        }
        expect(find.byTooltip(longUrl), findsOneWidget);
        expect(tester.takeException(), isNull);
        final backLabel = MaterialLocalizations.of(
          tester.element(find.byType(AppBar)),
        ).backButtonTooltip;
        await tester.tap(find.byTooltip(backLabel));
        await tester.pumpAndSettle();
        expect(find.text('音乐源管理入口'), findsOneWidget);
        semantics.dispose();
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
