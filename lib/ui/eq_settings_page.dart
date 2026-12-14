import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'settings_controls.dart';
import 'design_system/iconography.dart';
import 'design_system/miuix_adaptive.dart';

class EqSettingsPage extends StatelessWidget {
  const EqSettingsPage({super.key, required this.app});

  final SylphyApp app;

  static const _presets = {
    'flat': '平直',
    'bass': '低频增强',
    'vocal': '人声突出',
    'treble': '高频增强',
    'custom': '自定义',
  };

  Future<void> _apply(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('EQ 设置失败，请重试')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final playback = app.playback;
    return Scaffold(
      backgroundColor: SylphyMiuixStyle.enabled(context)
          ? miuixSettingsBackground(context) : null,
      extendBodyBehindAppBar: true,
    appBar: sylphyGradientAppBar(contentBehind: true,
        leading: settingsBackButton(context),
        title: const Text('均衡器'),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListenableBuilder(
              listenable: playback.viewState,
              builder: (context, _) => ListView(
                padding: EdgeInsets.fromLTRB(16, 8 + MediaQuery.paddingOf(context).top, 16, 24),
                children: [
                  SettingsGroup(
                    children: [
                      SwitchListTile(
                        title: const Text('启用均衡器'),
                        subtitle: const Text('10 段频率调节 · ±12 dB'),
                        secondary: const SettingsIcon(Icons.equalizer_rounded),
                        value: playback.eqEnabled,
                        onChanged: (enabled) => _apply(
                          context,
                          () => playback.setEqEnabled(enabled),
                        ),
                      ),
                    ],
                  ),
                  SettingsGroup(
                    title: '音效预设',
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final preset in _presets.entries)
                              ChoiceChip(
                                label: Text(preset.value),
                                selected: playback.eqPreset == preset.key,
                                onSelected: playback.eqEnabled
                                    ? (selected) {
                                        if (selected) {
                                          _apply(
                                            context,
                                            () => playback.setEqPreset(
                                              preset.key,
                                            ),
                                          );
                                        }
                                      }
                                    : null,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SettingsGroup(
                    title: '频段调节',
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              icon: const SylphyIcon(Icons.undo_rounded),
                              label: const Text('撤销'),
                              onPressed:
                                  playback.eqEnabled && playback.eqCanUndo
                                  ? () => _apply(context, playback.undoEq)
                                  : null,
                            ),
                            TextButton(
                              onPressed:
                                  playback.eqEnabled &&
                                      playback.eqGains.any((gain) => gain != 0)
                                  ? () => _apply(
                                      context,
                                      () => playback.setEqPreset('flat'),
                                    )
                                  : null,
                              child: const Text('全部归零'),
                            ),
                          ],
                        ),
                      ),
                      _EqFaders(
                        gains: playback.eqGains,
                        onGainChanged: playback.eqEnabled
                            ? (band, gain) => _apply(
                                context,
                                () => playback.setEqBand(band, gain),
                              )
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _frequencies = [
  '31 Hz',
  '62 Hz',
  '125 Hz',
  '250 Hz',
  '500 Hz',
  '1 kHz',
  '2 kHz',
  '4 kHz',
  '8 kHz',
  '16 kHz',
];
const _maxGain = 12;
const _faderHeight = 168.0;
const _trackInset = 14.0;

String _gainLabel(int gain) => switch (gain) {
  > 0 => '+$gain',
  < 0 => '−${gain.abs()}',
  _ => '0',
};

class _EqFaders extends StatefulWidget {
  const _EqFaders({required this.gains, required this.onGainChanged});

  final List<int> gains;
  final Future<void> Function(int band, int gain)? onGainChanged;

  @override
  State<_EqFaders> createState() => _EqFadersState();
}

class _EqFadersState extends State<_EqFaders> {
  final _previews = <int, int>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final caption = theme.textTheme.labelSmall!.copyWith(
      color: colors.onSurfaceVariant,
      fontSize: 11,
      height: 1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final scaler = MediaQuery.textScalerOf(context);
    final labelHeight = scaler.scale(11) * 1.2 + 10;
    final rulerWidth = scaler.scale(30);
    final columnWidth = scaler.scale(48).clamp(48.0, double.infinity);

    final commit = widget.onGainChanged;
    final curveGains = [for (var i = 0; i < widget.gains.length; i++)
      if (commit != null) _previews[i] ?? widget.gains[i] else widget.gains[i]];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('增益曲线', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(
                  height: 136,
                  child: CustomPaint(
                    painter: _EqCurvePainter(
                      gains: curveGains,
                      accent: commit == null ? colors.onSurfaceVariant : colors.primary,
                      grid: colors.outlineVariant,
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [for (final label in ['31 Hz', '250 Hz', '2 kHz', '16 kHz'])
                    Text(label, style: caption)],
                ),
                const SizedBox(height: 8),
                Text('曲线为各频段设置值的示意，并非实测频响。',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text('频段增益（dB）', style: theme.textTheme.labelLarge),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.transparent,
              inactiveTrackColor: Colors.transparent,
              disabledActiveTrackColor: Colors.transparent,
              disabledInactiveTrackColor: Colors.transparent,
              tickMarkShape: SliderTickMarkShape.noTickMark,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final available = constraints.maxWidth;
                final fullWidth =
                    rulerWidth + _frequencies.length * columnWidth;
                final columns = available >= fullWidth
                    ? _frequencies.length
                    : 5;
                final bankWidth = (rulerWidth + columns * columnWidth)
                    .clamp(available, double.infinity)
                    .toDouble();
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: bankWidth,
                    child: Column(
                      children: [
                        for (
                          var start = 0;
                          start < _frequencies.length;
                          start += columns
                        )
                          Padding(
                            padding: EdgeInsets.only(top: start == 0 ? 0 : 12),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  left: rulerWidth,
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: ColoredBox(
                                      color: colors.outlineVariant,
                                      child: const SizedBox(
                                        width: double.infinity,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    ExcludeSemantics(
                                      child: SizedBox(
                                        width: rulerWidth,
                                        height: _faderHeight,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              for (final gain in [
                                                _maxGain,
                                                0,
                                                -_maxGain,
                                              ])
                                                Text(
                                                  _gainLabel(gain),
                                                  style: caption,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    for (
                                      var band = start;
                                      band < start + columns;
                                      band++
                                    )
                                      Expanded(
                                        child: _EqBandFader(
                                          key: ValueKey(band),
                                          frequency: _frequencies[band],
                                          gain: widget.gains[band],
                                          onPreview: (gain) {
                                            if (!mounted) return;
                                            setState(() {
                                              if (gain == null) { _previews.remove(band); }
                                              else { _previews[band] = gain; }
                                            });
                                          },
                                          caption: caption,
                                          labelHeight: labelHeight,
                                          onSaved: commit == null
                                              ? null
                                              : (gain) => commit(band, gain),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EqBandFader extends StatefulWidget {
  const _EqBandFader({
    super.key,
    required this.frequency,
    required this.gain,
    required this.caption,
    required this.labelHeight,
    required this.onSaved,
    required this.onPreview,
  });

  final String frequency;
  final int gain;
  final TextStyle caption;
  final double labelHeight;
  final Future<void> Function(int gain)? onSaved;
  final ValueChanged<int?> onPreview;

  @override
  State<_EqBandFader> createState() => _EqBandFaderState();
}

class _EqBandFaderState extends State<_EqBandFader> {
  int? _previewGain;
  int _adjustment = 0;

  Future<void> _save(double value) async {
    final adjustment = _adjustment;
    final gain = value.round();
    try {
      if (_previewGain != null) {
        await widget.onSaved?.call(gain);
      }
    } finally {
      if (mounted && adjustment == _adjustment && _previewGain != null) {
        setState(() => _previewGain = null);
        widget.onPreview(null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = widget.onSaved != null;
    final gain = enabled ? (_previewGain ?? widget.gain) : widget.gain;
    final accent = enabled ? colors.primary : colors.onSurfaceVariant;
    final fill = (_faderHeight - 2 * _trackInset) * gain / (2 * _maxGain);
    final readoutStyle = gain == 0
        ? widget.caption
        : widget.caption.copyWith(color: accent, fontWeight: FontWeight.w700);

    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: widget.labelHeight,
            child: Center(child: Text(_gainLabel(gain), style: readoutStyle)),
          ),
        ),
        SizedBox(
          height: _faderHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: _trackInset,
                bottom: _trackInset,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const SizedBox(width: 8),
                ),
              ),
              if (fill != 0)
                Positioned(
                  top: _faderHeight / 2 - (fill > 0 ? fill : 0),
                  height: fill.abs(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const SizedBox(width: 8),
                  ),
                ),
              Positioned.fill(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Slider(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _trackInset,
                      ),
                      min: -_maxGain.toDouble(),
                      max: _maxGain.toDouble(),
                      divisions: 2 * _maxGain,
                      value: gain.toDouble(),
                      label: widget.frequency,
                      semanticFormatterCallback: (value) =>
                          '${_gainLabel(value.round())} dB',
                      onChanged: enabled
                          ? (value) {
                              setState(() {
                                _adjustment++;
                                _previewGain = value.round();
                              });
                              widget.onPreview(value.round());
                            }
                          : null,
                      onChangeEnd: _save,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ExcludeSemantics(
          child: SizedBox(
            height: widget.labelHeight,
            child: Center(child: Text(widget.frequency, style: widget.caption)),
          ),
        ),
      ],
    );
  }
}


class _EqCurvePainter extends CustomPainter {
  const _EqCurvePainter({required this.gains, required this.accent, required this.grid});
  final List<int> gains;
  final Color accent, grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (gains.length < 2 || size.width < 24 || size.height < 24) return;
    final rect = Rect.fromLTRB(8, 10, size.width - 8, size.height - 10);
    final gridPaint = Paint()..color = grid.withValues(alpha: .65)..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = rect.top + rect.height * i / 4;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
    }
    final points = [
      for (var i = 0; i < gains.length; i++)
        Offset(rect.left + rect.width * i / (gains.length - 1),
          rect.center.dy - rect.height * gains[i].clamp(-12, 12) / 24),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final mid = (a.dx + b.dx) / 2;
      line.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(rect.right, rect.center.dy)
      ..lineTo(rect.left, rect.center.dy)
      ..close();
    canvas.drawPath(area, Paint()..color = accent.withValues(alpha: .12));
    canvas.drawPath(line, Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round);
    for (final point in points) {
      canvas.drawCircle(point, 3.4, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.grid != grid ||
      oldDelegate.gains.length != gains.length ||
      gains.asMap().entries.any((entry) => oldDelegate.gains[entry.key] != entry.value);
}
