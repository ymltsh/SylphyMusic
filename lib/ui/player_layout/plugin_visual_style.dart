import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../plugins/plugin_player_styles.dart';
import '../cover_art.dart';
import '../rotating_cover.dart';

Color visualColor(BuildContext context, Object? value, Color fallback) {
  if (value is int) return Color(value);
  final c = Theme.of(context).colorScheme;
  return switch (value) {
    'primary' => c.primary, 'secondary' => c.secondary,
    'surface' => c.surface, 'onSurface' => c.onSurface,
    'primaryContainer' => c.primaryContainer,
    'secondaryContainer' => c.secondaryContainer,
    'onPrimary' => c.onPrimary, 'transparent' => Colors.transparent,
    _ => fallback,
  };
}

/// Shared layer renderer for cover, background and decoration. It owns no
/// playback action and never calls guest code. The native ticker is scoped to
/// a visible layer and paused when playback stops.
class PluginVisualLayers extends StatelessWidget {
  const PluginVisualLayers({
    super.key, required this.style, required this.app, required this.track,
    required this.preview, required this.playing, this.motion = true,
    this.strength = 1, this.speed = 1,
  });
  final PluginPlayerStyle style;
  final SylphyApp app;
  final Track? track;
  final bool preview, playing, motion;
  final double strength, speed;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth, height = bounds.maxHeight;
      if (!width.isFinite || !height.isFinite || width <= 0 || height <= 0) {
        return const SizedBox.shrink();
      }
      final animate = motion && !preview && !MediaQuery.disableAnimationsOf(context) &&
          (ModalRoute.isCurrentOf(context) ?? true);
      return Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          for (final (i, layer) in style.layers.indexed)
            Positioned(
              key: ValueKey((style.id,i)),
              left: layer.x * width, top: layer.y * height,
              width: layer.width * width, height: layer.height * height,
              child: _layer(context, layer, layer.width * width,
                layer.height * height, animate),
            ),
        ],
      );
    }),
  );

  Widget _layer(BuildContext context, PluginVisualLayer l, double w, double h, bool animate) {
    final side = math.min(w,h);
    final colors = l.colors.map((v) => visualColor(context,v,Colors.transparent)).toList();
    final radius = BorderRadius.circular(side*l.radius);
    final shape = l.kind == 'ellipse' || l.kind == 'ring';
    final Gradient? gradient = colors.length <= 1 ? null : l.radial
        ? RadialGradient(colors: colors)
        : LinearGradient(colors: colors, transform: GradientRotation(l.angle * math.pi / 180));
    Widget child;
    if (l.kind == 'artwork') {
      final current = track;
      final art = current == null
          ? ColoredBox(color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Center(child: Icon(Icons.album_outlined)))
          : FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge,
              child: SizedBox.square(dimension: math.max(w,h),
                child: CoverArt(app:app,track:current,size:math.max(w,h),borderRadius:0)));
      child = l.circular ? ClipOval(child: art)
          : ClipRRect(borderRadius: radius, child: art);
    } else if (l.kind == 'ring') {
      child = CustomPaint(painter: _RingPainter(colors.first, l.stroke));
    } else {
      child = DecoratedBox(decoration: BoxDecoration(
        shape: shape ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: shape ? null : radius,
        color: gradient == null ? colors.first : null,
        gradient: gradient,
      ));
    }
    // artwork remains visible even when decorative strength is zero.
    final alpha = l.kind == 'artwork' && style.target == PlayerStyleTarget.cover
        ? l.opacity : l.opacity * strength;
    child = Opacity(opacity: alpha.clamp(0.0,1.0).toDouble(), child: child);
    if (l.rotation != 0) child = Transform.rotate(angle:l.rotation * math.pi / 180,child:child);
    final period = Duration(milliseconds: (l.period * 1000 / speed).round());
    if (l.motion == 'rotate') {
      child = RotatingCover(enabled: animate, playing: playing, period: period, child: child);
    } else if (l.motion == 'pulse') {
      child = _PulseLayer(enabled: animate && playing, period: period, child: child);
    }
    return child;
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color,this.stroke);
  final Color color;
  final double stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.shortestSide * stroke;
    if (width <= 0) return;
    canvas.drawOval((Offset.zero & size).deflate(width/2),
      Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=width);
  }
  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.stroke != stroke;
}

class _PulseLayer extends StatefulWidget {
  const _PulseLayer({required this.enabled,required this.period,required this.child});
  final bool enabled;
  final Duration period;
  final Widget child;
  @override
  State<_PulseLayer> createState() => _PulseLayerState();
}
class _PulseLayerState extends State<_PulseLayer> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync:this,duration:widget.period);
  void sync() {
    if (widget.enabled && TickerMode.of(context)) {
      if (!controller.isAnimating) controller.repeat(reverse:true);
    } else {
      controller.stop();
      controller.value = 1;
    }
  }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); sync(); }
  @override
  void didUpdateWidget(_PulseLayer old) {
    super.didUpdateWidget(old);
    if (old.period != widget.period) { controller.stop(); controller.duration=widget.period; }
    sync();
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin:.45,end:1).animate(controller), child:widget.child);
}
