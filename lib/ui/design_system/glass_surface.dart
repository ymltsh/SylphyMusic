import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../core/appearance.dart';
import 'iconography.dart';
import 'miuix_adaptive.dart';

/// Untinted live backdrop blur. No color layer, shader tint or snapshot.
class SylphyNeutralBlur extends StatelessWidget {
  const SylphyNeutralBlur({
    super.key,
    required this.child,
    this.sigma = 24,
    this.radius = 0,
  });

  final Widget child;
  final double sigma, radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: child,
    ),
  );
}

/// A top-aligned, untinted blur that disappears into the scrolling content.
/// The shader is used only on renderers with image-filter support. Other
/// renderers use a small number of separately clipped Gaussian blur bands.
class SylphyProgressiveHeaderBlur extends StatefulWidget {
  const SylphyProgressiveHeaderBlur({super.key});

  @override
  State<SylphyProgressiveHeaderBlur> createState() =>
      _SylphyProgressiveHeaderBlurState();
}

class _SylphyProgressiveHeaderBlurState
    extends State<SylphyProgressiveHeaderBlur> {
  static Future<ui.FragmentProgram>? _program;
  ui.FragmentShader? _horizontal, _vertical;
  ui.ImageFilter? _filter;
  double? _height, _ratio;

  @override
  void initState() {
    super.initState();
    if (ui.ImageFilter.isShaderFilterSupported) _load();
  }

  Future<void> _load() async {
    try {
      final program = await (_program ??= ui.FragmentProgram.fromAsset(
        'shaders/progressive_header_blur.frag',
      ));
      if (!mounted) return;
      setState(() {
        _horizontal = program.fragmentShader();
        _vertical = program.fragmentShader();
      });
    } catch (error) {
      // A missing/unsupported shader must not remove the header or its blur.
      debugPrint('Progressive header blur unavailable: $error');
    }
  }

  ui.ImageFilter? _forHeight(double height, double ratio) {
    final horizontal = _horizontal, vertical = _vertical;
    if (horizontal == null || vertical == null) return null;
    if (_filter != null && _height == height && _ratio == ratio) {
      return _filter;
    }
    // The first two uniforms and the first sampler are supplied by Flutter.
    // Filter coordinates use the texture's physical pixels; headers are at
    // the top of the viewport, including the status-bar inset.
    for (final (shader, axis) in [(horizontal, 0.0), (vertical, 1.0)]) {
      shader.setFloat(2, height * ratio);
      shader.setFloat(3, 24 * ratio);
      shader.setFloat(4, axis);
    }
    _height = height;
    _ratio = ratio;
    return _filter = ui.ImageFilter.compose(
      inner: ui.ImageFilter.shader(horizontal,
        filterQuality: ui.FilterQuality.low),
      outer: ui.ImageFilter.shader(vertical,
        filterQuality: ui.FilterQuality.low),
    );
  }

  @override
  void dispose() {
    _horizontal?.dispose();
    _vertical?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(builder: (context, constraints) {
      final height = constraints.maxHeight;
      if (!height.isFinite || height <= 0) return const SizedBox.shrink();
      final filter = _forHeight(height, ratio);
      if (filter != null) {
        return ClipRect(
          child: BackdropFilter(
            filter: filter,
            child: const SizedBox.expand(),
          ),
        );
      }
      // Non-overlapping clips, not a ShaderMask around a BackdropFilter:
      // such a mask can lose the live backdrop on Impeller. The final strip
      // is left untouched so there is no full-strength cutoff.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (flex, sigma) in const [
            (32, 24.0), (20, 19.0), (16, 12.0),
            (14, 6.0), (12, 2.0),
          ])
            Expanded(
              flex: flex,
              child: SylphyNeutralBlur(sigma: sigma,
                child: const SizedBox.expand()),
            ),
          const Spacer(flex: 6),
        ],
      );
    });
  }
}

/// A shared surface for floating chrome. A sampled OS4 surface must always
/// be a sibling of its capture, never a descendant of the captured content.
/// Overlays without a safe snapshot can use clipped live frost instead.
class SylphyGlassSurface extends StatelessWidget {
  const SylphyGlassSurface({
    super.key,
    required this.child,
    this.backdrop,
    this.enabled = false,
    this.radius = 24,
    this.panel = false,
    this.color,
    this.materialOverride,
  });

  final Widget child;
  final MiuixBackdrop? backdrop;
  final bool enabled, panel;
  final double radius;
  final Color? color;
  final UiSurfaceMaterial? materialOverride;

  static final _blur = ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16);
  static final _hyperBlur = ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24);

  @override
  Widget build(BuildContext context) {
    final material = materialOverride ?? SylphyIconScope.materialOf(context);
    if (!enabled || material == UiSurfaceMaterial.standard ||
        MediaQuery.highContrastOf(context)) return child;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    if (material == UiSurfaceMaterial.softGlass) {
      // Frost is the real backdrop, not an almost-opaque colored panel.
      return SylphyNeutralBlur(
        sigma: 28,
        radius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: .09),
            ),
          ),
          child: child,
        ),
      );
    }
    final fill = color ?? theme.colorScheme.surfaceContainer;
    final shape = MiuixGlassShape(cornerRadius: radius);
    if (backdrop != null) {
      return MiuixGlass(
        backdrop: backdrop,
        shape: shape,
        fill: fill,
        // Menus and full-width bars use readable OS4 material blending.
        // Floating controls use the native refractive glass shader.
        material: panel ? MiuixGlassMaterials.popupViewGlass(dark)
            : material == UiSurfaceMaterial.hyperGlass
                ? MiuixGlassMaterials.puredThinGlass(dark) : null,
        shading: !panel && material == UiSurfaceMaterial.liquidGlass,
        stroke: MiuixGlassStrokes.small(dark),
        child: child,
      );
    }
    // Route-local sheets and controls may have no owned backdrop. Do not
    // reuse a stale shell snapshot or create another full-page capture.
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: switch (material) {
          UiSurfaceMaterial.hyperGlass => _hyperBlur,
          _ => _blur,
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill.withValues(alpha: panel
                ? switch (material) {
                    UiSurfaceMaterial.hyperGlass => dark ? .88 : .86,
                    _ => dark ? .92 : .90,
                  }
                : material == UiSurfaceMaterial.hyperGlass
                    ? (dark ? .78 : .70) : (dark ? .87 : .84)),
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: .09),
            ),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: child,
        ),
      ),
    );
  }
}


/// Icon-only capsule for navigation-level actions. The enclosing IconButton
/// or PopupMenuButton retains the gesture, focus and accessibility behavior.
class SylphyNavigationGlyph extends StatelessWidget {
  const SylphyNavigationGlyph(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final glyph = SylphyIcon(icon, size: 22);
    if (!SylphyMiuixStyle.enabled(context)) return glyph;
    final scheme = Theme.of(context).colorScheme;
    final material = SylphyIconScope.materialOf(context);
    final glass = material != UiSurfaceMaterial.standard &&
        !MediaQuery.highContrastOf(context);
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
        dimension: 40,
        child: SylphyGlassSurface(
          enabled: glass,
          radius: 20,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: glass ? Colors.transparent : scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant.withValues(alpha: .45)),
            ),
            child: Center(child: glyph),
          ),
        ),
      ),
    );
  }
}

/// Reveal a bounded glass menu from the trigger edge without scaling or
/// fading the backdrop filter itself. Only its visible clip changes.
class SylphyMenuReveal extends StatelessWidget {
  const SylphyMenuReveal({
    super.key,
    required this.animation,
    required this.alignment,
    required this.child,
  });

  final Animation<double> animation;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return ClipRect(
      clipper: _MenuRevealClipper(animation, alignment),
      child: child,
    );
  }
}

class _MenuRevealClipper extends CustomClipper<Rect> {
  _MenuRevealClipper(this.animation, this.alignment)
      : super(reclip: animation);

  final Animation<double> animation;
  final Alignment alignment;

  @override
  Rect getClip(Size size) {
    final value = animation.value.clamp(0.0, 1.0).toDouble();
    final horizontal = Curves.easeOutCubic.transform(
      (value / .65).clamp(0.0, 1.0).toDouble(),
    );
    final vertical = Curves.easeOutCubic.transform(value);
    return alignment.inscribe(
      Size(size.width * (.65 + .35 * horizontal), size.height * vertical),
      Offset.zero & size,
    );
  }

  @override
  bool shouldReclip(covariant _MenuRevealClipper oldClipper) =>
      oldClipper.animation != animation || oldClipper.alignment != alignment;
}

/// Restore native-style stagger after multiple entries are wrapped in one
/// glass surface. Only menu rows fade; the sampled background stays stable.
class SylphyMenuRowMotion extends StatelessWidget {
  const SylphyMenuRowMotion({
    super.key,
    required this.index,
    required this.count,
    required this.child,
  });

  final int index, count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final start = .10 + .38 * index / (count > 1 ? count - 1 : 1);
        final t = Interval(start, start + .45, curve: Curves.easeOutCubic)
            .transform(animation.value.clamp(0.0, 1.0).toDouble());
        return IgnorePointer(
          ignoring: t < .65,
          child: Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, -6 * (1 - t)),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
