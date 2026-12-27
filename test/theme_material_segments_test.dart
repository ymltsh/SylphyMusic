import 'dart:io';
import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:sylphy_music/core/app_controller.dart';
import 'package:sylphy_music/core/appearance.dart';
import 'package:sylphy_music/core/player_layout_store.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/plugins/plugin_playback_target.dart';
import 'package:sylphy_music/plugins/plugin_service.dart';
import 'package:sylphy_music/services/api_settings.dart';
import 'package:sylphy_music/services/playback.dart';
import 'package:sylphy_music/ui/app_theme.dart';
import 'package:sylphy_music/ui/design_system/miuix_theme_scope.dart';
import 'package:sylphy_music/ui/design_system/miuix_adaptive.dart';
import 'package:sylphy_music/ui/design_system/material_appearance_choice.dart';
import 'package:sylphy_music/ui/design_system/iconography.dart';
import 'package:sylphy_music/ui/settings_controls.dart';
import 'package:sylphy_music/ui/settings_page.dart';
import 'package:sylphy_music/ui/quick_start_wizard.dart';

import 'support/memory_vault.dart';

// Isolate playback/plugins from actual settings and OOBE navigation; their
// appearance changes still go through the real database-backed Appearance.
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

class _App extends ChangeNotifier implements SylphyApp {
  _App(this.appearance, this.apiSettings);
  @override
  final Appearance appearance;
  @override
  final ApiSettings apiSettings;
  @override
  final playback = _Playback();
  @override
  final playbackTarget = _Target();
  @override
  final playerLayouts = _Layouts();
  @override
  final plugins = _Plugins();
  @override
  bool get busy => false;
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

const _indicator = ValueKey('settings-segment-indicator');
const _previewCheck = ValueKey('appearance-preview-selected');

void _expectPreviewChoices(
  WidgetTester tester,
  List<Finder> rows,
  int selected,
) {
  for (var i = 0; i < rows.length; i++) {
    final tile = tester.widget<ListTile>(rows[i]);
    expect(tile.subtitle, isNull);
    expect(tile.selected, i == selected);
    expect((tile.trailing as SizedBox).width, 24);
    final check = find.descendant(
      of: rows[i],
      matching: find.byKey(_previewCheck),
    );
    expect(check, i == selected ? findsOneWidget : findsNothing);
    if (i == selected) {
      final glyph = tester.widget<SylphyIcon>(check);
      expect(glyph.icon, Icons.check_rounded);
      expect(glyph.color, Theme.of(tester.element(check)).colorScheme.primary);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'segmented thumb slides, reverses in flight and honors reduce motion',
    (tester) async {
      var selected = 0;
      var reduceMotion = false;
      var disabled = false;
      var calls = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: MiuixTheme(
            data: MiuixThemeData.dark(),
            child: SylphyMiuixStyle(
              active: true,
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    update = setState;
                    return MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(disableAnimations: reduceMotion),
                      child: SizedBox(
                        width: 340,
                        child: SettingsSelect<int>(
                          title: '悬浮 Dock 栏宽度',
                          value: selected,
                          labels: const {0: '短款', 1: '长款'},
                          onChanged: disabled
                              ? null
                              : (next) => setState(() {
                                  calls++;
                                  selected = next;
                                }),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      final thumb = find.byKey(_indicator);
      final start = tester.getCenter(thumb).dx;
      await tester.tap(find.text('长款'));
      await tester.pump();
      expect(tester.getCenter(thumb).dx, closeTo(start, .5));
      await tester.pump(const Duration(milliseconds: 65));
      final middle = tester.getCenter(thumb).dx;
      expect(middle, greaterThan(start + 5));
      expect(middle, lessThan(tester.getCenter(find.text('长款')).dx - 5));
      await tester.tap(find.text('短款'));
      await tester.pump();
      expect(tester.getCenter(thumb).dx, closeTo(middle, .5));
      await tester.pumpAndSettle();
      expect(tester.getCenter(thumb).dx, closeTo(start, .5));
      expect(calls, 2);

      update(() => reduceMotion = true);
      await tester.pump();
      await tester.tap(find.text('长款'));
      await tester.pump();
      expect(
        tester.getCenter(thumb).dx,
        closeTo(tester.getCenter(find.text('长款')).dx, .5),
      );
      expect(calls, 3);

      update(() => disabled = true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('短款'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(calls, 3);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact preview choices allow large text and expose selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    try {
      var selected = UiSurfaceMaterial.liquidGlass;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: StatefulBuilder(
                builder: (context, setState) => ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    for (final material in UiSurfaceMaterial.values)
                      MaterialAppearanceChoice(
                        material: material,
                        selected: material == selected,
                        onTap: () => setState(() => selected = material),
                      ),
                    for (final family in UiIconFamily.values)
                      IconAppearanceChoice(
                        family: family,
                        selected: family == UiIconFamily.material,
                        onTap: null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final rows = [
        for (final material in UiSurfaceMaterial.values)
          find.byKey(ValueKey('surface-material-${material.name}')),
      ];
      _expectPreviewChoices(tester, rows, 1);
      expect(
        tester
            .getSemantics(rows[1])
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isSelected),
        isTrue,
      );
      expect(
        tester
            .getSemantics(rows[0])
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isSelected),
        isFalse,
      );
      await tester.tap(rows[3]);
      await tester.pumpAndSettle();
      expect(selected, UiSurfaceMaterial.softGlass);
      _expectPreviewChoices(tester, rows, 3);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('icon-family-miui')),
        100,
      );
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'settings and OOBE share material choices and persist selections',
    (tester) async {
      late Directory directory;
      late AppDb db;
      late Appearance appearance;
      late ApiSettings api;
      late _App app;
      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp(
          'sylphy-material-choice-',
        );
        db = AppDb(directory);
        await db.open();
        appearance = Appearance(db);
        await appearance.initialize();
        await appearance.setUiStyle(UiStyle.miuix);
        await appearance.update(theme: ThemeMode.dark);
        await appearance.setSurfaceMaterial(UiSurfaceMaterial.standard);
        await appearance.setIconFamily(UiIconFamily.material);
        api = ApiSettings(db, vault: MemoryVault());
        await api.initialize();
        app = _App(appearance, api);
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

      Widget shell(Widget home) => ListenableBuilder(
        listenable: appearance,
        builder: (_, _) => MaterialApp(
          theme: sylphyTheme(appearance, Brightness.dark),
          builder: (_, child) =>
              MiuixThemeScope(appearance: appearance, child: child!),
          home: home,
        ),
      );
      Future<void> select(Finder finder, UiSurfaceMaterial material) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(finder);
          for (
            var i = 0;
            i < 100 && appearance.surfaceMaterial != material;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();
        expect(appearance.surfaceMaterial, material);
        expect(
          tester
              .widget<MaterialAppearanceChoice>(
                find.ancestor(
                  of: finder,
                  matching: find.byType(MaterialAppearanceChoice),
                ),
              )
              .selected,
          isTrue,
        );
        await tester.runAsync(() async {
          expect(await db.setting('ui_surface_material'), material.name);
        });
      }

      Finder option(UiSurfaceMaterial material) =>
          find.byKey(ValueKey('surface-material-${material.name}'));
      Finder iconOption(UiIconFamily family) =>
          find.byKey(ValueKey('icon-family-${family.name}'));
      final iconRows = [
        for (final family in UiIconFamily.values) iconOption(family),
      ];
      final materialRows = [
        for (final material in UiSurfaceMaterial.values) option(material),
      ];
      Future<void> selectIcon(UiIconFamily family) async {
        final finder = iconOption(family);
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(finder);
          for (var i = 0; i < 100 && appearance.iconFamily != family; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();
        expect(appearance.iconFamily, family);
        _expectPreviewChoices(tester, iconRows, family.index);
        await tester.runAsync(() async {
          expect(await db.setting('ui_icon_family'), family.name);
        });
      }

      await tester.pumpWidget(shell(SettingsPage(app: app, onSources: null)));
      await tester.pumpAndSettle();
      Finder pageScroll() => find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('主题与背景'),
        260,
        scrollable: pageScroll(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('主题与背景'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('图标风格'),
        260,
        scrollable: pageScroll(),
      );
      await tester.pumpAndSettle();
      _expectPreviewChoices(tester, iconRows, UiIconFamily.material.index);
      await selectIcon(UiIconFamily.pui);
      await tester.scrollUntilVisible(
        find.text('材质'),
        260,
        scrollable: pageScroll(),
      );
      await tester.pumpAndSettle();
      final materials = find.ancestor(
        of: find.text('材质'),
        matching: find.byType(SettingsGroup),
      );
      expect(
        find.descendant(
          of: materials,
          matching: find.byType(MaterialAppearanceChoice),
        ),
        findsNWidgets(4),
      );
      _expectPreviewChoices(
        tester,
        materialRows,
        UiSurfaceMaterial.standard.index,
      );
      await select(
        option(UiSurfaceMaterial.hyperGlass),
        UiSurfaceMaterial.hyperGlass,
      );
      _expectPreviewChoices(
        tester,
        materialRows,
        UiSurfaceMaterial.hyperGlass.index,
      );
      await tester.scrollUntilVisible(
        find.text('导航与工具栏'),
        200,
        scrollable: pageScroll(),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('导航与工具栏'),
            matching: find.byType(SettingsGroup),
          ),
          matching: find.byType(MaterialAppearanceChoice),
        ),
        findsNothing,
      );
      final dock = find.widgetWithText(
        SettingsSelect<MiuixDockWidth>,
        '悬浮 Dock 栏宽度',
      );
      await tester.ensureVisible(dock);
      await tester.pumpAndSettle();
      final thumb = find.descendant(of: dock, matching: find.byKey(_indicator));
      final before = tester.getCenter(thumb).dx;
      await tester.runAsync(() async {
        await tester.tap(find.descendant(of: dock, matching: find.text('长款')));
        for (
          var i = 0;
          i < 100 && appearance.miuixDockWidth != MiuixDockWidth.long;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 65));
      expect(tester.getCenter(thumb).dx, greaterThan(before + 5));
      expect(
        tester.getCenter(thumb).dx,
        lessThan(
          tester
              .getCenter(find.descendant(of: dock, matching: find.text('长款')))
              .dx,
        ),
      );
      await tester.pumpAndSettle();
      expect(appearance.miuixDockWidth, MiuixDockWidth.long);
      await tester.runAsync(() async {
        expect(await db.setting('ui_miuix_dock_width'), 'long');
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        shell(
          QuickStartWizard(
            app: app,
            onConnect: (_) async {},
            onImportFiles: () async {},
            onImportFolder: () async {},
            onFinish: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('开始使用'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('首次使用，手动设置'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('图标风格'),
        260,
        scrollable: pageScroll(),
      );
      await tester.pumpAndSettle();
      _expectPreviewChoices(tester, iconRows, UiIconFamily.pui.index);
      await selectIcon(UiIconFamily.cupertino);
      await tester.scrollUntilVisible(
        find.text('材质'),
        260,
        scrollable: pageScroll(),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MaterialAppearanceChoice), findsNWidgets(4));
      expect(
        tester
            .widget<MaterialAppearanceChoice>(
              find.ancestor(
                of: option(UiSurfaceMaterial.hyperGlass),
                matching: find.byType(MaterialAppearanceChoice),
              ),
            )
            .selected,
        isTrue,
      );
      await select(
        option(UiSurfaceMaterial.softGlass),
        UiSurfaceMaterial.softGlass,
      );
      _expectPreviewChoices(
        tester,
        materialRows,
        UiSurfaceMaterial.softGlass.index,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );
}
