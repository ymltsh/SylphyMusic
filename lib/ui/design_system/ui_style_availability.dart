import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../../core/appearance.dart';

/// Platform support for selecting Miuix in Settings.
class UiStyleAvailability {
  const UiStyleAvailability._();

  static bool get _isHarmonyOS =>
      !kIsWeb && Platform.operatingSystem == 'ohos';

  static bool get miuixAvailable =>
      effective(UiStyle.miuix) == UiStyle.miuix;

  /// Keep Android's existing first-run default. On HarmonyOS the style is
  /// available for selection, but the initial Material 3 preference stays.
  static bool get miuixDefault =>
      !kIsWeb && !_isHarmonyOS &&
      defaultTargetPlatform == TargetPlatform.android;

  /// Stored preferences are intentionally never overwritten by this fallback.
  static UiStyle effective(
    UiStyle selected, {
    bool? web,
    TargetPlatform? platform,
  }) {
    final isWeb = web ?? kIsWeb;
    final target = platform ?? defaultTargetPlatform;
    return selected == UiStyle.miuix &&
            !isWeb &&
            (target == TargetPlatform.android ||
                target.name == 'ohos' ||
                (platform == null && _isHarmonyOS))
        ? UiStyle.miuix
        : UiStyle.material3;
  }
}
