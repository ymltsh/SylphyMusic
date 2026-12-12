import 'package:flutter/material.dart';

import '../../core/appearance.dart';
import 'glass_surface.dart';
import 'iconography.dart';

/// Native popup route with a single clipped glass background. Keep the
/// original menu entries, focus traversal, callbacks and screen-edge fitting.
class SylphyPopupMenuButton<T> extends PopupMenuButton<T> {
  const SylphyPopupMenuButton({
    super.key,
    required super.itemBuilder,
    super.initialValue,
    super.onOpened,
    super.onSelected,
    super.onCanceled,
    super.tooltip,
    super.elevation,
    super.shadowColor,
    super.surfaceTintColor,
    super.padding,
    super.menuPadding,
    Widget? child,
    super.borderRadius,
    super.splashRadius,
    Widget? icon,
    super.iconSize,
    super.offset,
    super.enabled,
    super.shape,
    super.color,
    super.iconColor,
    super.enableFeedback,
    super.constraints,
    super.position,
    super.clipBehavior,
    super.useRootNavigator,
    super.popUpAnimationStyle,
    super.routeSettings,
    super.style,
    super.requestFocus,
  }) : super(
         child: child,
         icon: child == null
             ? icon ?? const SylphyIcon(Icons.more_horiz_rounded)
             : icon,
       );

  @override
  PopupMenuButtonState<T> createState() => _SylphyPopupMenuState<T>();
}

class _SylphyPopupMenuState<T> extends PopupMenuButtonState<T> {
  bool _glassOpen = false;

  @override
  void showButtonMenu() {
    if (!mounted || !widget.enabled || _glassOpen) return;
    final media = MediaQuery.of(context);
    final material = SylphyIconScope.materialOf(context);
    if (material == UiSurfaceMaterial.standard || media.highContrast) {
      super.showButtonMenu();
      return;
    }
    final button = context.findRenderObject();
    final navigator = Navigator.of(context, rootNavigator: widget.useRootNavigator);
    final overlay = navigator.overlay?.context.findRenderObject();
    if (button is! RenderBox || overlay is! RenderBox ||
        !button.attached || !overlay.attached || !button.hasSize ||
        !overlay.hasSize) {
      super.showButtonMenu();
      return;
    }
    final items = widget.itemBuilder(context);
    if (items.isEmpty) return;
    final theme = PopupMenuTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final position = widget.position ?? theme.position ?? PopupMenuPosition.over;
    final padding = widget.padding.resolve(Directionality.of(context));
    final offset = widget.offset + (position == PopupMenuPosition.under
        ? Offset(0, button.size.height - (widget.child == null ? padding.vertical / 2 : 0))
        : Offset.zero);
    RelativeRect anchor() => RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(offset, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero) + offset, ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    var lastPosition = anchor();
    _glassOpen = true;
    widget.onOpened?.call();
    if (!mounted) return;
    showMenu<T>(
      context: context,
      items: [
        _GlassMenuEntry<T>(
          entries: items,
          material: material,
          color: widget.color ?? theme.color ?? scheme.surfaceContainer,
          padding: widget.menuPadding ?? theme.menuPadding ??
              const EdgeInsets.symmetric(vertical: 8),
          initialValue: widget.initialValue,
        ),
      ],
      positionBuilder: (_, constraints) {
        if (mounted && button.attached && overlay.attached &&
            button.hasSize && overlay.hasSize) lastPosition = anchor();
        return lastPosition;
      },
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: widget.shadowColor ?? scheme.shadow.withValues(alpha: .20),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      menuPadding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      constraints: widget.constraints,
      useRootNavigator: widget.useRootNavigator,
      routeSettings: widget.routeSettings,
      requestFocus: widget.requestFocus,
      popUpAnimationStyle: media.disableAnimations
          ? AnimationStyle.noAnimation
          : widget.popUpAnimationStyle ?? const AnimationStyle(
              duration: Duration(milliseconds: 260),
              reverseDuration: Duration(milliseconds: 180),
              reverseCurve: Curves.linear,
            ),
    ).then<void>((value) {
      _glassOpen = false;
      if (!mounted) return;
      if (value == null) {
        widget.onCanceled?.call();
      } else {
        widget.onSelected?.call(value);
      }
    });
  }
}

class _GlassMenuEntry<T> extends PopupMenuEntry<T> {
  const _GlassMenuEntry({
    required this.entries,
    required this.material,
    required this.color,
    required this.padding,
    this.initialValue,
  });

  final List<PopupMenuEntry<T>> entries;
  final UiSurfaceMaterial material;
  final Color color;
  final EdgeInsetsGeometry padding;
  final T? initialValue;

  @override
  double get height => entries.fold<double>(0, (sum, item) => sum + item.height);

  @override
  bool represents(T? value) => entries.any((entry) => entry.represents(value));

  @override
  State<_GlassMenuEntry<T>> createState() => _GlassMenuEntryState<T>();
}

class _GlassMenuEntryState<T> extends State<_GlassMenuEntry<T>> {
  final _selectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _selectionKey.currentContext;
        if (mounted && target != null) {
          Scrollable.ensureVisible(target, alignment: .5);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedIndex = widget.initialValue == null ? -1 :
        widget.entries.indexWhere((item) => item.represents(widget.initialValue));
    return SylphyGlassSurface(
      enabled: true,
      materialOverride: widget.material,
      panel: true,
      radius: 22,
      color: widget.color,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: widget.padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < widget.entries.length; i++)
                SylphyMenuRowMotion(
                  index: i,
                  count: widget.entries.length,
                  child: i == selectedIndex
                      ? ColoredBox(
                          key: _selectionKey,
                          color: theme.colorScheme.onSurface.withValues(alpha: .07),
                          child: widget.entries[i],
                        )
                      : widget.entries[i],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
