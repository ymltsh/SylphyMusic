import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../miuix/miuix_iconography.dart';
import '../../core/appearance.dart';
import 'iconography.dart';

/// Reports the effective selection while the theme bridge stays mounted.
class SylphyMiuixStyle extends InheritedWidget {
  const SylphyMiuixStyle({
    super.key,
    required this.active,
    required super.child,
  });

  final bool active;

  static bool enabled(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SylphyMiuixStyle>()?.active ??
      false;

  @override
  bool updateShouldNotify(SylphyMiuixStyle oldWidget) =>
      active != oldWidget.active;

  static ShapeBorder cardShape(
    BuildContext context, {
    required double cornerRadius,
  }) => enabled(context)
      ? MiuixSquircleBorder(cornerRadius: cornerRadius)
      : RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerRadius),
        );

  /// An InputDecoration compatible with the existing TextField and its
  /// controller, debounce and submit callbacks. No new search state is created.
  static InputDecoration searchDecoration(
    BuildContext context, {
    required String hintText,
    Widget? suffixIcon,
    bool prominent = false,
  }) {
    final miuix = enabled(context);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = miuix ? MiuixTheme.of(context).colors : null;
    final foreground = colors?.onSurfaceVariantSummary ?? scheme.onSurfaceVariant;
    final fill = prominent && miuix && !dark
        ? Colors.white
        : colors?.surfaceContainer ?? scheme.surfaceContainerLow;
    final radius = BorderRadius.circular(miuix ? 999 : 22);
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: scheme.onSurface.withValues(alpha: dark ? .16 : .10),
      ),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: foreground, fontSize: 14),
      prefixIcon: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SylphyIcon(Icons.search_rounded, size: 22, color: foreground),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      filled: true,
      fillColor: fill,
      isDense: true,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}

/// A tinted squircle icon with the caller's existing Material treatment.
class SylphyAdaptiveQuickIcon extends StatelessWidget {
  const SylphyAdaptiveQuickIcon({
    super.key,
    required this.icon,
    required this.materialIcon,
    this.compact = false,
  });

  final IconData icon;
  final Widget materialIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!SylphyMiuixStyle.enabled(context)) return materialIcon;

    final primary = MiuixTheme.of(context).colors.primary;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: primary.withValues(alpha: .10),
        shape: const MiuixSquircleBorder(cornerRadius: 14),
      ),
      child: SizedBox.square(
        dimension: compact ? 38 : 46,
        child: SylphyIconScope.of(context) == UiIconFamily.material
            ? MiuixIcon(
                icon: SylphyMiuixIconography.rounded(icon),
                tint: primary,
                size: compact ? 20 : 24,
              )
            : Center(
                child: SylphyIcon(icon, color: primary, size: compact ? 20 : 24),
              ),
      ),
    );
  }
}

/// Use native MiuixCard to restyle a section without changing its children,
/// their callbacks, or the original page's grid/list arrangement.
class SylphyAdaptiveCard extends StatelessWidget {
  const SylphyAdaptiveCard({
    super.key,
    required this.child,
    this.cornerRadius,
    this.materialFilled = false,
    this.materialOutlined = false,
  }) : assert(!(materialFilled && materialOutlined));

  final Widget child;
  final double? cornerRadius;
  final bool materialFilled;
  final bool materialOutlined;

  @override
  Widget build(BuildContext context) {
    final miuix = SylphyMiuixStyle.enabled(context);
    final radius = cornerRadius ?? (miuix ? 24.0 : 20.0);
    if (!miuix) {
      final scheme = Theme.of(context).colorScheme;
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      );
      if (materialFilled) {
        return Card.filled(
          color: scheme.surfaceContainerLow,
          elevation: 0,
          shape: shape,
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: child,
        );
      }
      if (materialOutlined) {
        return Card.outlined(
          color: scheme.surfaceContainerLow,
          elevation: 0,
          shape: shape.copyWith(
            side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .6)),
          ),
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: child,
        );
      }
      return Card(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: shape,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }
    final shape = MiuixSquircleBorder(cornerRadius: radius);
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: MiuixCard(
        cornerRadius: radius,
        // Put settings tiles' ink above the Miuix surface.
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

/// Replacement for a plain InkWell whose child owns no tap or long press.
/// Keeps the supplied child layout unchanged in both styles.
class SylphyAdaptivePressable extends StatelessWidget {
  const SylphyAdaptivePressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.cornerRadius = 16,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    if (!SylphyMiuixStyle.enabled(context) || onTap == null) {
      return InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(cornerRadius),
        child: child,
      );
    }
    return MiuixPressable(
      onPressed: onTap,
      onLongPress: onLongPress,
      feedbackType: MiuixPressFeedbackType.sink,
      // Song rows and grid cards must not shrink by the library's default 6%.
      sinkAmount: 0.98,
      shape: MiuixSquircleBorder(cornerRadius: cornerRadius),
      child: child,
    );
  }
}

/// Only adds a gesture in Miuix mode. Use this when the Material child
/// (e.g. ListTile) already handles taps and must keep its original InkWell.
class SylphyMiuixPressable extends StatelessWidget {
  const SylphyMiuixPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.cornerRadius = 16,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    if (!SylphyMiuixStyle.enabled(context) || onTap == null) return child;
    return MiuixPressable(
      onPressed: onTap,
      onLongPress: onLongPress,
      feedbackType: MiuixPressFeedbackType.sink,
      sinkAmount: 0.99,
      shape: MiuixSquircleBorder(cornerRadius: cornerRadius),
      child: child,
    );
  }
}
