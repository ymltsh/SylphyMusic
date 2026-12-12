import 'package:flutter/material.dart';

import '../core/appearance.dart';

/// Lightweight, independently designed lyric atmospheres. The existing
/// cover backdrop, lyric timing and color policy remain authoritative.
class LyricThemeBackdrop extends StatelessWidget {
  const LyricThemeBackdrop({super.key, required this.theme});

  final LyricVisualTheme theme;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = switch (theme) {
      LyricVisualTheme.classic || LyricVisualTheme.skyline => null,
      LyricVisualTheme.mist => const [Color(0xffa0c4d8), Color(0xffc6b7d7)],
      LyricVisualTheme.ocean => const [Color(0xff146f99), Color(0xff15aaa2)],
      LyricVisualTheme.sunset => const [Color(0xfff09b73), Color(0xffbf658e)],
      LyricVisualTheme.neon => const [Color(0xff8c56e8), Color(0xff16c4d6)],
      LyricVisualTheme.starlight => const [Color(0xff4855b9), Color(0xffa8b9ff)],
    };
    if (colors == null) return const SizedBox.expand();
    final strength = dark ? .28 : .19;
    final decoration = BoxDecoration(
      gradient: LinearGradient(
        begin: theme == LyricVisualTheme.sunset
            ? Alignment.topRight
            : Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          colors[0].withValues(alpha: strength),
          Colors.transparent,
          colors[1].withValues(alpha: strength),
        ],
        stops: const [0, .48, 1],
      ),
    );
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: decoration,
        child: CustomPaint(
          painter: theme == LyricVisualTheme.starlight
              ? _StarField(dark)
              : null,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

double lyricInactiveOpacity(LyricVisualTheme theme) => switch (theme) {
  LyricVisualTheme.mist => .34,
  LyricVisualTheme.ocean => .42,
  LyricVisualTheme.sunset => .52,
  LyricVisualTheme.neon => .42,
  LyricVisualTheme.starlight => .38,
  _ => .48,
};

List<Shadow> lyricHighlightShadows(LyricVisualTheme theme, Color color) =>
    switch (theme) {
      LyricVisualTheme.mist => [
        Shadow(color: color.withValues(alpha: .23), blurRadius: 14),
      ],
      LyricVisualTheme.neon => [
        Shadow(color: color.withValues(alpha: .45), blurRadius: 10),
        Shadow(color: color.withValues(alpha: .20), blurRadius: 22),
      ],
      LyricVisualTheme.starlight => [
        Shadow(color: color.withValues(alpha: .30), blurRadius: 12),
      ],
      _ => const [],
    };

class _StarField extends CustomPainter {
  const _StarField(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 56; i++) {
      final x = ((i * 73 + 19) % 101) / 101 * size.width;
      final y = ((i * 47 + 11) % 103) / 103 * size.height;
      paint.color = (dark ? Colors.white : const Color(0xff6678b0))
          .withValues(alpha: i % 5 == 0 ? .28 : .12);
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 1.35 : .65, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarField oldDelegate) => dark != oldDelegate.dark;
}
