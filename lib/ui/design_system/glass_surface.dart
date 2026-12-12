import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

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
  });

  final Widget child;
  final MiuixBackdrop? backdrop;
  final bool enabled, panel;
  final double radius;
  final Color? color;

  static final _blur = ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16);

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fill = color ?? theme.colorScheme.surfaceContainer;
    final shape = MiuixGlassShape(cornerRadius: radius);
    if (backdrop != null) {
      return MiuixGlass(
        backdrop: backdrop,
        shape: shape,
        fill: fill,
        // Menus and full-width bars use readable OS4 material blending.
        // Floating controls use the native refractive glass shader.
        material: panel ? MiuixGlassMaterials.popupViewGlass(dark) : null,
        shading: !panel,
        stroke: MiuixGlassStrokes.small(dark),
        child: child,
      );
    }
    // Route-local sheets and controls may have no owned backdrop. Do not
    // reuse a stale shell snapshot or create another full-page capture.
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: _blur,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill.withValues(alpha: dark ? .87 : .84),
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
