import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/player_layout.dart';
import 'blurred_cover_backdrop.dart';

/// Shared atmosphere for the live player and layout preview. It follows the
/// active light/dark theme and the global solid-background preference; the
/// blurred cover is deliberately opt-in through the ambient switch.
class PlayerBackdrop extends StatelessWidget {
  const PlayerBackdrop({
    super.key,
    required this.app,
    required this.track,
    this.background = PlayerBackground.album,
    this.opacity = .65,
    this.showAmbientBlur = true,
    this.layoutOwnsBlur = false,
  });
  final SylphyApp app;
  final Track? track;
  final PlayerBackground background;
  final double opacity;
  final bool showAmbientBlur, layoutOwnsBlur;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final base = app.appearance.solidBackground && light
        ? Colors.white
        : scheme.surface;
    final coverBlur =
        showAmbientBlur &&
        background == PlayerBackground.album &&
        (layoutOwnsBlur || app.appearance.ambient) &&
        track != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base),
        if (background == PlayerBackground.gradient)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  scheme.primaryContainer.withValues(alpha: opacity),
                  scheme.surface,
                  scheme.secondaryContainer.withValues(alpha: opacity),
                ],
                stops: const [0, .52, 1],
              ),
            ),
          ),
        if (coverBlur)
          BlurredCoverBackdrop(app: app, track: track!, opacity: opacity),
        if (coverBlur)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: light
                    ? [
                        Colors.white.withValues(alpha: .42),
                        scheme.surface.withValues(alpha: .34),
                        Colors.white.withValues(alpha: .78),
                      ]
                    : [
                        scheme.surface.withValues(alpha: .40),
                        scheme.surface.withValues(alpha: .52),
                        scheme.surface.withValues(alpha: .82),
                      ],
                stops: const [0, .42, 1],
              ),
            ),
          ),
      ],
    );
  }
}
