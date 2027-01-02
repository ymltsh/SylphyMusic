import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

class HeaderBlurScope extends InheritedWidget {
  const HeaderBlurScope({
    super.key,
    required this.downsample,
    required super.child,
  });

  final bool downsample;

  static bool supported(BuildContext context) =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      ui.ImageFilter.isShaderFilterSupported &&
      MediaQuery.devicePixelRatioOf(context) >= 2;

  @override
  bool updateShouldNotify(HeaderBlurScope oldWidget) =>
      downsample != oldWidget.downsample;
}

/// Untinted live progressive blur. The renderer supplies the backdrop texture;
/// no screenshots, overlapping strips, or theme-color masks are involved.
class SylphyProgressiveHeaderBlur extends StatefulWidget {
  const SylphyProgressiveHeaderBlur({super.key});

  @override
  State<SylphyProgressiveHeaderBlur> createState() =>
      _SylphyProgressiveHeaderBlurState();
}

class _SylphyProgressiveHeaderBlurState
    extends State<SylphyProgressiveHeaderBlur> {
  static Future<ui.FragmentProgram>? _loading;
  static final _fallback = ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9);
  ui.FragmentProgram? _program;

  @override
  void initState() {
    super.initState();
    if (ui.ImageFilter.isShaderFilterSupported) _load();
  }

  Future<void> _load() async {
    try {
      final program = await (_loading ??= ui.FragmentProgram.fromAsset(
        'shaders/progressive_header_blur.frag',
      ));
      if (mounted) setState(() => _program = program);
    } catch (error) {
      _loading = null;
      debugPrint('Progressive header blur unavailable: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final program = _program;
    final scope = context.dependOnInheritedWidgetOfExactType<HeaderBlurScope>();
    final downsample =
        scope?.downsample == true && HeaderBlurScope.supported(context);
    return ClipRect(
      child: program == null
          ? BackdropFilter(
              filter: _fallback,
              child: const SizedBox.expand(),
            )
          : _ProgressiveHeaderFilter(
              downsample: downsample,
              program: program,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
              child: const SizedBox.expand(),
            ),
    );
  }
}

class _ProgressiveHeaderFilter extends SingleChildRenderObjectWidget {
  const _ProgressiveHeaderFilter({
    required this.downsample,
    required this.program,
    required this.devicePixelRatio,
    required super.child,
  });

  final bool downsample;
  final ui.FragmentProgram program;
  final double devicePixelRatio;

  @override
  _RenderProgressiveHeaderFilter createRenderObject(BuildContext context) =>
      _RenderProgressiveHeaderFilter(program, devicePixelRatio, downsample);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderProgressiveHeaderFilter renderObject,
  ) {
    renderObject.configure(devicePixelRatio, downsample);
  }
}

/// Resolve the header in physical backdrop coordinates at paint time, not
/// from LayoutBuilder's logical height alone. A new filter is needed only
/// when the rectangle, device scale or sampling mode changes.
class _RenderProgressiveHeaderFilter extends RenderProxyBox {
  _RenderProgressiveHeaderFilter(
    ui.FragmentProgram program,
    this._ratio,
    this._downsample,
  )
    : _horizontal = program.fragmentShader(),
      _vertical = program.fragmentShader();

  final ui.FragmentShader _horizontal, _vertical;

  static final _half = ui.ImageFilter.matrix(
    Matrix4.diagonal3Values(0.5, 0.5, 1).storage,
    filterQuality: ui.FilterQuality.low,
  );

  // Impeller pads intermediate textures with one transparent texel.
  // At half resolution that can expose two rows of sharp content at the
  // top. Extend the blurred edge above the clip, keeping the bottom fixed.
  ui.ImageFilter _restoreHeader(double physicalHeight) {
    const guard = 2.0;
    final scaleY = 2 * (1 + guard / physicalHeight);
    final matrix = Matrix4.diagonal3Values(2, scaleY, 1)
      ..setEntry(1, 3, -guard / _ratio);
    return ui.ImageFilter.matrix(
      matrix.storage,
      filterQuality: ui.FilterQuality.low,
    );
  }

  double _ratio;
  bool _downsample;
  Rect? _lastRect;
  ui.ImageFilter? _filter;

  void configure(double ratio, bool downsample) {
    if (ratio == _ratio && downsample == _downsample) return;
    _ratio = ratio;
    _downsample = downsample;
    _lastRect = null;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || size.isEmpty) {
      layer = null;
      return;
    }
    final logical = MatrixUtils.transformRect(
      getTransformTo(null),
      Offset.zero & size,
    );
    final rect = Rect.fromLTRB(
      logical.left * _ratio,
      logical.top * _ratio,
      logical.right * _ratio,
      logical.bottom * _ratio,
    );
    if (rect != _lastRect || _filter == null) {
      // Root Android headers share the backdrop origin. Halve both axes
      // before the two Gaussian passes, then restore the original bounds.
      // The linear downsample averages each 2x2 block without sparse taps.
      final downsample =
          _downsample && rect.height > 0 && rect.top == 0 && rect.left == 0;
      final scale = downsample ? 0.5 : 1.0;
      final sigma = (8.0 * _ratio).clamp(0.0, 36.0).toDouble() * scale;
      for (final (shader, axis) in [
        (_horizontal, 0.0),
        (_vertical, 1.0),
      ]) {
        // Indices 0 and 1, and sampler 0, are set by Flutter.
        shader
          ..setFloat(2, rect.top * scale)
          ..setFloat(3, rect.height * scale)
          ..setFloat(4, sigma)
          ..setFloat(5, axis);
      }
      // For a Y-dependent radius, the vertical pass goes first so the
      // following horizontal pass uses the same radius along each row.
      final blur = ui.ImageFilter.compose(
        inner: ui.ImageFilter.shader(
          _vertical,
          filterQuality: ui.FilterQuality.low,
        ),
        outer: ui.ImageFilter.shader(
          _horizontal,
          filterQuality: ui.FilterQuality.low,
        ),
      );
      _filter = downsample
          ? ui.ImageFilter.compose(
              inner: ui.ImageFilter.compose(inner: _half, outer: blur),
              outer: _restoreHeader(rect.height),
            )
          : blur;
      _lastRect = rect;
    }
    final backdrop = (layer ??= BackdropFilterLayer()) as BackdropFilterLayer;
    backdrop.filter = _filter;
    context.pushLayer(backdrop, super.paint, offset);
  }

  @override
  void dispose() {
    layer = null;
    _filter = null;
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }
}

/// The default floating chrome used by the mini-player and Miuix dock.
/// Both share the live backdrop, clipping and shadow; callers own their
/// shape, content and opaque fallback. No additional backdrop capture.
class SylphyFloatingSurface extends StatelessWidget {
  const SylphyFloatingSurface({
    super.key,
    required this.shape,
    required this.blur,
    required this.child,
  });

  final ShapeBorder shape;
  final bool blur;
  final Widget child;

  static final _blur = ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final miuix = SylphyMiuixStyle.enabled(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: miuix ? .13 : .09),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: blur && !MediaQuery.highContrastOf(context)
            ? BackdropFilter(filter: _blur, child: child)
            : child,
      ),
    );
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
