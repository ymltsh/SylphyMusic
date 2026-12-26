import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/player_layout.dart';

/// Changes only the track painting; Slider owns gestures, focus and semantics.
class PlayerProgressTrackShape extends RoundedRectSliderTrackShape {
  const PlayerProgressTrackShape({
    required this.style,
    required this.amplitude,
    required this.waveLength,
    this.phase = 0,
    this.motion = false,
    this.segmentLength = 8,
    this.segmentGap = 6,
  });

  final PlayerProgressStyle style;
  final double amplitude, waveLength, phase;
  final bool motion;
  final double segmentLength, segmentGap;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (rect.width <= 0 || rect.height <= 0) return;
    final active = Color.lerp(
      sliderTheme.disabledActiveTrackColor,
      sliderTheme.activeTrackColor,
      enableAnimation.value,
    )!;
    final inactive = Color.lerp(
      sliderTheme.disabledInactiveTrackColor,
      sliderTheme.inactiveTrackColor,
      enableAnimation.value,
    )!;
    final thumbX = thumbCenter.dx.clamp(rect.left, rect.right).toDouble();
    final canvas = context.canvas;
    if (style == PlayerProgressStyle.one ||
        style == PlayerProgressStyle.hyper) {
      _paintGlow(canvas, rect, thumbX, active, inactive, textDirection);
      return;
    }
    final paint = Paint()
      ..strokeWidth = rect.height
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path();
    if (style == PlayerProgressStyle.wave) {
      for (double x = 0; x < rect.width; x += 1) {
        final absoluteX = rect.left + x;
        // Meet the thumb and track ends on the centre line.
        final taper = math.min(
          1.0,
          math.min(
            x / 10,
            math.min((rect.width - x) / 10, (absoluteX - thumbX).abs() / 10),
          ),
        );
        final y =
            rect.center.dy +
            math.sin(x / waveLength * 2 * math.pi) * amplitude * taper;
        if (x == 0) {
          path.moveTo(absoluteX, y);
        } else {
          path.lineTo(absoluteX, y);
        }
      }
      path.lineTo(rect.right, rect.center.dy);
    } else {
      for (double x = rect.left; x < rect.right; x += segmentLength + segmentGap) {
        path.moveTo(x, rect.center.dy);
        path.lineTo(math.min(x + segmentLength, rect.right), rect.center.dy);
      }
    }
    canvas.drawPath(path, paint..color = inactive);
    canvas.save();
    final activeRect = textDirection == TextDirection.ltr
        ? Rect.fromLTRB(
            rect.left - rect.height,
            rect.top - amplitude - rect.height,
            thumbX,
            rect.bottom + amplitude + rect.height,
          )
        : Rect.fromLTRB(
            thumbX,
            rect.top - amplitude - rect.height,
            rect.right + rect.height,
            rect.bottom + amplitude + rect.height,
          );
    canvas.clipRect(activeRect);
    canvas.drawPath(path, paint..color = active);
    canvas.restore();
  }

  // Independent decorative glow; no audio spectrum is inferred.
  void _paintGlow(
    Canvas canvas,
    Rect rect,
    double thumbX,
    Color active,
    Color inactive,
    TextDirection direction,
  ) {
    final y = rect.center.dy;
    final rtl = direction == TextDirection.rtl;
    final start = rtl ? rect.right : rect.left;
    final sign = rtl ? -1.0 : 1.0;
    final length = (thumbX - start).abs();
    final one = style == PlayerProgressStyle.one;
    final h = math.max(rect.height, one ? 3.0 : 5.0);
    final track = Rect.fromLTRB(rect.left, y - h / 2, rect.right, y + h / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, Radius.circular(h / 2)),
      Paint()..color = inactive,
    );
    if (length > .1) {
      final filled = Rect.fromLTRB(
        math.min(start, thumbX), y - h / 2,
        math.max(start, thumbX), y + h / 2,
      );
      final capsule = RRect.fromRectAndRadius(filled, Radius.circular(h / 2));
      canvas.drawRRect(
        capsule,
        Paint()
          ..color = active.withValues(alpha: active.a * (one ? .36 : .55))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, one ? 5 : 8),
      );
      if (one) {
        final wave = Path()..moveTo(start, y);
        final crestHeight = math.min(12.0, 3 + amplitude * 1.1) *
            (motion ? 1.0 : .45);
        for (double x = 0; x < length; x += 2) {
          final envelope = math.min(1.0, math.min(x / 12, (length - x) / 12));
          final wavePhase = x / math.max(12.0, waveLength) * 2 * math.pi;
          final crest = (.58 + .42 * math.sin(wavePhase + phase)) *
              crestHeight * envelope;
          wave.lineTo(start + sign * x, y - crest);
        }
        wave
          ..lineTo(thumbX, y)
          ..close();
        final bounds = Rect.fromLTRB(
          rect.left, y - 14, rect.right, y + 1,
        );
        canvas.drawPath(
          wave,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                active.withValues(alpha: active.a * .78),
                active.withValues(alpha: active.a * .12),
              ],
            ).createShader(bounds),
        );
      }
      canvas.drawRRect(capsule, Paint()..color = active);
    }
    if (one) {
      final center = Offset(thumbX, y);
      canvas.drawCircle(
        center, 8,
        Paint()
          ..color = active.withValues(alpha: active.a * .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(center, 6.5, Paint()..color = Colors.white);
      canvas.drawCircle(center, 4.5, Paint()..color = active);
    }
  }

}
