import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sylphy_music/services/app_updates.dart';
import 'package:sylphy_music/ui/about_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final launched = <String>[];
  var canOpen = true;
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Sylphy Music',
      packageName: 'com.ymltsh.sylphymusic',
      version: '1.0.0',
      buildNumber: '12',
      buildSignature: '',
    );
    canOpen = true;
    launched.clear();
    messenger.setMockMethodCallHandler(launcher, (call) async {
      launched.add((call.arguments as Map)['url'] as String);
      return canOpen;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(launcher, null));

  Future<void> showAbout(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    double scale = 1,
    List<bool>? checks,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: AboutPage(
          onCheckForUpdates: ({bool beta = false}) async {
            checks?.add(beta);
            return UpdateCheck(AppVersion('1.0.0', 12), null);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unlock(WidgetTester tester) async {
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byKey(const ValueKey('about-logo-easter-egg')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 7));
  }

  testWidgets('project links use the browser and failures show a message', (
    tester,
  ) async {
    await showAbout(tester);
    final targets = {
      '版本发布与下载': 'https://github.com/ymltsh/SylphyMusic/releases/latest',
      'GitHub 源码仓库': 'https://github.com/ymltsh/SylphyMusic',
      '官方网站': 'https://sylphy.ymltsh.com',
    };
    for (final entry in targets.entries) {
      await tester.scrollUntilVisible(find.text(entry.key), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(launched.last, entry.value);
    }
    canOpen = false;
    await tester.tap(find.text('官方网站'));
    await tester.pumpAndSettle();
    expect(find.text('无法打开链接，请稍后重试'), findsOneWidget);
  });

  testWidgets('installed version, update dialog and licenses are reachable', (
    tester,
  ) async {
    await showAbout(tester);
    final updateButton = find.widgetWithText(FilledButton, '检查更新');
    await tester.scrollUntilVisible(updateButton, 150);
    await tester.tap(updateButton);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('尚未发布可用版本'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('1.0.0+12'), 200);
    expect(find.text('1.0.0+12'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('软件许可证'), 150);
    await tester.pumpAndSettle();
    final licenseRow = find.widgetWithText(ListTile, '软件许可证');
    expect(find.descendant(of: licenseRow, matching: find.text('AGPL / MITNC')),
        findsOneWidget);
    expect(find.descendant(of: licenseRow, matching: find.byTooltip('AGPL-3.0-only 或 MITNC-1.0')),
        findsOneWidget);
    await tester.tap(licenseRow);
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('channel selection is manual and stays in sync with the dialog', (
    tester,
  ) async {
    final checks = <bool>[];
    await showAbout(tester, checks: checks);
    expect(checks, isEmpty);
    await tester.tap(find.text('更新渠道'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('测试版'));
    await tester.pumpAndSettle();
    expect(checks, isEmpty);
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();
    expect(checks, [true]);
    await tester.tap(find.text('测试版更新'));
    await tester.pumpAndSettle();
    expect(checks, [true, false]);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(find.text('正式版'), findsOneWidget);
  });

  testWidgets('dark narrow layout keeps badges and grouped actions reachable', (
    tester,
  ) async {
    await showAbout(
      tester,
      size: const Size(320, 640),
      scale: 1.7,
      brightness: Brightness.dark,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('about-license-badge')),
        matching: find.text('AGPL / MITNC'),
      ),
      findsOneWidget,
    );
    expect(find.text('让音乐回归简单，让每首歌自由奔涌。'), findsOneWidget);
    expect(find.text('汇集本地与云端音乐，也可以和喜欢的角色交换关于音乐的信。'), findsNothing);
    expect(tester.takeException(), isNull);
    for (final title in ['更新渠道', '版本发布与下载', 'QQ 交流群', '软件许可证']) {
      await tester.scrollUntilVisible(find.text(title), 200);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('about logo uses the dedicated transparent artwork', (
    tester,
  ) async {
    await showAbout(tester);
    final logo = tester.widget<Image>(
      find.descendant(
        of: find.byKey(const ValueKey('about-logo-easter-egg')),
        matching: find.byType(Image),
      ),
    );
    expect((logo.image as AssetImage).assetName, 'assets/about.png');
  });

  testWidgets('seven taps unlock a constellation that can close and reopen', (
    tester,
  ) async {
    await showAbout(tester);
    for (var attempt = 0; attempt < 2; attempt++) {
      await unlock(tester);
      expect(find.text('天琴座'), findsOneWidget);
      expect(find.text('VERSION CONSTELLATION  ·  1.0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('关闭星图'));
      await tester.pumpAndSettle();
      expect(find.text('天琴座'), findsNothing);
    }
  });

  testWidgets('two seconds between taps resets the unlock count', (
    tester,
  ) async {
    await showAbout(tester);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const ValueKey('about-logo-easter-egg')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.tap(find.byKey(const ValueKey('about-logo-easter-egg')));
    await tester.pump();
    expect(find.text('星图解锁 · 1 / 7'), findsOneWidget);
    expect(find.text('天琴座'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in [const Size(320, 640), const Size(800, 320)]) {
    testWidgets('about and constellation fit $size with large text', (
      tester,
    ) async {
      await showAbout(tester, size: size, scale: 1.7);
      expect(tester.takeException(), isNull);
      await unlock(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('关闭星图'));
      await tester.pumpAndSettle();
      expect(find.text('天琴座'), findsNothing);
    });
  }
}
