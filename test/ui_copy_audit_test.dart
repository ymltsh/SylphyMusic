import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/app_controller.dart';
import 'package:sylphy_music/core/appearance.dart';
import 'package:sylphy_music/core/listening_report.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/core/player_layout_store.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/data/listening_report_repository.dart';
import 'package:sylphy_music/data/rp_user_profile_repository.dart';
import 'package:sylphy_music/plugins/plugin_playback_target.dart';
import 'package:sylphy_music/plugins/plugin_service.dart';
import 'package:sylphy_music/services/api_settings.dart';
import 'package:sylphy_music/services/diagnostic_logs.dart';
import 'package:sylphy_music/services/listening_analytics.dart';
import 'package:sylphy_music/services/playback.dart';
import 'package:sylphy_music/ui/app_theme.dart';
import 'package:sylphy_music/ui/design_system/miuix_theme_scope.dart';
import 'package:sylphy_music/ui/listening_report_page.dart';
import 'package:sylphy_music/ui/settings_page.dart';

import 'support/memory_vault.dart';

class _Playback extends ChangeNotifier implements PlaybackCoordinator {
  @override
  Listenable get viewState => this;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Target extends ChangeNotifier implements PluginPlaybackTarget {
  @override
  Listenable get viewState => this;
  @override
  Track? get current => null;
  @override
  bool get remote => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Layouts extends ChangeNotifier implements PlayerLayoutStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Plugins extends ChangeNotifier implements PluginService {
  @override
  bool get hasTools => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Analytics implements ListeningAnalytics {
  @override
  bool enabled = true;
  int toggleCalls = 0;
  int clearCalls = 0;
  @override
  Future<void> flush() async {}
  @override
  Future<void> setEnabled(bool value) async {
    toggleCalls++;
    enabled = value;
  }

  @override
  Future<void> clearReports() async {
    clearCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Reports implements ListeningReportRepository {
  @override
  Future<ListeningReport> load(ListeningRange range) async => ListeningReport(
    range: range,
    trackCount: 1,
    plays: 3,
    listenedMs: 60000,
    buckets: const [ListeningBucket('1', 30000), ListeningBucket('2', 30000)],
    tracks: const [],
    artists: const [],
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Profile implements RpUserProfileRepository {
  @override
  Future<RpUserProfile> read() async =>
      const RpUserProfile(preferredName: '测试');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _App extends ChangeNotifier implements SylphyApp {
  _App(this.appearance, this.apiSettings, Directory directory)
    : diagnostics = DiagnosticLogs(directory);
  @override
  final Appearance appearance;
  @override
  final ApiSettings apiSettings;
  @override
  final DiagnosticLogs diagnostics;
  @override
  final playback = _Playback();
  @override
  final playbackTarget = _Target();
  @override
  final playerLayouts = _Layouts();
  @override
  final plugins = _Plugins();
  @override
  final _Analytics listeningAnalytics = _Analytics();
  @override
  final listeningReports = _Reports();
  @override
  final userProfile = _Profile();
  @override
  bool get busy => false;
  @override
  bool cloudFavoritesByDefault = false;
  @override
  int autoSyncMinutes = 360;
  @override
  bool autoSyncNotice = false;
  int favoriteCalls = 0;
  @override
  Future<void> setCloudFavoritesByDefault(bool value) async {
    favoriteCalls++;
    cloudFavoritesByDefault = value;
    notifyListeners();
  }

  @override
  Future<void> setAutoSyncNotice(bool value) async {
    autoSyncNotice = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void dispose() {
    playback.dispose();
    playbackTarget.dispose();
    playerLayouts.dispose();
    plugins.dispose();
    super.dispose();
  }
}

Future<_App> fixture(WidgetTester tester, {bool miuix = false}) async {
  late Directory directory;
  late AppDb db;
  late Appearance appearance;
  late ApiSettings api;
  late _App app;
  await tester.runAsync(() async {
    directory = await Directory.systemTemp.createTemp('sylphy-ui-copy-');
    db = AppDb(directory);
    await db.open();
    appearance = Appearance(db);
    await appearance.initialize();
    await appearance.setUiStyle(miuix ? UiStyle.miuix : UiStyle.material3);
    api = ApiSettings(db, vault: MemoryVault());
    await api.initialize();
    app = _App(appearance, api, directory);
  });
  addTearDown(() async {
    app.dispose();
    api.dispose();
    await appearance.shutdown();
    await db.close();
    await directory.delete(recursive: true);
  });
  tester.view.physicalSize = const Size(410, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  return app;
}

Widget shell(_App app, Widget child) => MaterialApp(
  theme: sylphyTheme(app.appearance, Brightness.dark),
  builder: (_, child) =>
      MiuixThemeScope(appearance: app.appearance, child: child!),
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final miuix in [false, true]) {
    testWidgets(
      'settings browse rows are concise and search preserves path: $miuix',
      (tester) async {
        final app = await fixture(tester, miuix: miuix);
        var sourceVisits = 0;
        await tester.pumpWidget(
          shell(app, SettingsPage(app: app, onSources: () => sourceVisits++)),
        );
        await tester.pumpAndSettle();
        for (final title in ['音乐源管理', '音乐库与同步', '设备间快速迁移']) {
          final row = find.widgetWithText(ListTile, title);
          expect(row, findsOneWidget);
          expect(tester.widget<ListTile>(row).subtitle, isNull);
        }
        await tester.tap(find.text('音乐源管理'));
        await tester.pumpAndSettle();
        expect(sourceVisits, 1);
        await tester.enterText(find.byType(TextField).first, '同步完成通知');
        await tester.pumpAndSettle();
        final result = find.widgetWithText(ListTile, '同步完成通知');
        expect(result, findsOneWidget);
        expect(tester.widget<ListTile>(result).subtitle, isA<Text>());
        expect(find.text('音乐与存储 → 音乐库与同步'), findsOneWidget);
        await tester.tap(result);
        await tester.pumpAndSettle();
        expect(find.text('同步完成通知'), findsOneWidget);
        expect(find.text('同步完成时通知我'), findsNothing);
        expect(find.text('仅在前台更新'), findsOneWidget);
        expect(find.text('云端收藏保存到歌曲所属服务器'), findsNothing);
        // The consent dialog is retained even though the redundant summary is gone.
        await tester.scrollUntilVisible(
          find.text('默认收藏位置'),
          140,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.pumpAndSettle();
        if (!miuix) {
          await tester.tap(find.byType(DropdownButton<bool>));
          await tester.pumpAndSettle();
          await tester.tap(find.text('云端').last);
        } else {
          await tester.tap(find.text('云端'));
        }
        await tester.pumpAndSettle();
        expect(find.textContaining('云端收藏会更新歌曲所属服务器账号的收藏'), findsOneWidget);
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        expect(app.favoriteCalls, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
      variant: TargetPlatformVariant({TargetPlatform.android}),
    );
  }

  testWidgets(
    'listening report privacy is on demand, switch and deletion unchanged',
    (tester) async {
      final app = await fixture(tester);
      await tester.pumpWidget(shell(app, ListeningReportPage(app: app)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('报告设置'));
      await tester.pumpAndSettle();
      const privacy = '收听数据仅保存在本机；关闭后不再新增，历史报告保留。';
      final row = find.widgetWithText(SwitchListTile, '记录收听数据');
      expect(row, findsOneWidget);
      expect(tester.widget<SwitchListTile>(row).subtitle, isNull);
      expect(find.text('仅保存在本机。关闭后停止新增记录，已有报告保留。'), findsNothing);
      expect(find.text(privacy), findsNothing);
      expect(find.byTooltip(privacy), findsOneWidget);
      await tester.longPress(find.text('记录收听数据'));
      await tester.pumpAndSettle();
      expect(find.text(privacy), findsOneWidget);
      Tooltip.dismissAllToolTips();
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(app.listeningAnalytics.enabled, isFalse);
      expect(app.listeningAnalytics.toggleCalls, 1);
      await tester.tap(find.text('清除听歌报告'));
      await tester.pumpAndSettle();
      expect(find.text('将删除全部听歌报告，无法撤销。已导出的图片保留。'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(app.listeningAnalytics.clearCalls, 0);
      expect(find.text('收听记录已关闭，当前显示已有报告。'), findsOneWidget);
      expect(find.text('3 次有效播放'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
