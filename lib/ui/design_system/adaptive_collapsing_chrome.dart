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

/// Tints the status bar and fades into the content below the toolbar.
class SylphyGradientHeader extends StatelessWidget {
  const SylphyGradientHeader({super.key, this.solidBackground = false});

  final bool solidBackground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final miuix = SylphyMiuixStyle.enabled(context);
    final surface = scheme.surface;
    // Keep the header anchored to the active page surface in both styles.
    final tint = Color.alphaBlend(
      scheme.primary.withValues(alpha: miuix ? (dark ? .12 : .06) : .025),
      surface,
    );
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tint,
              surface.withValues(alpha: .96),
              surface.withValues(alpha: .80),
              tint.withValues(alpha: 0),
            ],
            stops: const [0, .42, .72, 1],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Gives standalone pages the same title gradient as the main tabs.
AppBar sylphyGradientAppBar({
  Widget? leading,
  Widget? title,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) => AppBar(
  leading: leading,
  title: title,
  actions: actions,
  bottom: bottom,
  flexibleSpace: const SylphyGradientHeader(),
  scrolledUnderElevation: 0,
);

Color _headerControlColor(Color surface, Color accent, bool dark) =>
    Color.alphaBlend(
      accent.withValues(alpha: dark ? .10 : .025),
      surface,
    ).withValues(alpha: dark ? .92 : .98);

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
  });

  final Widget child;
  final int count;
  final MiuixBackdrop? backdrop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final miuix = SylphyMiuixStyle.enabled(context);
    final palette = miuix ? MiuixTheme.of(context).colors : null;
    final surface = _headerControlColor(
      palette?.surface ?? scheme.surface,
      palette?.primary ?? scheme.primary,
      theme.brightness == Brightness.dark,
    );
    final shape = StadiumBorder(
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .45)),
    );
    final useGlass = !MediaQuery.highContrastOf(context) &&
        SylphyIconScope.materialOf(context) != UiSurfaceMaterial.standard &&
        (backdrop != null || miuix);
    final contents = useGlass
        ? SylphyGlassSurface(
            enabled: true,
            backdrop: backdrop,
            radius: _headerActionSize / 2,
            color: surface,
            child: child,
          )
        : DecoratedBox(
            decoration: ShapeDecoration(shape: shape, color: surface),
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
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final miuix = SylphyMiuixStyle.enabled(context);
    final scheme = Theme.of(context).colorScheme;
    final foreground = miuix
        ? MiuixTheme.of(context).colors.onSurface
        : scheme.onSurface;
    final glyph = SizedBox.square(
      dimension: _headerActionSize,
      child: Center(child: SylphyIcon(icon, color: foreground, size: 24)),
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        label: tooltip,
        button: true,
        child: miuix
            ? MiuixPressable(
                onPressed: onPressed,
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
  });

  final MiuixBackdrop? backdrop;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => _HeaderControlSurface(
    count: 1,
    backdrop: backdrop,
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
  });

  final MiuixBackdrop? backdrop;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => _HeaderControlSurface(
    key: const ValueKey('sylphy-header-action-capsule'),
    count: 2,
    backdrop: backdrop,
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
    child: visible
        ? Padding(
            padding: const EdgeInsetsDirectional.only(start: _headerActionGap),
            child: child,
          )
        : null,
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
          child: Opacity(
            opacity: progress,
            child: Transform.scale(scale: .8 + .2 * progress, child: child),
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
    this.backdrop,
  });

  final MiuixBackdrop? backdrop;
  final List<Widget> items;
  final String tooltip;

  @override
  State<SylphyFoldedMoreMenu> createState() => _SylphyFoldedMoreMenuState();
}

class _SylphyFoldedMoreMenuState extends State<SylphyFoldedMoreMenu> {
  int? _submenuIndex;

  // Keep the glass shell and its backdrop mounted while changing levels.
  // Only the menu contents cross-fade; the outer panel follows their height.
  Widget _menuLevel({
    required List<Widget> items,
    required int? level,
    required bool reduceMotion,
  }) {
    final content = Column(
      key: ValueKey<int?>(level),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items,
    );
    if (reduceMotion) return content;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      reverseDuration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.hardEdge,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        reverseDuration: const Duration(milliseconds: 100),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.hardEdge,
          children: [
            // Outgoing levels must neither determine the panel height nor
            // receive taps, keyboard focus or accessibility traversal.
            for (final child in previous)
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeFocus(
                    child: ExcludeSemantics(
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          minHeight: 0,
                          maxHeight: double.infinity,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (current != null) current,
          ],
        ),
      ),
    );
  }

  // MenuItemButton normally closes its entire anchor on activation. On a
  // compact glass menu, replace only the branch buttons with drill-in rows
  // so the next level stays in the same anchored panel.
  List<Widget> _compactItems(SubmenuButton? submenu) {
    if (submenu != null) {
      return [
        MenuItemButton(
          closeOnActivate: false,
          leadingIcon: const SylphyIcon(Icons.arrow_back_rounded, size: 20),
          onPressed: () {
            if (mounted) setState(() => _submenuIndex = null);
          },
          child: submenu.child ?? const Text('返回'),
        ),
        const Divider(height: 1),
        ...submenu.menuChildren,
      ];
    }
    return [
      for (var i = 0; i < widget.items.length; i++)
        if (widget.items[i] case final SubmenuButton branch)
          MenuItemButton(
            key: branch.key,
            leadingIcon: branch.leadingIcon,
            trailingIcon: const SylphyIcon(Icons.chevron_right_rounded, size: 20),
            closeOnActivate: false,
            style: branch.style,
            onPressed: branch.menuChildren.isEmpty
                ? null
                : () {
                    if (mounted) setState(() => _submenuIndex = i);
                  },
            child: branch.child,
          )
        else
          widget.items[i],
    ];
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    const screenMargin = 16.0;
    final availableWidth =
        media.size.width - media.viewPadding.horizontal - 2 * screenMargin;
    final menuWidth = math.min(
      64 + 10 * media.textScaler.scale(14),
      math.max(0.0, availableWidth),
    );
    // Only use a lateral cascade if there is room for two complete panels.
    final compact = glass && availableWidth < menuWidth * 2 + 16;
    final index = _submenuIndex;
    final selected = compact &&
            index != null &&
            index < widget.items.length &&
            widget.items[index] is SubmenuButton
        ? widget.items[index] as SubmenuButton
        : null;
    final items = compact ? _compactItems(selected) : widget.items;

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
    );
    // SubmenuButton inherits MenuTheme. Never put a transparent root-only
    // style in that theme: the secondary popup has no glass wrapper.
    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(surface.withValues(alpha: 1)),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      shape: WidgetStatePropertyAll(shape),
      elevation: const WidgetStatePropertyAll(10.0),
    );
    final submenuStyle = glass
        ? menuStyle.copyWith(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            side: WidgetStatePropertyAll(
              BorderSide(color: foreground.withValues(alpha: .12)),
            ),
            elevation: const WidgetStatePropertyAll(8.0),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(vertical: 6),
            ),
            alignment: AlignmentDirectional.topEnd,
          )
        : menuStyle;
    final rootStyle = menuStyle.copyWith(
      backgroundColor: WidgetStatePropertyAll(
        glass ? Colors.transparent : surface,
      ),
      elevation: WidgetStatePropertyAll(glass ? 0.0 : 10.0),
      padding: glass
          ? const WidgetStatePropertyAll(EdgeInsets.zero)
          : null,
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
    return MenuButtonTheme(
      data: MenuButtonThemeData(
        style: inheritedButtonStyle?.merge(buttonStyle) ?? buttonStyle,
      ),
      child: MenuTheme(
        data: MenuThemeData(style: submenuStyle),
        child: MenuAnchor(
          animated: !media.disableAnimations,
          crossAxisUnconstrained: false,
          reservedPadding: const EdgeInsets.symmetric(
            horizontal: screenMargin,
            vertical: 8,
          ),
          // Keep both levels aligned with the same trailing header button.
          alignmentOffset: Offset(-menuWidth, 6),
          style: rootStyle,
          menuChildren: !glass
              ? items
              : [
                  SylphyGlassSurface(
                    enabled: true,
                    backdrop: widget.backdrop,
                    radius: 22,
                    panel: true,
                    color: surface,
                    // Paint a separate readable tint above the sampled
                    // background, not an opacity on the menu text.
                    child: AnimatedContainer(
                      duration: media.disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      color: surface.withValues(
                        alpha: selected != null
                            ? (dark ? .94 : .96)
                            : (dark ? .24 : .30),
                      ),
                      child: _menuLevel(
                        items: items,
                        level: selected == null ? null : index,
                        reduceMotion: media.disableAnimations,
                      ),
                    ),
                  ),
                ],
          builder: (context, controller, _) => KeyedSubtree(
            key: const ValueKey('sylphy-folded-more'),
            child: SylphyHeaderAction(
              icon: Icons.more_horiz_rounded,
              tooltip: widget.tooltip,
              backdrop: widget.backdrop,
              onPressed: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  if (_submenuIndex != null) {
                    setState(() => _submenuIndex = null);
                  }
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
