import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/ui/penpal_chat_page.dart';

void main() {
  for (final textScale in [1.0, 2.0]) {
    testWidgets('320dp composer controls fit at ${textScale}x text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var picked = false;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  PenpalComposerActions(
                    remember: FilterChip(
                      label: const Text('记住此聊天'),
                      selected: true,
                      onSelected: (_) {},
                    ),
                    model: ActionChip(
                      avatar: const Icon(Icons.swap_horiz, size: 18),
                      label: const Text(
                        '默认模型：模型名称很长很长仍然可以正常选择',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      tooltip: '切换聊天模型',
                      onPressed: () => picked = true,
                    ),
                    attachSong: IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.add),
                    ),
                  ),
                  const TextField(),
                ],
              ),
            ),
          ),
        ),
      );
      final model = find.byType(ActionChip);
      final remember = find.byType(FilterChip);
      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(model).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy),
      );
      if (textScale == 1) {
        expect(tester.getCenter(model).dy, tester.getCenter(remember).dy);
        expect(
          tester.getTopLeft(model).dx,
          greaterThan(tester.getTopLeft(remember).dx),
        );
      }
      await tester.tap(model);
      expect(picked, isTrue);
    });
  }
}
