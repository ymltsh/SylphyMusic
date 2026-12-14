import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/ui/miuix/miuix_dock_navigation.dart';

void main() {
  testWidgets(
    'native glass dock responds to tab selection with rounded icons',
    (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MiuixTheme(
            data: MiuixThemeData.light(),
            child: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                extendBody: true,
                body: const ColoredBox(
                  color: Color(0xfff0f0f0),
                  child: SizedBox.expand(),
                ),
                bottomNavigationBar: MiuixDockNavigation(
                  selectedIndex: selected,
                  labels: const ['首页', '音乐库', '歌单', '我的'],
                  icons: const [
                    Icons.home,
                    Icons.library_music,
                    Icons.queue_music,
                    Icons.person,
                  ],
                  onSelected: (value) => setState(() => selected = value),
                ),
              ),
            ),
          ),
        ),
      );
      final dock = find.byType(MiuixGlassNavigationBar);
      expect(dock, findsOneWidget);
      expect(find.byType(MiuixNavigationBar), findsNothing);
      expect(tester.getSize(dock).height, 56);
      final glass = tester.widget<MiuixGlassNavigationBar>(dock);
      expect(glass.items, hasLength(4));
      expect(glass.indicatorColor, isNotNull);
      expect(find.byType(MiuixIcon), findsNWidgets(4));
      expect(
        tester.widget<MiuixIcon>(find.byType(MiuixIcon).first).icon,
        Icons.cottage_rounded,
      );
      await tester.tap(find.text('我的'));
      await tester.pumpAndSettle();
      expect(selected, 3);
      expect(find.byType(MiuixNavigationBarItem), findsNothing);
    },
  );

  testWidgets('inactive tabs keep readable full-opacity theme foreground', (
    tester,
  ) async {
    final palette = MiuixThemeData.light();
    await tester.pumpWidget(
      MaterialApp(
        home: MiuixTheme(
          data: palette,
          child: Scaffold(
            bottomNavigationBar: MiuixDockNavigation(
              selectedIndex: 0,
              labels: const ['首页', '音乐库', '歌单', '我的'],
              icons: const [
                Icons.home,
                Icons.library_music,
                Icons.queue_music,
                Icons.person,
              ],
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    final glass = tester.widget<MiuixGlassNavigationBar>(
      find.byType(MiuixGlassNavigationBar),
    );
    expect(glass.unselectedColor, palette.colors.onSurface);
    expect(glass.unselectedColor!.a, 1);
    expect(glass.selectedColor, palette.colors.primary);
  });

  testWidgets('Miuix dock dispatches the selected tab without owning state', (
    tester,
  ) async {
    var lastSelected = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: MiuixTheme(
          data: MiuixThemeData.light(),
          child: Scaffold(
            bottomNavigationBar: MiuixDockNavigation(
              selectedIndex: 0,
              labels: const ['首页', '音乐库', '歌单', '我的'],
              icons: const [
                Icons.home_outlined,
                Icons.library_music_outlined,
                Icons.queue_music_outlined,
                Icons.person_outline,
              ],
              onSelected: (value) => lastSelected = value,
            ),
            body: const SizedBox.expand(),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('miuix-bottom-navigation')),
      findsOneWidget,
    );
    await tester.tap(find.text('音乐库'));
    expect(lastSelected, 1);
    await tester.tap(find.text('歌单'));
    expect(lastSelected, 2);
  });

  testWidgets('dock is compact and preserves one bottom gesture inset', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(bottom: 24),
            viewPadding: EdgeInsets.only(bottom: 24),
          ),
          child: MiuixTheme(
            data: MiuixThemeData.light(),
            child: Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: MiuixDockNavigation(
                selectedIndex: 3,
                labels: const ['首页', '音乐库', '歌单', '我的'],
                icons: const [
                  Icons.home_outlined,
                  Icons.library_music_outlined,
                  Icons.queue_music_outlined,
                  Icons.person_outline,
                ],
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final nav = find.byKey(const ValueKey('miuix-bottom-navigation'));
    expect(tester.getSize(nav).height, 56);
    final totalHeight = tester.getSize(find.byType(Scaffold)).height;
    final barBottom = tester.getBottomLeft(nav).dy;
    expect(totalHeight - barBottom, closeTo(28, 1));
  });
}
