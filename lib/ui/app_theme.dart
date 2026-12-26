import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/appearance.dart';
import 'design_system/iconography.dart';
import 'design_system/glass_surface.dart';
import 'design_system/ui_style_availability.dart';

ThemeData sylphyTheme(
  Appearance? appearance,
  Brightness brightness, {
  String? fontFamily,
}) {
  final seed = appearance?.seed ?? Appearance.defaultSeed;
  final generated = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
  );
  final whiteContrast = 1.05 / (seed.computeLuminance() + .05);
  final dark = brightness == Brightness.dark;
  final md3 = UiStyleAvailability.effective(
    appearance?.uiStyle ?? UiStyle.material3,
  ) == UiStyle.material3;
  Color lightSurface(double alpha) =>
      Color.alphaBlend(seed.withValues(alpha: alpha), Colors.white);
  // The dark palette follows the charcoal layers used by modern music apps.
  // Keep the user's seed as the accent, not as the background colour.
  final scheme = generated.copyWith(
    primary: seed,
    onPrimary: whiteContrast >= 4.5 ? Colors.white : const Color(0xff101214),
    surface: dark
        ? const Color(0xff0f1417)
        : md3
        ? ((appearance?.solidBackground ?? true)
              ? Colors.white
              : lightSurface(.025))
        : null,
    surfaceDim: dark ? const Color(0xff0f1417) : md3 ? lightSurface(.11) : null,
    surfaceBright: dark ? const Color(0xff343e43) : md3 ? Colors.white : null,
    surfaceContainerLowest: dark
        ? const Color(0xff12191d)
        : md3 ? Colors.white : null,
    surfaceContainerLow: dark
        ? const Color(0xff1c2023)
        : md3 ? lightSurface(.045) : null,
    surfaceContainer: dark
        ? const Color(0xff22292d)
        : md3 ? lightSurface(.065) : null,
    surfaceContainerHigh: dark
        ? const Color(0xff2b3135)
        : md3 ? lightSurface(.085) : null,
    surfaceContainerHighest: dark
        ? const Color(0xff323b40)
        : md3 ? lightSurface(.11) : null,
    onSurface: dark ? const Color(0xffe7ebee) : null,
    onSurfaceVariant: dark ? const Color(0xffb0bac0) : null,
    outlineVariant: dark ? const Color(0xff424c52) : null,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      textColor: scheme.onSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 10,
      horizontalTitleGap: 12,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: scheme.primary.withValues(alpha: dark ? .20 : .12),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
        color: states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.onSurfaceVariant,
        size: 24,
      )),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(3),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    ),
    actionIconTheme: !md3 || (appearance != null && appearance.iconFamily != UiIconFamily.material)
        ? ActionIconThemeData(
            backButtonIconBuilder: (_) => const SylphyNavigationGlyph(Icons.arrow_back),
            closeButtonIconBuilder: (_) => const SylphyNavigationGlyph(Icons.close),
          )
        : null,
    cardTheme: md3
        ? CardThemeData(
            elevation: 0,
            color: scheme.surfaceContainerLow,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          )
        : null,
    dividerTheme: md3
        ? DividerThemeData(color: scheme.outlineVariant.withValues(alpha: .55))
        : null,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: scheme.onSurface,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: scheme.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
