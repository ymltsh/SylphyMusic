import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../core/appearance.dart';
import 'iconography.dart';
import 'glass_surface.dart';
import 'miuix_adaptive.dart';

/// Shared MD3/Miuix toolbar interaction. Positive delta means moving down
/// through the list; negative delta means scrolling back toward the top.
/// This never owns a ScrollController or modifies the library's SQL paging.
bool? sylphyToolbarFoldDecision({
  required bool folded,
  required double scrollOffset,
  required double scrollDelta,
}) {
  if (scrollOffset <= 12) return folded ? false : null;
  if (!folded && scrollOffset >= 56 && scrollDelta >= 3) return true;
  if (folded && scrollDelta <= -4) return false;
  return null;
}

/// Shared header: blur actual scrolling content, never paint a theme tint.
/// Standalone app bars without content behind them use the page surface.
class SylphyGradientHeader extends StatelessWidget {
  const SylphyGradientHeader({
    super.key,
    this.solidBackground = false,
    this.surfaceOverride,
    this.contentBehind = false,
  });

  final bool solidBackground;
  final Color? surfaceOverride;
  final bool contentBehind;

  @override
  Widget build(BuildContext context) {
    final surface = surfaceOverride ?? Theme.of(context).colorScheme.surface;
    if (!contentBehind || MediaQuery.highContrastOf(context)) {
      return IgnorePointer(child: ColoredBox(color: surface));
    }
    // The body paints beneath the AppBar. Fade the blur strength itself,
    // not a colored overlay; the toolbar foreground is painted separately.
    return const IgnorePointer(child: SylphyProgressiveHeaderBlur());
  }
}

/// Standalone pages keep an opaque, untinted header unless their body overlaps it.
AppBar sylphyGradientAppBar({
  Widget? leading,
  Widget? title,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
  bool contentBehind = false,
}) => AppBar(
  leading: leading,
  title: title,
  actions: actions,
  bottom: bottom,
  forceMaterialTransparency: contentBehind,
  backgroundColor: contentBehind ? Colors.transparent : null,
  surfaceTintColor: Colors.transparent,
  flexibleSpace: SylphyGradientHeader(contentBehind: contentBehind),
  scrolledUnderElevation: 0,
);

Color _headerControlColor(Color surface) => surface.withValues(alpha: 1);

/// Paint only the material's foreground treatment over the shared header.
/// No per-control backdrop, refraction shader, blur or shadow is needed.
ShapeDecoration _reusedHeaderDecoration(
  ThemeData theme,
  Color surface,
  StadiumBorder standardShape,
  UiSurfaceMaterial material,
) {
  final dark = theme.brightness == Brightness.dark;
  final scheme = theme.colorScheme;
  final stroke = MiuixGlassStrokes.small(dark);
  final liquidTint = surface.withValues(alpha: dark ? .28 : .20);
  return switch (material) {
    UiSurfaceMaterial.standard => ShapeDecoration(shape: standardShape),
    UiSurfaceMaterial.liquidGlass => ShapeDecoration(
      shape: StadiumBorder(
        side: BorderSide(
          width: stroke.width,
          color: Color.alphaBlend(
            stroke.primary.color.withValues(alpha: .45),
            scheme.outlineVariant.withValues(alpha: .40),
          ),
        ),
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.alphaBlend(
            stroke.primary.color.withValues(alpha: dark ? .18 : .36),
            liquidTint,
          ),
          liquidTint,
          Color.alphaBlend(
            stroke.secondary.color.withValues(alpha: .12),
            liquidTint,
          ),
        ],
        stops: const [0, .55, 1],
      ),
    ),
    UiSurfaceMaterial.hyperGlass => ShapeDecoration(
      color: surface.withValues(alpha: dark ? .54 : .48),
      shape: StadiumBorder(
        side: BorderSide(
          width: stroke.width,
          color: Color.alphaBlend(
            stroke.secondary.color.withValues(alpha: .22),
            scheme.outlineVariant.withValues(alpha: .45),
          ),
        ),
      ),
    ),
    // The progressive header supplies the frost. Keep the original soft rim.
    UiSurfaceMaterial.softGlass => ShapeDecoration(
      shape: StadiumBorder(
        side: BorderSide(color: scheme.onSurface.withValues(alpha: .09)),
      ),
    ),
  };
}

// The two header surfaces use identical height, shape and hit-target
// geometry, irrespective of the menu anchor or current material.
const _headerActionSize = 44.0;
const _headerActionGap = 8.0;

class _HeaderControlSurface extends StatelessWidget {
  const _HeaderControlSurface({
    super.key,
    required this.child,
    required this.count,
    this.backdrop,
    this.subtle = false,
    this.reuseHeaderBackdrop = false,
  });

  final Widget child;
  final int count;
  final bool subtle;
  final bool reuseHeaderBackdrop;
  final MiuixBackdrop? backdrop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final miuix = SylphyMiuixStyle.enabled(context);
    final palette = miuix ? MiuixTheme.of(context).colors : null;
    final surface = _headerControlColor(palette?.surface ?? scheme.surface);
    final highContrast = MediaQuery.highContrastOf(context);
    final soften = subtle && !highContrast;
    final shape = StadiumBorder(
      side: BorderSide(
        color: scheme.outlineVariant.withValues(alpha: soften ? .16 : .45),
      ),
    );
    final material = SylphyIconScope.materialOf(context);
    final reuseBackdrop = reuseHeaderBackdrop && !highContrast;
    final useGlass =
        !highContrast &&
        material != UiSurfaceMaterial.standard &&
        (backdrop != null || miuix);
    final contents = reuseBackdrop
        ? DecoratedBox(
            decoration: _reusedHeaderDecoration(
              theme,
              surface,
              shape,
              material,
            ),
            child: child,
          )
        : useGlass
        ? SylphyGlassSurface(
            enabled: true,
            backdrop: backdrop,
            radius: _headerActionSize / 2,
            color: surface,
            child: child,
          )
        : DecoratedBox(
            decoration: ShapeDecoration(
              shape: shape,
              color: soften ? surface.withValues(alpha: .24) : surface,
            ),
            child: child,
          );
    // AppBar and MenuAnchor may impose a taller slot. The actual painted
    // surface remains centered and exactly 44dp tall in either case.
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox(
        width: count * _headerActionSize,
        height: _headerActionSize,
        child: contents,
      ),
    );
  }
}

class _HeaderControlTarget extends StatelessWidget {
  const _HeaderControlTarget({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final miuix = SylphyMiuixStyle.enabled(context);
    final scheme = Theme.of(context).colorScheme;
    final foreground = miuix
        ? MiuixTheme.of(context).colors.onSurface
        : scheme.onSurface;
    final glyph = SizedBox.square(
      dimension: _headerActionSize,
      child: Center(
        child: SylphyIcon(
          icon,
          color: onPressed == null ? foreground.withValues(alpha: .38) : foreground,
          size: 24,
        ),
      ),
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        label: tooltip,
        button: true,
        enabled: onPressed != null,
        child: miuix
            ? MiuixPressable(
                onPressed: onPressed,
                enabled: onPressed != null,
                shape: const StadiumBorder(),
                feedbackType: MiuixPressFeedbackType.sink,
                sinkAmount: .97,
                child: glyph,
              )
            : Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onPressed,
                  customBorder: const StadiumBorder(),
                  child: glyph,
                ),
              ),
      ),
    );
  }
}

class SylphyHeaderAction extends StatelessWidget {
  const SylphyHeaderAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.backdrop,
    this.subtle = false,
    this.reuseHeaderBackdrop = false,
  });

  final MiuixBackdrop? backdrop;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool subtle;
  final bool reuseHeaderBackdrop;

  @override
  Widget build(BuildContext context) => _HeaderControlSurface(
    count: 1,
    backdrop: backdrop,
    subtle: subtle,
    reuseHeaderBackdrop: reuseHeaderBackdrop,
    child: _HeaderControlTarget(
      icon: icon,
      tooltip: tooltip,
      onPressed: onPressed,
    ),
  );
}

/// Search and Settings share a pill with two independent hit targets.
class SylphyHeaderActionCapsule extends StatelessWidget {
  const SylphyHeaderActionCapsule({
    super.key,
    required this.onSearch,
    required this.onSettings,
    this.backdrop,
    this.reuseHeaderBackdrop = false,
  });

  final MiuixBackdrop? backdrop;
  final bool reuseHeaderBackdrop;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => _HeaderControlSurface(
    key: const ValueKey('sylphy-header-action-capsule'),
    count: 2,
    backdrop: backdrop,
    reuseHeaderBackdrop: reuseHeaderBackdrop,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeaderControlTarget(
          icon: Icons.search_rounded,
          tooltip: '搜索',
          onPressed: onSearch,
        ),
        _HeaderControlTarget(
          icon: Icons.settings_rounded,
          tooltip: '设置',
          onPressed: onSettings,
        ),
      ],
    ),
  );
}

/// Reserves width as More appears while keeping the toolbar height fixed.
class SylphyFoldedHeaderSlot extends StatelessWidget {
  const SylphyFoldedHeaderSlot({
    super.key,
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: visible ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240),
    curve: Curves.easeOutCubic,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: _headerActionGap),
      child: child,
    ),
    builder: (context, progress, child) {
      // Unmounting the anchor dismisses any open menu when the toolbar expands.
      if (child == null || progress == 0) {
        return SizedBox(width: (_headerActionSize + _headerActionGap) * progress);
      }
      return ClipRect(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: progress,
          heightFactor: 1,
          child: IgnorePointer(
            ignoring: !visible,
            child: ExcludeSemantics(
              excluding: !visible,
              // A live backdrop filter should not be put inside an opacity
              // save layer or scaled during the width reveal.
              child: SylphyIconScope.materialOf(context) == UiSurfaceMaterial.standard
                  ? Opacity(
                      opacity: progress,
                      child: Transform.scale(scale: .8 + .2 * progress, child: child),
                    )
                  : child,
            ),
          ),
        ),
      );
    },
  );
}

/// Both themes use the same size/cross-fade animation; only child surfaces
/// differ. AnimatedCrossFade animates the toolbar height, not just its alpha.
class SylphyAnimatedToolbar extends StatelessWidget {
  const SylphyAnimatedToolbar({
    super.key,
    required this.collapsed,
    required this.expanded,
    required this.compact,
  });

  final bool collapsed;
  final Widget expanded;
  final Widget compact;

  @override
  Widget build(BuildContext context) => AnimatedCrossFade(
    firstChild: expanded,
    secondChild: compact,
    crossFadeState: collapsed
        ? CrossFadeState.showSecond
        : CrossFadeState.showFirst,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320),
    firstCurve: Curves.easeInOutCubic,
    secondCurve: Curves.easeInOutCubic,
    sizeCurve: Curves.easeInOutCubic,
    alignment: Alignment.topCenter,
    excludeBottomFocus: true,
  );
}

/// Hysteresis smooths short reversals and avoids flicker near the threshold.
/// This is owned by SylphyShell, never by a song row or ScrollController.
class SylphyToolbarScrollTracker {
  double _run = 0;
  int _direction = 0;

  void reset() {
    _run = 0;
    _direction = 0;
  }

  bool? observe({
    required bool folded,
    required double scrollOffset,
    required double scrollDelta,
  }) {
    if (scrollOffset <= 12) {
      reset();
      return folded ? false : null;
    }
    if (!folded && scrollOffset < 56) {
      reset();
      return null;
    }
    if (scrollDelta == 0) return null;
    final direction = scrollDelta > 0 ? 1 : -1;
    if (direction != _direction) {
      _direction = direction;
      _run = 0;
    }
    _run += scrollDelta.abs();
    final threshold = folded ? 28.0 : 24.0;
    if (_run < threshold || (folded ? direction > 0 : direction < 0)) {
      return null;
    }
    reset();
    return !folded;
  }
}

/// One More menu with the same actions for both styles. The shell and
/// LibraryBrowser supply callbacks, so it never owns business state.
class SylphyFoldedMoreMenu extends StatefulWidget {
  const SylphyFoldedMoreMenu({
    super.key,
    required this.items,
    this.tooltip = '更多操作',
    this.icon = Icons.more_horiz_rounded,
    this.enabled = true,
    this.backdrop,
    this.subtle = false,
    this.reuseHeaderBackdrop = false,
  });

  final MiuixBackdrop? backdrop;
  final List<Widget> items;
  final String tooltip;
  final IconData icon;
  final bool enabled;
  final bool subtle;
  final bool reuseHeaderBackdrop;

  @override
  State<SylphyFoldedMoreMenu> createState() => _SylphyFoldedMoreMenuState();
}

class _SylphyFoldedMoreMenuState extends State<SylphyFoldedMoreMenu> {
  final _anchorKey = GlobalKey();
  bool _opening = false;

  Future<void> _openGlassMenu(
    UiSurfaceMaterial material,
    Color surface,
    ButtonStyle buttonStyle,
    double menuWidth,
  ) async {
    if (_opening || !mounted || !widget.enabled || widget.items.isEmpty) return;
    final anchor = _anchorKey.currentContext?.findRenderObject();
    final navigator = Navigator.of(context);
    final overlay = navigator.overlay?.context.findRenderObject();
    if (anchor is! RenderBox || overlay is! RenderBox ||
        !anchor.attached || !overlay.attached ||
        !anchor.hasSize || !overlay.hasSize) return;

    final bounds = Rect.fromPoints(
      anchor.localToGlobal(Offset.zero, ancestor: overlay),
      anchor.localToGlobal(anchor.size.bottomRight(Offset.zero), ancestor: overlay),
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    _opening = true;
    try {
      final route = RawDialogRoute<VoidCallback>(
        barrierDismissible: true,
        barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        barrierColor: Colors.transparent,
        transitionDuration: reduceMotion
            ? Duration.zero : const Duration(milliseconds: 260),
        pageBuilder: (context, _, _) => themes.wrap(
          _GlassOverflowPanel(
            anchor: bounds,
            width: menuWidth,
            material: material,
            surface: surface,
            buttonStyle: buttonStyle,
            items: widget.items,
          ),
        ),
        // The panel animates its own clip and rows, not the backdrop layer.
        transitionBuilder: (context, animation, secondary, child) => child,
      );
      final action = await navigator.push(route);
      // Let the reverse animation finish before opening another route.
      await route.completed;
      if (mounted) action?.call();
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final miuix = SylphyMiuixStyle.enabled(context);
    final palette = miuix ? MiuixTheme.of(context).colors : null;
    final scheme = Theme.of(context).colorScheme;
    final surface = palette?.surfaceContainer ?? scheme.surfaceContainer;
    final foreground = palette?.onSurface ?? scheme.onSurface;
    final media = MediaQuery.of(context);
    final glass = !media.highContrast &&
        SylphyIconScope.materialOf(context) != UiSurfaceMaterial.standard;
    const screenMargin = 16.0;
    final availableWidth =
        media.size.width - media.viewPadding.horizontal - 2 * screenMargin;
    final menuWidth = math.min(
      64 + 10 * media.textScaler.scale(14),
      math.max(0.0, availableWidth),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
    );
    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(surface.withValues(alpha: 1)),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      shape: WidgetStatePropertyAll(shape),
      elevation: const WidgetStatePropertyAll(10.0),
    );
    final rootStyle = menuStyle.copyWith(
      alignment: AlignmentDirectional.bottomEnd,
      fixedSize: WidgetStatePropertyAll(Size.fromWidth(menuWidth)),
    );
    final inheritedButtonStyle = MenuButtonTheme.of(context).style;
    final neutralForeground = WidgetStateProperty.resolveWith<Color?>(
      (states) => states.contains(WidgetState.disabled)
          ? foreground.withValues(alpha: .38)
          : foreground,
    );
    final buttonStyle = ButtonStyle(
      foregroundColor: neutralForeground,
      iconColor: neutralForeground,
      overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) return Colors.transparent;
        if (states.contains(WidgetState.pressed)) {
          return foreground.withValues(alpha: .10);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return foreground.withValues(alpha: .06);
        }
        return Colors.transparent;
      }),
    );
    final effectiveStyle = inheritedButtonStyle?.merge(buttonStyle) ?? buttonStyle;
    if (glass) {
      return SylphyHeaderAction(
        key: _anchorKey,
        icon: widget.icon,
        subtle: widget.subtle,
        reuseHeaderBackdrop: widget.reuseHeaderBackdrop,
        tooltip: widget.tooltip,
        backdrop: widget.backdrop,
        onPressed: !widget.enabled ? null : () => _openGlassMenu(
          SylphyIconScope.materialOf(context), surface, effectiveStyle, menuWidth,
        ),
      );
    }
    return MenuButtonTheme(
      data: MenuButtonThemeData(style: effectiveStyle),
      child: MenuTheme(
        data: MenuThemeData(style: menuStyle),
        child: MenuAnchor(
          animated: !media.disableAnimations,
          crossAxisUnconstrained: false,
          reservedPadding: const EdgeInsets.symmetric(
            horizontal: screenMargin,
            vertical: 8,
          ),
          alignmentOffset: Offset(-menuWidth, 6),
          style: rootStyle,
          menuChildren: widget.items,
          builder: (context, controller, _) => KeyedSubtree(
            key: const ValueKey('sylphy-folded-more'),
            child: SylphyHeaderAction(
              icon: widget.icon,
              subtle: widget.subtle,
              reuseHeaderBackdrop: widget.reuseHeaderBackdrop,
              tooltip: widget.tooltip,
              backdrop: widget.backdrop,
              onPressed: !widget.enabled ? null : () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  controller.open();
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The glass surface lives in a normal modal overlay, outside MenuAnchor's
/// intrinsic sizing and the shell's sampled backdrop subtree. Constrain the
/// viewport before laying out the panel, including during submenu animation.
class _GlassOverflowPanel extends StatefulWidget {
  const _GlassOverflowPanel({
    required this.anchor,
    required this.width,
    required this.material,
    required this.surface,
    required this.buttonStyle,
    required this.items,
  });

  final Rect anchor;
  final double width;
  final UiSurfaceMaterial material;
  final Color surface;
  final ButtonStyle buttonStyle;
  final List<Widget> items;

  @override
  State<_GlassOverflowPanel> createState() => _GlassOverflowPanelState();
}

class _GlassOverflowPanelState extends State<_GlassOverflowPanel> {
  final _levels = <SubmenuButton>[];
  bool _closing = false;
  bool _returning = false;
  bool _levelChanged = false;

  void _activate(MenuItemButton item) {
    if (_closing || !mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final action = item.onPressed;
    if (action == null) return;
    if (!item.closeOnActivate) {
      action();
      return;
    }
    _closing = true;
    Navigator.of(context).pop<VoidCallback>(action);
  }

  Widget _row(Widget item) {
    if (item is SubmenuButton) {
      return MenuItemButton(
        leadingIcon: item.leadingIcon,
        trailingIcon: const SylphyIcon(Icons.chevron_right_rounded, size: 20),
        style: item.style,
        closeOnActivate: false,
        overflowAxis: Axis.vertical,
        onPressed: item.menuChildren.isEmpty ? null : () {
          if (mounted && !_closing) {
            setState(() {
              _returning = false;
              _levelChanged = true;
              _levels.add(item);
            });
          }
        },
        child: item.child,
      );
    }
    if (item is MenuItemButton) {
      return MenuItemButton(
        leadingIcon: item.leadingIcon,
        trailingIcon: item.trailingIcon,
        style: item.style,
        semanticsLabel: item.semanticsLabel,
        shortcut: item.shortcut,
        closeOnActivate: false,
        overflowAxis: Axis.vertical,
        onPressed: item.onPressed == null ? null : () => _activate(item),
        child: item.child,
      );
    }
    return item;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final selected = _levels.lastOrNull;
    final items = selected?.menuChildren ?? widget.items;
    final direction = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selected != null) ...[
          MenuItemButton(
            leadingIcon: const SylphyIcon(Icons.arrow_back_rounded, size: 20),
            closeOnActivate: false,
            overflowAxis: Axis.vertical,
            onPressed: () {
              if (mounted && !_closing && _levels.isNotEmpty) {
                setState(() {
                  _returning = true;
                  _levelChanged = true;
                  _levels.removeLast();
                });
              }
            },
            child: selected.child ?? const Text('返回'),
          ),
          const Divider(height: 1),
        ],
        for (var i = 0; i < items.length; i++)
          SylphyMenuRowMotion(index: i, count: items.length, child: _row(items[i])),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final leftLimit = media.padding.left + 12;
        final rightLimit = math.max(leftLimit, constraints.maxWidth - media.padding.right - 12);
        final topLimit = media.padding.top + 8;
        final bottomLimit = math.max(topLimit,
            constraints.maxHeight - math.max(media.padding.bottom, media.viewInsets.bottom) - 8);
        final width = math.min(widget.width, rightLimit - leftLimit);
        final left = (widget.anchor.right - width).clamp(leftLimit, rightLimit - width).toDouble();
        final below = (widget.anchor.bottom + 6).clamp(topLimit, bottomLimit).toDouble();
        final above = (widget.anchor.top - 6).clamp(topLimit, bottomLimit).toDouble();
        final openAbove = bottomLimit - below < 240 && above - topLimit > bottomLimit - below;
        final maxHeight = openAbove ? above - topLimit : bottomLimit - below;
        if (width <= 0 || maxHeight <= 0) return const SizedBox.shrink();
        return Stack(
          children: [
            Positioned(
              left: left,
              top: openAbove ? null : below,
              bottom: openAbove ? constraints.maxHeight - above : null,
              width: width,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: SylphyMenuReveal(
                  animation: ModalRoute.of(context)!.animation!,
                  alignment: Alignment(
                    direction,
                    openAbove ? 1 : -1,
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: MenuButtonTheme(
                      data: MenuButtonThemeData(style: widget.buttonStyle),
                      child: AnimatedSize(
                        duration: media.disableAnimations
                            ? Duration.zero : const Duration(milliseconds: 220),
                        reverseDuration: media.disableAnimations
                            ? Duration.zero : const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        alignment: openAbove ? Alignment.bottomCenter : Alignment.topCenter,
                        child: SylphyGlassSurface(
                          enabled: true,
                          materialOverride: widget.material,
                          panel: true,
                          radius: 22,
                          color: widget.surface,
                          child: Material(
                            type: MaterialType.transparency,
                            child: SingleChildScrollView(
                              key: ValueKey(_levels.length),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: TweenAnimationBuilder<double>(
                                key: ValueKey(selected),
                                tween: Tween(begin: _levelChanged ? 0 : 1, end: 1),
                                duration: media.disableAnimations
                                    ? Duration.zero : const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) => Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(
                                      (_returning ? -1 : 1) * direction * 12 * (1 - value),
                                      0,
                                    ),
                                    child: child,
                                  ),
                                ),
                                child: content,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
