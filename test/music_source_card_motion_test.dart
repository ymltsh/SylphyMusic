import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/ui/music_sources_panel.dart';

void main() {
  const a = ValueKey('source-a');
  const b = ValueKey('source-b');
  const c = ValueKey('source-c');

  Widget page(List<Key> order, {bool reduceMotion = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: ListView(
          children: [
            MusicSourceCardMotion(
              children: [
                for (final key in order)
                  SizedBox(key: key, height: key == a ? 110 : 70),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('keyed cards slide between their real layout positions', (
    tester,
  ) async {
    await tester.pumpWidget(page([a, b, c]));
    double y(Key key) => tester.getTopLeft(find.byKey(key)).dy;
    final initialA = y(a);
    final initialB = y(b);
    expect(initialB - initialA, 110);

    await tester.pumpWidget(page([b, c, a]));
    expect(y(a), initialA);
    expect(y(b), initialB);
    await tester.pump(const Duration(milliseconds: 190));
    expect(y(a), greaterThan(initialA));
    expect(y(a), lessThan(initialA + 140));
    expect(y(b), lessThan(initialB));
    expect(y(b), greaterThan(initialA));

    final intermediateA = y(a);
    await tester.pumpWidget(page([c, a, b]));
    expect(y(a), closeTo(intermediateA, 0.01));
    await tester.pumpAndSettle();
    expect(y(c), initialA);
    expect(y(a), initialA + 70);
    expect(y(b), initialA + 180);
  });

  testWidgets('reduced motion applies new positions immediately', (
    tester,
  ) async {
    await tester.pumpWidget(page([a, b], reduceMotion: true));
    final top = tester.getTopLeft(find.byKey(a)).dy;
    await tester.pumpWidget(page([b, a], reduceMotion: true));
    expect(tester.getTopLeft(find.byKey(b)).dy, top);
    expect(tester.getTopLeft(find.byKey(a)).dy, top + 70);
  });
}
