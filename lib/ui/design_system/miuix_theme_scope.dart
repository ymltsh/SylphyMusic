import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../core/appearance.dart';
import 'miuix_adaptive.dart';
import 'ui_style_availability.dart';

/// Supplies a Miuix theme to the existing Navigator without creating another
/// MaterialApp. The nested Material theme provides compatible colors to pages
/// that have not yet been migrated to native Miuix widgets.
class MiuixThemeScope extends StatelessWidget {
  const MiuixThemeScope({
    super.key,
    required this.appearance,
    required this.child,
  });

  final Appearance appearance;
  final Widget child;

  static MiuixColorSchemeMode schemeMode(ThemeMode mode) => switch (mode) {
    ThemeMode.system => MiuixColorSchemeMode.monetSystem,
    ThemeMode.light => MiuixColorSchemeMode.monetLight,
    ThemeMode.dark => MiuixColorSchemeMode.monetDark,
  };

  @override
  Widget build(BuildContext context) {
    if (!UiStyleAvailability.miuixAvailable) return child;

    final useMiuix =
        UiStyleAvailability.effective(appearance.uiStyle) == UiStyle.miuix;
    final scopedChild = SylphyMiuixStyle(active: useMiuix, child: child);
    // Keep the Navigator and system bars mounted when the selection changes.
    return MiuixThemeController(
      colorSchemeMode: useMiuix
          ? schemeMode(appearance.mode)
          : MiuixColorSchemeMode.system,
      keyColor: appearance.seed,
      child: Builder(
        builder: (context) {
          final old = Theme.of(context);
          if (!useMiuix) return Theme(data: old, child: scopedChild);

          final colors = MiuixTheme.of(context).colors;
          final colorScheme = old.colorScheme.copyWith(
            primary: colors.primary,
            onPrimary: colors.onPrimary,
            primaryContainer: colors.primaryContainer,
            onPrimaryContainer: colors.onPrimaryContainer,
            secondary: colors.secondary,
            onSecondary: colors.onSecondary,
            surface: colors.surface,
            surfaceDim: colors.surface,
            surfaceBright: colors.surfaceContainerHighest,
            surfaceContainerLowest: colors.surface,
            surfaceContainerLow: Color.lerp(
              colors.surface, colors.surfaceContainer, .65,
            ),
            onSurface: colors.onSurface,
            onSurfaceVariant: colors.onSurfaceVariantSummary,
            outlineVariant: colors.outline.withValues(alpha: .45),
            surfaceContainer: colors.surfaceContainer,
            surfaceContainerHigh: colors.surfaceContainerHigh,
            surfaceContainerHighest: colors.surfaceContainerHighest,
            outline: colors.outline,
          );
          return Theme(
            data: old.copyWith(
              colorScheme: colorScheme,
              scaffoldBackgroundColor: colors.surface,
              iconTheme: old.iconTheme.copyWith(color: colors.onSurfaceVariantActions),
              listTileTheme: old.listTileTheme.copyWith(
                iconColor: colors.onSurfaceVariantActions,
                textColor: colors.onSurface,
                minVerticalPadding: 12,
              ),
              dividerTheme: old.dividerTheme.copyWith(
                color: colors.outline.withValues(alpha: .30),
              ),
              popupMenuTheme: old.popupMenuTheme.copyWith(
                color: colors.surfaceContainer,
                surfaceTintColor: Colors.transparent,
                shape: const MiuixSquircleBorder(cornerRadius: 20),
              ),
              menuTheme: MenuThemeData(
                style: MenuStyle(
                  backgroundColor: WidgetStatePropertyAll(colors.surfaceContainer),
                  surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
                  // Material MenuStyle requires an OutlinedBorder.
                  shape: const WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                  ),
                ),
              ),
              inputDecorationTheme: old.inputDecorationTheme.copyWith(
                fillColor: colors.surfaceContainer,
              ),
              // Material compatibility for pages not yet migrated to native widgets.
              cardTheme: old.cardTheme.copyWith(
                color: colors.surfaceContainer.withValues(alpha: .92),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              appBarTheme: old.appBarTheme.copyWith(
                backgroundColor: colors.surface,
                foregroundColor: colors.onSurface,
                titleTextStyle: old.appBarTheme.titleTextStyle?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
            child: scopedChild,
          );
        },
      ),
    );
  }
}
