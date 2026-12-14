import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/desktop_preferences.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/ui/wide_card_ratio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('wide card ratio stays opt-in and survives restart', () async {
    final root = await Directory.systemTemp.createTemp('sylphy-wide-card-');
    final db = AppDb(root);
    await db.open();
    final original = DesktopPreferences(db);
    await original.initialize();
    expect(original.compactPageCards, isFalse);
    await original.update(compactCards: true);
    expect(original.compactPageCards, isTrue);
    expect(await db.setting('desktop_compact_page_cards'), 'true');
    await original.shutdown();
    final restored = DesktopPreferences(db);
    await restored.initialize();
    expect(restored.compactPageCards, isTrue);
    await restored.update(compactCards: false);
    expect(restored.compactPageCards, isFalse);
    await restored.shutdown();
    await db.close();
    await root.delete(recursive: true);
  });

  testWidgets('wide card ratio requires opt-in and horizontal viewport', (
    tester,
  ) async {
    bool? active;
    Future<void> check(Size size, bool enabled, bool expected) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: size),
          child: Builder(
            builder: (context) {
              active = useWideCardRatio(context, enabled);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(active, expected);
    }

    await check(const Size(1080, 600), false, false);
    await check(const Size(1080, 600), true, true);
    await check(const Size(600, 1080), true, false);
    await check(const Size(640, 360), true, false);
    await check(const Size(800, 800), true, false);
  });
}
