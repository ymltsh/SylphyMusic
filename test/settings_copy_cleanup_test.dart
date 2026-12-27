import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/app_controller.dart';
import 'package:sylphy_music/core/appearance.dart';
import 'package:sylphy_music/core/player_layout_store.dart';
import 'package:sylphy_music/plugins/plugin_playback_target.dart';
import 'package:sylphy_music/plugins/plugin_service.dart';
import 'package:sylphy_music/services/api_settings.dart';
import 'package:sylphy_music/services/cache.dart';
import 'package:sylphy_music/services/listening_analytics.dart';
import 'package:sylphy_music/services/penpal_card_store.dart';
import 'package:sylphy_music/services/playback.dart';
import 'package:sylphy_music/services/recommendation_service.dart';
import 'package:sylphy_music/services/unified_cache_quota.dart';
import 'package:sylphy_music/ui/design_system/miuix_adaptive.dart';
import 'package:sylphy_music/ui/recommendation_settings_page.dart';
import 'package:sylphy_music/ui/settings_cache_overview.dart';
import 'package:sylphy_music/ui/settings_controls.dart';
import 'package:sylphy_music/ui/settings_page.dart';

// The real settings routes and dialogs are exercised; storage/network effects
// are replaced at their service interfaces so no private media is touched.
class _Appearance extends ChangeNotifier implements Appearance {
  @override
  bool get solidBackground => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

class _Cards extends ChangeNotifier implements PenpalCardStore {
  @override
  String activeName = '温迪';
  void rename(String value) {
    activeName = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Api extends ChangeNotifier implements ApiSettings {
  @override
  final _Cards cards = _Cards();
  @override
  bool llmEnabled = false;
  @override
  String llmMode = 'assist';
  @override
  int llmTimeoutSeconds = 90;
  @override
  Future<void> setLlmEnabled(bool value) async {
    llmEnabled = value;
    notifyListeners();
  }

  @override
  Future<void> setLlmMode(String value) async {
    llmMode = value;
    notifyListeners();
  }

  @override
  Future<void> setLlmTimeoutSeconds(int value) async {
    llmTimeoutSeconds = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void dispose() {
    cards.dispose();
    super.dispose();
  }
}

class _Quota implements UnifiedCacheQuota {
  @override
  Future<CacheUsage> usage() async =>
      const CacheUsage(audio: 12799000000, cover: 86300000, lyrics: 708700);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cache implements CacheManager {
  @override
  final quota = _Quota();
  @override
  int maxBytes = 12 * 1073741824;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Analytics implements ListeningAnalytics {
  @override
  bool personalized = true;
  int clears = 0;
  @override
  Future<void> setPersonalized(bool value) async {
    personalized = value;
  }

  @override
  Future<void> clearStats() async {
    clears++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Recommendations implements RecommendationService {
  bool charts = true;
  int count = 3;
  @override
  Future<bool> get onlineChartsEnabled async => charts;
  @override
  Future<int> dailyRefreshCount() async => count;
  @override
  Future<void> setOnlineChartsEnabled(bool value) async {
    charts = value;
  }

  @override
  Future<void> setDailyRefreshCount(int value) async {
    count = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _App extends ChangeNotifier implements SylphyApp {
  @override
  final appearance = _Appearance();
  @override
  final playback = _Playback();
  @override
  final playbackTarget = _Target();
  @override
  final playerLayouts = _Layouts();
  @override
  final plugins = _Plugins();
  @override
  final _Api apiSettings = _Api();
  @override
  final cache = _Cache();
  @override
  final _Analytics listeningAnalytics = _Analytics();
  @override
  final recommendations = _Recommendations();
  int cacheClears = 0;
  @override
  Future<void> clearCache({String? sourceId, Set<String>? keys}) async {
    cacheClears++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  void dispose() {
    appearance.dispose();
    playback.dispose();
    playbackTarget.dispose();
    playerLayouts.dispose();
    plugins.dispose();
    apiSettings.dispose();
    super.dispose();
  }
}

void main() {
  for (final (miuix, size, scale) in [
    (false, const Size(410, 900), 1.0),
    (true, const Size(410, 900), 1.0),
    (true, const Size(320, 640), 1.7),
  ]) {
    testWidgets(
      'compact copy and original route confirmations: $miuix / $size / $scale',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final app = _App();
        addTearDown(app.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: miuix ? Brightness.dark : Brightness.light,
              useMaterial3: true,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: MiuixTheme(
                data: MiuixThemeData.dark(),
                child: SylphyMiuixStyle(active: miuix, child: child!),
              ),
            ),
            home: SettingsPage(app: app, onSources: null),
          ),
        );
        await tester.pumpAndSettle();
        Finder verticalScroller() => find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first;
        Future<void> reveal(Finder finder) async {
          await tester.scrollUntilVisible(
            finder,
            220,
            scrollable: verticalScroller(),
          );
          await tester.pumpAndSettle();
        }

        Future<void> enter(String title) async {
          final target = find.text(title);
          await reveal(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        Future<void> tapText(String label) async {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        await enter('下载与缓存');
        expect(find.byType(SettingsCacheOverview), findsOneWidget);
        final shortcuts = [
          find.byKey(const ValueKey('cache-shortcut-tasks')),
          find.byKey(const ValueKey('cache-shortcut-limit')),
        ];
        for (final shortcut in shortcuts) {
          expect(shortcut, findsOneWidget);
        }
        expect(
          tester.getSize(shortcuts[0]).height,
          closeTo(tester.getSize(shortcuts[1]).height, .5),
        );
        for (final removed in ['应用缓存配额', '查看任务进度', '调整空间限制', '保留原始音乐和手动歌词']) {
          expect(find.text(removed), findsNothing);
        }
        expect(find.textContaining('上限 12.00 GiB'), findsOneWidget);
        await reveal(shortcuts[1]);
        await tester.tap(shortcuts[1]);
        await tester.pumpAndSettle();
        expect(find.text('缓存上限（GiB）'), findsOneWidget);
        await tapText('取消');
        final cacheClear = find.byKey(const ValueKey('cache-clear-all'));
        await reveal(cacheClear);
        await tester.tap(cacheClear);
        await tester.pumpAndSettle();
        expect(find.textContaining('手动歌词和原始音乐将保留'), findsOneWidget);
        await tapText('取消');
        expect(app.cacheClears, 0);
        await tester.tap(cacheClear);
        await tester.pumpAndSettle();
        await tapText('确认');
        expect(app.cacheClears, 1);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await enter('推荐与音乐笔友');
        expect(find.byType(RecommendationSettingsPage), findsOneWidget);
        for (final removed in [
          '关闭后随机选曲；收听记录由听歌报告中的设置管理。',
          '参考公开榜单，不上传曲库或收听记录。',
          '按本地时间分段，打开或返回应用时换新；错过不补发。',
          '更新每日精选和专辑推荐；模型增强可能收费。',
          '模型参与推荐；失败时回退基础推荐',
          '开启后使用所配置的模型与笔友',
          '管理模型，选择轻重需求使用的主模型与备用模型',
          '扩大候选范围，由模型选曲并写信',
          '重排基础候选并撰写推荐词',
          '回看已存档的推荐信件和逐曲理由',
          '保留听歌报告、收藏、歌单和笔友内容',
        ]) {
          expect(find.text(removed), findsNothing);
        }
        await reveal(find.text('每日精选每 8 小时一个时段'));
        expect(find.text('每日精选每 8 小时一个时段'), findsOneWidget);
        await reveal(find.text('立即更新推荐'));
        expect(find.text('立即更新推荐'), findsOneWidget);
        await reveal(find.text('启用增强推荐'));
        await tester.tap(find.text('启用增强推荐'));
        // The opt-in dialog intentionally leaves a busy indicator animating
        // underneath until the user decides. Pump only the route transition.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('开启 LLM 增强推荐？'), findsOneWidget);
        expect(find.textContaining('服务可能收费'), findsOneWidget);
        expect(find.textContaining('有限的收听统计'), findsOneWidget);
        await tapText('取消');
        expect(app.apiSettings.llmEnabled, isFalse);
        await tester.tap(find.text('启用增强推荐'));
        // The opt-in dialog intentionally leaves a busy indicator animating
        // underneath until the user decides. Pump only the route transition.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tapText('开启增强');
        expect(app.apiSettings.llmEnabled, isTrue);
        await reveal(find.text('主模型与备用模型'));
        expect(find.text('主模型与备用模型'), findsOneWidget);
        final mode = find.byKey(const ValueKey('recommendation-llm-mode'));
        await reveal(mode);
        expect(tester.widget<SettingsSelect<String>>(mode).description, isNull);
        await app.apiSettings.setLlmMode('lead');
        await tester.pumpAndSettle();
        expect(tester.widget<SettingsSelect<String>>(mode).description, isNull);
        await reveal(find.text('选曲与写信共用'));
        expect(find.text('选曲与写信共用'), findsOneWidget);
        await reveal(find.text('当前：温迪'));
        expect(find.text('当前：温迪'), findsOneWidget);
        app.apiSettings.cards.rename('希露菲');
        await tester.pumpAndSettle();
        expect(find.text('当前：希露菲'), findsOneWidget);
        expect(find.textContaining('管理角色与提示词'), findsNothing);
        await reveal(find.text('每日推荐文案'));
        expect(find.text('每日推荐文案'), findsOneWidget);
        await reveal(find.text('清除推荐统计'));
        await tapText('清除推荐统计');
        expect(find.text('清除推荐统计？'), findsOneWidget);
        expect(find.textContaining('此操作无法撤销'), findsOneWidget);
        expect(find.textContaining('听歌报告、收藏、歌单、笔友记忆及已存来信保留'), findsOneWidget);
        await tapText('取消');
        expect(app.listeningAnalytics.clears, 0);
        await tapText('清除推荐统计');
        await tapText('清除统计');
        expect(app.listeningAnalytics.clears, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
