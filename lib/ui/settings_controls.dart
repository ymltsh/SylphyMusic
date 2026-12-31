import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../core/appearance.dart';
import 'design_system/miuix_adaptive.dart';
import 'design_system/iconography.dart';
import 'design_system/material_appearance_choice.dart';
import 'design_system/glass_surface.dart';
import 'miuix/miuix_iconography.dart';

/// Settings use a neutral page and raised (not elevated) group surfaces.
Color miuixSettingsBackground(BuildContext context) {
  final colors = MiuixTheme.of(context).colors;
  return Theme.of(context).brightness == Brightness.dark
      ? colors.surface
      : Color.alphaBlend(colors.onSurface.withValues(alpha: .045), colors.surface);
}

Color _miuixSettingsCard(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? MiuixTheme.of(context).colors.surfaceContainer
        : Colors.white;

class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key, this.size, this.color});

  final IconData icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final directional = icon == Icons.chevron_right ||
        icon == Icons.chevron_right_rounded ||
        icon == Icons.arrow_back ||
        icon == Icons.arrow_back_rounded ||
        icon == Icons.close ||
        icon == Icons.close_rounded ||
        icon == Icons.chevron_left ||
        icon == Icons.chevron_left_rounded ||
        icon == Icons.clear;
    if (!SylphyMiuixStyle.enabled(context)) {
      return SylphyIcon(
        icon,
        size: size,
        color: color,
        highlighted: !directional,
      );
    }

    final colors = MiuixTheme.of(context).colors;
    final tint = color ?? (directional
        ? colors.onSurfaceVariantActions
        : colors.primary);
    if (SylphyIconScope.of(context) != UiIconFamily.material) {
      return SylphyIcon(icon, size: size, color: tint);
    }
    if (icon == Icons.chevron_right || icon == Icons.chevron_right_rounded) {
      return MiuixIcon(
        vector: MiuixIcons.basic.arrowRight,
        size: size ?? 11,
        tint: tint,
      );
    }

    final theme = IconTheme.of(context);
    return MiuixIcon(
      icon: SylphyMiuixIconography.rounded(icon),
      size: size ?? theme.size,
      tint: tint,
    );
  }
}

Widget? settingsBackButton(BuildContext context) {
  if (!SylphyMiuixStyle.enabled(context) &&
      SylphyIconScope.of(context) == UiIconFamily.material) return null;
  final route = ModalRoute.of(context);
  if (route?.impliesAppBarDismissal != true) return null;

  return ActionIconTheme(
    data: ActionIconThemeData(
      backButtonIconBuilder: (_) => const SylphyNavigationGlyph(Icons.arrow_back),
      closeButtonIconBuilder: (_) => const SylphyNavigationGlyph(Icons.close),
    ),
    child: route is PageRoute && route.fullscreenDialog
        ? const CloseButton()
        : const BackButton(),
  );
}

/// Inset selection surface for grouped Miuix choices. A dedicated widget
/// lets SettingsGroup retain its ordinary preference-row separators.
class SettingsChoiceHighlight extends StatelessWidget {
  const SettingsChoiceHighlight({
    super.key,
    required this.selected,
    required this.child,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(
                  theme.colorScheme.primary.withValues(
                    alpha: theme.brightness == Brightness.dark ? .16 : .09,
                  ),
                  _miuixSettingsCard(context),
                )
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    this.title,
    this.icon,
    required this.children,
  });

  final String? title;
  final IconData? icon;
  final List<Widget> children;

  // Only separate adjacent preference rows. Composite controls and their
  // explanatory text remain grouped, with no extra divider inserted.
  bool _isPreferenceRow(Widget widget) =>
      widget is ListTile ||
      widget is SwitchListTile ||
      widget is CheckboxListTile ||
      widget is AppearancePreviewChoice ||
      widget is SettingsChoiceHighlight;

  bool _isMiuixPreferenceRow(Widget widget) =>
      _isPreferenceRow(widget) ||
      widget is MiuixSwitchPreference ||
      widget is MiuixWindowDropdownPreference ||
      widget is SettingsSelect ||
      widget is SettingsSlider;

  // Convert only ordinary text switches. Complex custom widgets retain
  // their original rendering and callbacks.
  Widget _miuixRow(Widget widget) {
    if (widget is SwitchListTile &&
        widget.title is Text &&
        (widget.title as Text).data != null &&
        (widget.subtitle == null ||
            (widget.subtitle is Text && (widget.subtitle as Text).data != null))) {
      final change = widget.onChanged;
      return MiuixSwitchPreference(
        key: widget.key,
        title: (widget.title as Text).data!,
        summary: (widget.subtitle as Text?)?.data,
        startAction: widget.secondary == null
            ? null
            : Opacity(
                opacity: change == null ? .4 : 1,
                child: SizedBox.square(
                  dimension: 32,
                  child: Center(child: widget.secondary),
                ),
              ),
        value: widget.value,
        enabled: change != null,
        onChanged: change ?? (_) {},
        insideMargin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      );
    }
    return widget;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final miuix = SylphyMiuixStyle.enabled(context);
    final headingColor = theme.colorScheme.onSurfaceVariant;
    if (miuix) {
      final colors = MiuixTheme.of(context).colors;
      final cardColor = _miuixSettingsCard(context);
      return Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 10),
                child: Text(
                  title!,
                  style: TextStyle(
                    color: colors.onSurfaceVariantSummary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ClipPath(
              clipper: const ShapeBorderClipper(
                shape: MiuixSquircleBorder(cornerRadius: 24),
              ),
              child: MiuixCard(
                cornerRadius: 24,
                colors: MiuixCardColors(
                  color: cardColor,
                  contentColor: colors.onSurface,
                ),
                child: Material(
                  // Keep preference ink and highlights on an opaque card
                  // surface rather than the surrounding page material.
                  color: cardColor,
                  child: Theme(
                    data: theme.copyWith(
                      listTileTheme: theme.listTileTheme.copyWith(
                        titleTextStyle: TextStyle(
                          color: colors.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                        subtitleTextStyle: TextStyle(
                          color: colors.onSurfaceVariantSummary,
                          fontSize: 13,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        minTileHeight: 56,
                        minVerticalPadding: 10,
                        minLeadingWidth: 28,
                        horizontalTitleGap: 12,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < children.length; i++) ...[
                          if (i > 0 &&
                              _isMiuixPreferenceRow(children[i - 1]) &&
                              _isMiuixPreferenceRow(children[i]))
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: children[i] is AppearancePreviewChoice
                                    ? AppearancePreviewChoice.dividerStart
                                    : 56,
                                end: children[i] is AppearancePreviewChoice
                                    ? AppearancePreviewChoice.dividerEnd
                                    : 0,
                              ),
                              child: Divider(
                                height: 1,
                                thickness: .7,
                                color: colors.dividerLine.withValues(alpha: .60),
                              ),
                            ),
                          _miuixRow(children[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title case final title?)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: Row(
                children: [
                  if (icon case final icon?) ...[
                    SettingsIcon(
                      icon,
                      size: 18,
                      color: headingColor,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: headingColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SylphyAdaptiveCard(
            cornerRadius: miuix ? 24 : 20,
            materialFilled: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0 &&
                      _isPreferenceRow(children[i - 1]) &&
                      _isPreferenceRow(children[i]))
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: children[i] is AppearancePreviewChoice
                            ? AppearancePreviewChoice.dividerStart
                            : 16,
                        end: 16,
                      ),
                      child: Divider(
                        height: 1,
                        color: theme.colorScheme.outlineVariant.withValues(alpha: .40),
                      ),
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsSelect<T> extends StatelessWidget {
  const SettingsSelect({
    super.key,
    required this.title,
    this.description,
    this.icon,
    required this.value,
    required this.labels,
    required this.onChanged,
  });

  final String title;
  final String? description;
  final IconData? icon;
  final T value;
  final Map<T, String> labels;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final miuix = SylphyMiuixStyle.enabled(context);
      final entries = labels.entries.toList();
      final index = entries.indexWhere((entry) => entry.key == value);
      if (miuix && index >= 0) {
        // Use a full-width segmented pill for compact, readable choices.
        final scale = MediaQuery.textScalerOf(context).scale(14);
        final widthPerOption = (constraints.maxWidth - 40) / entries.length;
        final fits = entries.length >= 2 && entries.length <= 4 &&
            entries.every((entry) => entry.value.runes.length * scale + 12 <= widthPerOption);
        if (fits) {
          return MiuixBasicComponent(
            title: title,
            summary: description,
            startAction: icon == null ? null : SizedBox.square(
              dimension: 32,
              child: Center(child: SettingsIcon(icon!)),
            ),
            enabled: onChanged != null,
            insideMargin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            bottomAction: _MiuixSettingsSegments(
              labels: entries.map((entry) => entry.value).toList(),
              selectedIndex: index,
              onSelect: onChanged == null
                  ? null
                  : (i) => onChanged!(entries[i].key),
            ),
          );
        }
        return MiuixWindowDropdownPreference(
          title: title,
          summary: description,
          startAction: icon == null ? null : SizedBox.square(
              dimension: 32,
              child: Center(child: SettingsIcon(icon!)),
            ),
          items: entries.map((entry) => entry.value).toList(),
          selectedIndex: index,
          enabled: onChanged != null,
          onSelectedIndexChange: (i) => onChanged?.call(entries[i].key),
        );
      }
      final inline =
          constraints.maxWidth >= 440 &&
          MediaQuery.textScalerOf(context).scale(16) <= 20;
      final menu = DropdownButton<T>(
        icon: const SettingsIcon(Icons.arrow_drop_down),
        isExpanded: true,
        itemHeight: null,
        value: value,
        underline: const SizedBox.shrink(),
        items: [
          for (final entry in labels.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: onChanged == null
            ? null
            : (value) {
                if (value != null) onChanged!(value);
              },
      );
      final detail = description;
      return ListTile(
        leading: icon == null ? null : SettingsIcon(icon!),
        title: Text(title),
        enabled: onChanged != null,
        subtitle: inline
            ? (detail == null ? null : Text(detail))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [if (detail != null) Text(detail), menu],
              ),
        trailing: inline ? SizedBox(width: 144, child: menu) : null,
      );
    },
  );
}

/// Resting HyperOS segmented control: one neutral track, inset selection,
/// no glass shader or individual outlines. Native Miuix press handling.
class _MiuixSettingsSegments extends StatelessWidget {
  const _MiuixSettingsSegments({
    required this.labels,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = MiuixTheme.of(context).colors;
    final enabled = onSelect != null;
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.secondary,
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: _selectionIndicator(context),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        enabled: enabled,
                        child: MiuixPressable(
                          onPressed: enabled ? () => onSelect!(i) : null,
                          enabled: enabled,
                          shape: const StadiumBorder(),
                          feedbackType: MiuixPressFeedbackType.sink,
                          sinkAmount: .98,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 36),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 6,
                            ),
                            child: Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: i == selectedIndex
                                    ? colors.onSurface
                                    : colors.onSurfaceVariantSummary,
                                fontWeight: i == selectedIndex
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectionIndicator(BuildContext context) {
    final alignment = AlignmentDirectional(
      -1 + 2 * selectedIndex / (labels.length - 1),
      0,
    );
    final pill = FractionallySizedBox(
      widthFactor: 1 / labels.length,
      heightFactor: 1,
      child: DecoratedBox(
        key: const ValueKey('settings-segment-indicator'),
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: _miuixSettingsCard(context),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return Align(alignment: alignment, child: pill);
    }
    return AnimatedAlign(
      alignment: alignment,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: pill,
    );
  }
}

class SettingsSlider extends StatefulWidget {
  const SettingsSlider({
    super.key,
    required this.title,
    required this.formatValue,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    this.icon,
    this.onChanged,
    this.onChangeEnd,
  }) : assert((onChanged == null) != (onChangeEnd == null));

  final String title;
  final String Function(double) formatValue;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final IconData? icon;
  final ValueChanged<double>? onChanged;
  // Expensive settings use a local preview and commit only after adjustment.
  final Future<void> Function(double)? onChangeEnd;

  @override
  State<SettingsSlider> createState() => _SettingsSliderState();
}

class _SettingsSliderState extends State<SettingsSlider> {
  double? _preview;
  int _adjustment = 0;
  bool _dirty = false;

  void _change(double value) {
    if (widget.onChangeEnd == null) {
      widget.onChanged!(value);
      return;
    }
    setState(() {
      _preview = value;
      _dirty = true;
      _adjustment++;
    });
  }

  Future<void> _commit() async {
    if (!mounted || !_dirty) return;
    _dirty = false;
    final adjustment = _adjustment;
    final value = _preview!;
    try {
      await widget.onChangeEnd!(value);
    } finally {
      // A previous save must not clear the preview of a newer gesture.
      if (mounted && adjustment == _adjustment) {
        setState(() => _preview = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = (_preview ?? widget.value).clamp(widget.min, widget.max);
    final deferred = widget.onChangeEnd != null;
    final divisions = widget.divisions;
    final label = widget.formatValue(value);
    if (SylphyMiuixStyle.enabled(context)) {
      final colors = MiuixTheme.of(context).colors;
      final preference = MiuixSliderPreference(
        title: widget.title,
        startAction: widget.icon == null
            ? null
            : SizedBox.square(
                dimension: 32,
                child: Center(child: SettingsIcon(widget.icon!)),
              ),
        endActions: [Text(label, style: TextStyle(color: colors.primary))],
        min: widget.min,
        max: widget.max,
        steps: divisions == null || divisions <= 1 ? 0 : divisions - 1,
        value: value,
        sliderHeight: 28,
        onValueChange: (next) => _change(
          divisions == 1
              ? (next < (widget.min + widget.max) / 2 ? widget.min : widget.max)
              : next,
        ),
        onValueChangeFinished: deferred ? _commit : null,
      );
      if (!deferred) return preference;
      // flutter_miuix 1.3.0 only calls onValueChangeFinished for drag end,
      // not taps or cancellations. Commit after gesture callbacks on pointer
      // release as well; _dirty prevents a duplicate write on drag end.
      return Listener(
        onPointerUp: (_) => Future<void>.microtask(_commit),
        onPointerCancel: (_) => Future<void>.microtask(_commit),
        child: preference,
      );
    }
    return ListTile(
      leading: widget.icon == null ? null : SettingsIcon(widget.icon!),
      title: Text(widget.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          Slider(
            min: widget.min,
            max: widget.max,
            divisions: divisions,
            value: value,
            label: label,
            semanticFormatterCallback: widget.formatValue,
            onChanged: _change,
            onChangeEnd: deferred ? (_) => _commit() : null,
          ),
        ],
      ),
    );
  }
}

class LyricFontSizeSlider extends StatefulWidget {
  const LyricFontSizeSlider({
    super.key,
    required this.appearance,
    this.preview = false,
  });

  final Appearance appearance;
  final bool preview;

  @override
  State<LyricFontSizeSlider> createState() => _LyricFontSizeSliderState();
}

class _LyricFontSizeSliderState extends State<LyricFontSizeSlider> {
  int? _previewStep;
  int _adjustment = 0;

  List<double> get _sizes => widget.preview
      ? Appearance.miniLyricFontSizes
      : Appearance.lyricFontSizes;

  String _label(double size) =>
      widget.preview ? '${size.round()}' : Appearance.lyricFontLabel(size);

  Future<void> _save(double step) async {
    final adjustment = _adjustment;
    final size = _sizes[step.round()];
    try {
      await widget.appearance.update(
        lyricFont: widget.preview ? null : size,
        miniLyricFont: widget.preview ? size : null,
      );
    } catch (_) {
      if (mounted && adjustment == _adjustment) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(const SnackBar(content: Text('歌词字号保存失败，请重试')));
      }
    } finally {
      if (mounted && adjustment == _adjustment) {
        setState(() => _previewStep = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.appearance,
    builder: (context, _) {
      final sizes = _sizes;
      final saved = Appearance.nearestLyricFontSize(
        widget.preview
            ? widget.appearance.miniLyricFontSize
            : widget.appearance.lyricFontSize,
        preview: widget.preview,
      );
      final step = _previewStep ?? sizes.indexOf(saved);
      final label = _label(sizes[step]);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, textAlign: TextAlign.center),
          Semantics(
            label: '歌词字号',
            child: SylphyMiuixStyle.enabled(context)
                ? MiuixSlider(
                    max: (sizes.length - 1).toDouble(),
                    steps: sizes.length > 2 ? sizes.length - 2 : 0,
                    value: step.toDouble(),
                    onValueChanged: (value) => setState(() {
                      _adjustment++;
                      _previewStep = value.round();
                    }),
                    onValueChangeFinished: () => _save(
                      (_previewStep ?? step).toDouble(),
                    ),
                  )
                : Slider(
              max: (sizes.length - 1).toDouble(),
              divisions: sizes.length - 1,
              value: step.toDouble(),
              label: label,
              semanticFormatterCallback: (value) =>
                  _label(sizes[value.round()]),
              onChanged: (value) => setState(() {
                _adjustment++;
                _previewStep = value.round();
              }),
              onChangeEnd: _save,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [const Text('小'), Text(widget.preview ? '大' : '超大')],
            ),
          ),
        ],
      );
    },
  );
}
