import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../plugins/plugin_player_styles.dart';
import '../cover_art.dart';
import '../plugin_resource_image.dart';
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

/// Apply shared text properties while keeping the semantic content and actions.
TextStyle applyPluginTextStyle(BuildContext context, TextStyle base,
    Map<String,Object> options, {String? state}) {
  Object? value(String key) {
    if (state != null) {
      final override = options[state + key[0].toUpperCase() + key.substring(1)];
      if (override != null) return override;
    }
    return options[key];
  }
  double? number(String key) => (value(key) as num?)?.toDouble();
  final fallback = base.color ?? Theme.of(context).colorScheme.onSurface;
  final color = visualColor(context, value('color'), fallback);
  final opacity = number('opacity');
  final shadow = value('shadowColor'), blur = number('shadowBlur'),
      dx = number('shadowOffsetX'), dy = number('shadowOffsetY');
  return base.copyWith(
    color: opacity == null ? color : color.withValues(alpha: color.a * opacity),
    fontSize: number('fontSize'), height: number('lineHeight'),
    letterSpacing: number('letterSpacing'), wordSpacing: number('wordSpacing'),
    shadows: shadow == null && blur == null && dx == null && dy == null
        ? null : [Shadow(color: visualColor(context, shadow, color),
            blurRadius: blur ?? 0, offset: Offset(dx ?? 0, dy ?? 0))],
  );
}

/// Shared layer renderer for cover, background and decoration. It owns no
/// playback action and never calls guest code. The native ticker is scoped to
/// a visible layer and paused when playback stops.
class PluginVisualLayers extends StatelessWidget {
  const PluginVisualLayers({
    super.key, required this.style, required this.app, required this.track,
    required this.preview, required this.playing, this.motion = true,
    this.strength = 1, this.speed = 1, this.pluginId,
  });
  final PluginPlayerStyle style;
  final String? pluginId;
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
      return _layers(context, style.layers, width, height, animate, clip: Clip.hardEdge);
    }),
  );

  Widget _layers(BuildContext context, List<PluginVisualLayer> nodes,
      double width, double height, bool animate, {Clip clip = Clip.none}) => Stack(
    fit: StackFit.expand,
    clipBehavior: clip,
    children: [
      for (final (i, layer) in nodes.indexed)
        Positioned(
          key: ValueKey((style.id, i, layer.kind)),
          left: layer.x * width, top: layer.y * height,
          width: layer.width * width, height: layer.height * height,
          child: _layer(context, layer, layer.width * width, layer.height * height, animate),
        ),
    ],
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
    if (l.kind == 'group') {
      final content = _layers(context, l.children, w, h, animate);
      child = l.circular ? ClipOval(child: content)
          : l.radius > 0 ? ClipRRect(borderRadius: radius, child: content) : content;
    } else if (l.kind == 'artwork') {
      final current = track;
      final art = current == null
          ? ColoredBox(color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Center(child: Icon(Icons.album_outlined)))
          : FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge,
              child: SizedBox.square(dimension: math.max(w,h),
                child: CoverArt(app:app,track:current,size:math.max(w,h),borderRadius:0)));
      child = l.circular ? ClipOval(child: art)
          : ClipRRect(borderRadius: radius, child: art);
    } else if (l.kind == 'text') {
      final value = switch (l.bind) {
        'track.title' => track?.title ?? '',
        'track.artist' => track?.artist ?? '',
        'track.album' => track?.album ?? '',
        _ => l.text ?? '',
      };
      final align = switch (l.textAlign) {
        'left' => TextAlign.left, 'right' => TextAlign.right,
        'start' => TextAlign.start, 'end' => TextAlign.end, _ => TextAlign.center,
      };
      final alignment = switch (align) {
        TextAlign.left => Alignment.centerLeft,
        TextAlign.right => Alignment.centerRight,
        TextAlign.start => AlignmentDirectional.centerStart,
        TextAlign.end => AlignmentDirectional.centerEnd,
        _ => Alignment.center,
      };
      child = Align(alignment: alignment, child: Text(value,
        style: applyPluginTextStyle(context, TextStyle(fontSize: 20, color: colors.first), l.textStyle),
        textAlign: align, maxLines: l.maxLines, overflow: TextOverflow.ellipsis));
    } else if (l.kind == 'image') {
      final id = pluginId;
      final session = id == null ? null : app.plugins.uiSession(id);
      final pixels = math.max(w, h) * MediaQuery.devicePixelRatioOf(context);
      final decodeSide = pixels <= 256 ? 256 : pixels <= 512 ? 512 : pixels <= 1024 ? 1024 : 2048;
      final fit = switch (l.fit) {
        'cover' => BoxFit.cover, 'fill' => BoxFit.fill, _ => BoxFit.contain,
      };
      final image = id == null || session == null || l.asset == null
          ? const SizedBox.expand()
          : PluginResourceImage.asset(service: app.plugins, pluginId: id,
              session: session, assetPath: l.asset!, width: w, height: h,
              fit: fit, decodeSide: decodeSide);
      child = l.circular ? ClipOval(child: image) : ClipRRect(borderRadius: radius, child: image);
    } else if (l.kind == 'path') {
      child = CustomPaint(painter: _VisualPathPainter(l, colors, gradient,
          visualColor(context, l.strokeColor, colors.first)));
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
    final alpha = l.kind == 'group' || (l.kind == 'artwork' && style.target == PlayerStyleTarget.cover)
        ? l.opacity : l.opacity * strength;
    child = Opacity(opacity: alpha.clamp(0.0,1.0).toDouble(), child: child);
    final anchor = Alignment(l.anchorX * 2 - 1, l.anchorY * 2 - 1);
    if (l.scaleX != 1 || l.scaleY != 1) {
      child = Transform.scale(scaleX: l.scaleX, scaleY: l.scaleY, alignment: anchor, child: child);
    }
    if (l.rotation != 0) {
      child = Transform.rotate(angle: l.rotation * math.pi / 180, alignment: anchor, child: child);
    }
    final period = Duration(milliseconds: (l.period * 1000 / speed).round());
    if (l.motion == 'rotate') {
      child = RotatingCover(enabled: animate, playing: playing, period: period, alignment: anchor, child: child);
    } else if (l.motion == 'pulse') {
      child = _PulseLayer(enabled: animate && playing, period: period, child: child);
    }
    return child;
  }
}

class _VisualPathPainter extends CustomPainter {
  const _VisualPathPainter(this.layer, this.colors, this.gradient, this.strokeColor);
  final PluginVisualLayer layer;
  final List<Color> colors;
  final Gradient? gradient;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final command in layer.path) {
      double x(int i) => (command[i] as double) * size.width;
      double y(int i) => (command[i] as double) * size.height;
      switch (command.first) {
        case 'M': path.moveTo(x(1), y(2));
        case 'L': path.lineTo(x(1), y(2));
        case 'Q': path.quadraticBezierTo(x(1), y(2), x(3), y(4));
        case 'C': path.cubicTo(x(1), y(2), x(3), y(4), x(5), y(6));
        case 'A': path.arcToPoint(Offset(x(6), y(7)),
          radius: Radius.elliptical(x(1), y(2)), rotation: command[3] as double,
          largeArc: command[4] == 1, clockwise: command[5] == 1);
        case 'Z': path.close();
      }
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (layer.pathPaint != 'stroke') {
      final fill = Paint()..color = colors.first;
      if (gradient != null) fill.shader = gradient!.createShader(Offset.zero & size);
      canvas.drawPath(path, fill);
    }
    if (layer.pathPaint != 'fill') {
      canvas.drawPath(path, Paint()..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = layer.stroke * size.shortestSide
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VisualPathPainter oldDelegate) =>
      oldDelegate.layer != layer || oldDelegate.gradient != gradient ||
      oldDelegate.strokeColor != strokeColor || oldDelegate.colors.first != colors.first;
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
