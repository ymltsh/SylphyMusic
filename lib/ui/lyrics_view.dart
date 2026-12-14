import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';
import '../core/appearance.dart';
import 'lyric_theme_visuals.dart';
import 'plugin_visual_text.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../services/lyrics.dart';

List<LrcLine> mergedLyricLines(String text) {
  // Original and translation often share a timestamp. Keep them together.
  final lines = <LrcLine>[];
  for (final line in parseLrc(text)) {
    if (lines.isNotEmpty && lines.last.at == line.at) {
      final previous = lines.removeLast();
      lines.add(
        LrcLine(
          line.at,
          [
            previous.text,
            line.text,
          ].where((text) => text.isNotEmpty).join('\n'),
        ),
      );
    } else {
      lines.add(line);
    }
  }
  return lines;
}

class LyricsView extends StatefulWidget {
  const LyricsView({
    super.key,
    required this.text,
    required this.position,
    this.onSeek,
    this.initialFontSize = 22,
    this.fontWeight,
    this.highlightColor,
    this.textAlign = TextAlign.center,
    this.showToolbar = true,
    this.visualTheme = LyricVisualTheme.classic,
  });
  final String text;
  final Duration position;
  final ValueChanged<Duration>? onSeek;
  final double initialFontSize;
  final FontWeight? fontWeight;
  final Color? highlightColor;
  final TextAlign textAlign;
  final bool showToolbar;
  final LyricVisualTheme visualTheme;
  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final controller = ScrollController();
  late List<LrcLine> lines;
  int active = -1;
  int _cue = -1;
  bool following = true;
  double fontSize = 22;
  List<double> heights = [];
  List<double> offsets = [];
  double edge = 0;
  bool pending = false;
  String? geometryKey;

  Future<void> _copyLine(String text) async {
    final value = text.trim();
    if (value.isEmpty) return;
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(const SnackBar(content: Text('已复制歌词')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(const SnackBar(content: Text('复制失败，请重试')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    fontSize = widget.initialFontSize;
    _parse();
  }

  void _parse() {
    lines = mergedLyricLines(widget.text);
    _selectCue(activeLrcIndex(lines, widget.position));
    geometryKey = null;
    following = true;
    _scheduleFollow();
  }

  @override
  void didUpdateWidget(LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFontSize != widget.initialFontSize) {
      fontSize = widget.initialFontSize;
    }
    if (oldWidget.initialFontSize != widget.initialFontSize ||
        oldWidget.fontWeight != widget.fontWeight) {
      geometryKey = null;
    }
    if (oldWidget.text != widget.text) {
      _parse();
      return;
    }
    final next = activeLrcIndex(lines, widget.position);
    if (next != _cue) {
      final previousTarget = _scrollIndex;
      _selectCue(next);
      if (_scrollIndex != previousTarget) _scheduleFollow();
    }
  }

  int get _scrollIndex => active < 0 ? math.max(0, _cue) : active;

  void _selectCue(int index) {
    _cue = index;
    while (index >= 0 && index < lines.length && lines[index].text.isEmpty) {
      index++;
    }
    active = index < lines.length ? index : -1;
  }

  void _scheduleFollow() {
    if (pending) return;
    pending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      pending = false;
      if (!mounted || !following || !controller.hasClients || offsets.isEmpty) {
        return;
      }
      final index = _scrollIndex;
      final target =
          (edge +
                  offsets[index] +
                  heights[index] / 2 -
                  controller.position.viewportDimension * .43)
              .clamp(0.0, controller.position.maxScrollExtent);
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpTo(target);
      } else {
        controller.animateTo(
          target,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  List<InlineSpan> _spans(String text, {Color? secondaryColor}) {
    if (text.isEmpty) return const [TextSpan(text: ' ')];
    final parts = text.split('\n');
    return [
      TextSpan(text: parts.first),
      if (parts.length > 1)
        TextSpan(
          text: '\n${parts.skip(1).join('\n')}',
          style: TextStyle(
            fontSize: fontSize * .65,
            height: 1.5,
            fontWeight: widget.fontWeight ?? FontWeight.w400,
            color: secondaryColor,
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.titleLarge!.copyWith(
      fontSize: fontSize,
      height: 1.5,
      fontWeight: widget.fontWeight ?? FontWeight.w600,
    );
    return Column(
      children: [
        if (widget.showToolbar)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
            child: Row(
              children: [
                Icon(
                  lines.isEmpty
                      ? Icons.notes_rounded
                      : Icons.graphic_eq_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    lines.isEmpty
                        ? '文本歌词 · 暂无时间轴'
                        : following
                        ? '歌词 · 跟随播放'
                        : '歌词 · 自由浏览',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                SylphyPopupMenuButton<double>(
                  tooltip: '歌词字号',
                  icon: const Icon(Icons.text_fields_rounded),
                  initialValue: fontSize,
                  onSelected: (value) => setState(() {
                    fontSize = value;
                    geometryKey = null;
                  }),
                  itemBuilder: (_) => [
                    for (final entry in {
                      18.0: '小',
                      22.0: '标准',
                      28.0: '大',
                    }.entries)
                      CheckedPopupMenuItem(
                        value: entry.key,
                        checked: fontSize == entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                ),
              ],
            ),
          ),
        Expanded(
          child: lines.isEmpty
              ? SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final line in widget.text.trim().split('\n'))
                        InkWell(
                          onLongPress: line.trim().isEmpty
                              ? null
                              : () => _copyLine(line),
                          child: Text(
                            line,
                            style: style,
                            textAlign: widget.textAlign,
                          ),
                        ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final scaler = MediaQuery.textScalerOf(context);
                    final width = (constraints.maxWidth - 56).clamp(
                      1.0,
                      double.infinity,
                    );
                    final key =
                        '${constraints.maxWidth}/${constraints.maxHeight}/$style/${scaler.scale(fontSize)}/${Directionality.of(context)}/${widget.textAlign}';
                    if (geometryKey != key) {
                      geometryKey = key;
                      heights = [];
                      offsets = [];
                      var offset = 0.0;
                      for (final line in lines) {
                        final painter = TextPainter(
                          text: TextSpan(
                            style: style,
                            children: _spans(line.text),
                          ),
                          textDirection: Directionality.of(context),
                          textScaler: scaler,
                          textAlign: widget.textAlign,
                        )..layout(maxWidth: width);
                        offsets.add(offset);
                        final rowHeight = painter.height + 28;
                        final height = line.text.isEmpty
                            ? rowHeight / 4
                            : rowHeight;
                        heights.add(height);
                        offset += height;
                        painter.dispose();
                      }
                      edge = constraints.maxHeight * .43;
                      _scheduleFollow();
                    }
                    return Stack(
                      children: [
                        ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.white,
                              Colors.white,
                              Colors.transparent,
                            ],
                            stops: [0, .12, .85, 1],
                          ).createShader(bounds),
                          child: NotificationListener<UserScrollNotification>(
                            onNotification: (notification) {
                              if (notification.direction !=
                                      ScrollDirection.idle &&
                                  following) {
                                setState(() => following = false);
                              }
                              return false;
                            },
                            child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context)
                                  .copyWith(scrollbars: false),
                              child: ListView.builder(
                                key: const ValueKey('timed-lyrics'),
                                controller: controller,
                                padding: EdgeInsets.only(
                                  top: edge,
                                  bottom: constraints.maxHeight - edge,
                                ),
                                itemCount: lines.length,
                                itemExtentBuilder: (index, _) => heights[index],
                                itemBuilder: (context, index) {
                                  final selected = index == active;
                                  final line = lines[index];
                                  return Semantics(
                                    selected: selected,
                                    label: line.text.isEmpty ? '间奏' : null,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onLongPress: line.text.trim().isEmpty
                                          ? null
                                          : () => _copyLine(line.text),
                                      onTap: widget.onSeek == null
                                          ? null
                                          : () {
                                              setState(() => following = true);
                                              widget.onSeek!(
                                                line.at < Duration.zero
                                                    ? Duration.zero
                                                    : line.at,
                                              );
                                              _scheduleFollow();
                                            },
                                      child: line.text.isEmpty
                                          ? const SizedBox.expand()
                                          : Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 28,
                                                    vertical: 14,
                                                  ),
                                              child: AnimatedDefaultTextStyle(
                                                duration:
                                                    MediaQuery.disableAnimationsOf(
                                                      context,
                                                    )
                                                    ? Duration.zero
                                                    : const Duration(
                                                        milliseconds: 220,
                                                      ),
                                                style: style.copyWith(
                                                  color: selected
                                                      ? widget.highlightColor ??
                                                            scheme.primary
                                                      : scheme.onSurface
                                                            .withValues(
                                                              alpha: lyricInactiveOpacity(widget.visualTheme),
                                                            ),
                                                  shadows: selected
                                                      ? lyricHighlightShadows(
                                                          widget.visualTheme,
                                                          widget.highlightColor ?? scheme.primary,
                                                        )
                                                      : const [],
                                                ),
                                                textAlign: widget.textAlign,
                                                child: Text.rich(
                                                  TextSpan(
                                                    children: _spans(
                                                      line.text,
                                                      secondaryColor: scheme
                                                          .onSurface
                                                          .withValues(
                                                            alpha: selected
                                                                ? .68
                                                                : .38,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        if (!following)
                          Positioned(
                            bottom: 12,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: FilledButton.tonalIcon(
                                onPressed: () {
                                  setState(() => following = true);
                                  _scheduleFollow();
                                },
                                icon: const Icon(
                                  Icons.my_location_rounded,
                                  size: 18,
                                ),
                                label: const Text('回到当前'),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class LyricsPreview extends StatefulWidget {
  const LyricsPreview({
    super.key,
    required this.text,
    required this.position,
    this.fontSize = 24,
    this.lineHeight = 1.5,
    this.fontWeight,
    this.textAlign = TextAlign.center,
    this.highlightColor,
    this.activeVisual, this.pastVisual, this.futureVisual,
    this.activeEffects,this.pastEffects,this.futureEffects,
    this.transitionDuration = const Duration(milliseconds: 320),
  });
  final String text;
  final Duration position;
  final double fontSize;
  final double lineHeight;
  final FontWeight? fontWeight;
  final TextAlign textAlign;
  final Color? highlightColor;
  final TextStyle? activeVisual, pastVisual, futureVisual;
  final PluginTextEffects? activeEffects,pastEffects,futureEffects;
  final Duration transitionDuration;

  @override
  State<LyricsPreview> createState() => _LyricsPreviewState();
}

class _LyricsPreviewState extends State<LyricsPreview> {
  Object? _windowInputs;
  Widget? _window;
  late List<LrcLine> _merged;
  late List<LrcLine> _visibleCues;
  late List<String> _lines;
  String get text => widget.text;
  Duration get position => widget.position;
  double get fontSize => widget.fontSize;
  double get lineHeight => widget.lineHeight;
  Color? get highlightColor => widget.highlightColor;

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(LyricsPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != text) _parse();
  }

  void _parse() {
    _merged = mergedLyricLines(text);
    _visibleCues = _merged.where((line) => line.text.isNotEmpty).toList();
    _lines = _merged.isEmpty
        ? text
              .split('\n')
              .map((line) => line.trim())
              .where((line) => line.isNotEmpty)
              .toList()
        : [for (final line in _visibleCues) line.text.split('\n').first.trim()];
    if (_merged.isEmpty && _lines.isEmpty) _lines = ['···'];
  }

  int _highlightedIndex() {
    final active = activeLrcIndex(_merged, position);
    if (active < 0) return 0;
    final previous = activeLrcIndex(_visibleCues, position);
    // An empty cue advances the highlight. A trailing gap lands past the list.
    return _merged[active].text.isEmpty ? previous + 1 : previous;
  }

  @override
  Widget build(BuildContext context) {
    if (_lines.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final plain = _merged.isEmpty;
    final current = _highlightedIndex();
    final textAlign = widget.textAlign;
    final alignment = switch (textAlign) {
      TextAlign.left => Alignment.centerLeft,
      TextAlign.right => Alignment.centerRight,
      TextAlign.start => AlignmentDirectional.centerStart,
      TextAlign.end => AlignmentDirectional.centerEnd,
      _ => Alignment.center,
    };
    final emphasisWeight = widget.fontWeight ?? FontWeight.w600;
    final otherWeight = widget.fontWeight ?? FontWeight.w400;
    return LayoutBuilder(
      builder: (context, constraints) {
        final lines = _lines;
        final scaler = MediaQuery.textScalerOf(context);
        final locale = Localizations.maybeLocaleOf(context);
        final inputs = (
          text,
          current,
          constraints,
          theme,
          scaler,
          locale,
          fontSize,
          lineHeight,
          widget.fontWeight,
          textAlign,
          highlightColor,
          (widget.activeVisual, widget.pastVisual, widget.futureVisual, widget.transitionDuration),
          (widget.activeEffects,widget.pastEffects,widget.futureEffects),
          Directionality.of(context),
          DefaultTextStyle.of(context).style,
          MediaQuery.disableAnimationsOf(context),
        );
        if (_windowInputs == inputs && _window != null) return _window!;
        _windowInputs = inputs;
        TextStyle styleFor(int index) =>
            DefaultTextStyle.of(context).style.merge(
              (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
                fontSize: fontSize,
                height: lineHeight,
                fontWeight: index == current ? emphasisWeight : otherWeight,
                color: index == current
                    ? highlightColor ?? scheme.primary
                    : scheme.onSurface.withValues(alpha: .42),
              ).merge(index == current ? widget.activeVisual
                  : index < current ? widget.pastVisual : widget.futureVisual),
            );
        final heights = <int, double>{};
        double heightAt(int index) => heights.putIfAbsent(index, () {
          final painter = TextPainter(
            text: TextSpan(
              text: lines[index],
              style: styleFor(index).copyWith(fontWeight: (index==current?widget.activeVisual:index<current?widget.pastVisual:widget.futureVisual)?.fontWeight??emphasisWeight),
            ),
            textDirection: Directionality.of(context),
            textAlign: textAlign,
            textScaler: scaler,
            locale: locale,
            maxLines: 2,
            ellipsis: '…',
          )..layout(maxWidth: constraints.maxWidth);
          final height = painter.height;
          painter.dispose();
          return height;
        });
        var count = math.min(5, lines.length);
        var start = 0;
        // Keep the current sentence complete before adding neighbouring lines.
        // A wrapped sentence consumes its actual two-line height.
        while (true) {
          start = plain
              ? 0
              : (current - (count - 1) ~/ 2)
                    .clamp(0, math.max(0, lines.length - count))
                    .toInt();
          final height = List.generate(
            count,
            (i) => heightAt(start + i),
          ).fold(0.0, (total, value) => total + value);
          if (height <= constraints.maxHeight || count == 1) break;
          count--;
        }
        final duration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : widget.transitionDuration;
        final windowKey = ValueKey((text, start, count));
        final windowHeight = List.generate(
          count,
          (i) => heightAt(start + i),
        ).fold(0.0, (sum, height) => sum + height);
        final distance =
            constraints.maxHeight > 0 && constraints.maxHeight.isFinite
            ? (windowHeight / count / constraints.maxHeight).clamp(0.0, 1.0)
            : .2;
        return _window = ClipRect(
          child: AnimatedSwitcher(
            duration: duration,
            switchInCurve: Curves.easeInOutCubic,
            switchOutCurve: Curves.easeInOutCubic,
            transitionBuilder: (child, animation) {
              final entering = child.key == windowKey;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(0, entering ? distance : -distance),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Center(
              key: windowKey,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = start; index < start + count; index++)
                        SizedBox(
                          height: heightAt(index),
                          child: Align(
                            alignment: alignment,
                            child: AnimatedDefaultTextStyle(
                              duration: duration,
                              curve: Curves.easeInOutCubic,
                              style: styleFor(index),
                              child: PluginVisualText(
                                lines[index],effects:index==current?widget.activeEffects:index<current?widget.pastEffects:widget.futureEffects,
                                maxLines: 2,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                textAlign: textAlign,
                                textScaler: scaler,
                                locale: locale,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
