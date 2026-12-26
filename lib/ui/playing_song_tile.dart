import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_system/iconography.dart';

import 'package:flutter_miuix/miuix.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import 'cover_art.dart';
import 'design_system/miuix_adaptive.dart';
import 'miuix/miuix_song_row_style.dart';

/// A song row with a quiet current-track tint and a live equalizer badge.
/// Progress notifications do not trigger a rebuild unless the active track or
/// its play/pause status actually changes.
class PlayingSongTile extends StatefulWidget {
  const PlayingSongTile({
    super.key,
    required this.app,
    required this.track,
    required this.title,
    required this.subtitle,
    this.leading,
    this.trackPosition,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.selectedInBatch = false,
    this.contentPadding,
  });

  final SylphyApp app;
  final Track track;
  final String title, subtitle;
  final Widget? leading, trailing;
  final int? trackPosition;
  final VoidCallback? onTap, onLongPress;
  final bool selectedInBatch;
  final EdgeInsetsGeometry? contentPadding;

  @override
  State<PlayingSongTile> createState() => _PlayingSongTileState();
}

class _PlayingSongTileState extends State<PlayingSongTile> {
  bool _isCurrent = false;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _sync(notify: false);
    widget.app.playbackTarget.viewState.addListener(_onPlaybackChanged);
  }

  @override
  void didUpdateWidget(covariant PlayingSongTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.app.playbackTarget, widget.app.playbackTarget)) {
      oldWidget.app.playbackTarget.viewState.removeListener(_onPlaybackChanged);
      widget.app.playbackTarget.viewState.addListener(_onPlaybackChanged);
    }
    _sync(notify: false);
  }

  void _onPlaybackChanged() => _sync(notify: true);

  void _sync({required bool notify}) {
    final isCurrent = widget.app.playbackTarget.currentRef == widget.track.ref;
    final isPlaying = isCurrent && widget.app.playbackTarget.playing;
    if (_isCurrent == isCurrent && _isPlaying == isPlaying) return;
    _isCurrent = isCurrent;
    _isPlaying = isPlaying;
    if (notify && mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.app.playbackTarget.viewState.removeListener(_onPlaybackChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final miuix = SylphyMiuixStyle.enabled(context);
    final palette = miuix ? MiuixTheme.of(context).colors : null;
    // Keep a single continuous list. Only the current/batch-selected row is
    // tinted; ordinary rows remain transparent instead of becoming cards.
    final highlight = miuix
        ? MiuixSongRowStyle.highlight(
            palette!,
            current: _isCurrent,
            selectedInBatch: widget.selectedInBatch,
          )
        : widget.selectedInBatch
        ? scheme.primary.withValues(alpha: .15)
        : _isCurrent
        ? scheme.primary.withValues(alpha: .09)
        : Colors.transparent;
    final artwork = SizedBox.square(
      dimension: 48,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child:
                widget.leading ??
                CoverArt(
                  app: widget.app,
                  track: widget.track,
                  borderRadius: miuix ? MiuixSongRowStyle.coverRadius : 10,
                ),
          ),
          if (_isCurrent)
            Positioned(
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: miuix
                    ? ShapeDecoration(
                        color: palette!.primary,
                        shape: const MiuixSquircleBorder(cornerRadius: 5),
                      )
                    : BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 2,
                  ),
                  child: PlaybackEqualizer(
                    playing: _isPlaying,
                    color: palette?.onPrimary ?? scheme.onPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return AnimatedContainer(
      duration: miuix && MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: miuix ? MiuixMotion.standardDecelerate : Curves.easeOut,
      decoration: miuix
          ? ShapeDecoration(
              color: highlight,
              shape: const MiuixSquircleBorder(cornerRadius: 16),
            )
          : BoxDecoration(color: highlight),
      child: SylphyMiuixPressable(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: ListTile(
          contentPadding: widget.contentPadding,
          selected: _isCurrent || widget.selectedInBatch,
          selectedColor: palette?.primary ?? scheme.primary,
          // The outer Squircle owns the only row highlight in Miuix mode.
          tileColor: miuix ? Colors.transparent : null,
          selectedTileColor: miuix ? Colors.transparent : null,
          leading: widget.trackPosition == null
              ? artwork
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${widget.trackPosition}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(width: 8),
                    artwork,
                  ],
                ),
          title: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: miuix
                ? TextStyle(
                    color: palette!.onSurface,
                    fontWeight: _isCurrent ? FontWeight.w600 : null,
                  )
                : _isCurrent
                ? const TextStyle(fontWeight: FontWeight.w600)
                : null,
          ),
          subtitle: Text(
            widget.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: miuix
                ? TextStyle(color: palette!.onSurfaceVariantSummary)
                : null,
          ),
          onTap: miuix && widget.onTap != null ? null : widget.onTap,
          onLongPress: miuix && widget.onTap != null
              ? null
              : widget.onLongPress,
          trailing: miuix && widget.trailing != null
              ? MiuixSongMenuTheme(child: widget.trailing!)
              : widget.trailing,
        ),
      ),
    );
  }
}

/// Three subtle bars move only while the selected track is playing.
class PlaybackEqualizer extends StatefulWidget {
  const PlaybackEqualizer({
    super.key,
    required this.playing,
    required this.color,
  });

  final bool playing;
  final Color color;

  @override
  State<PlaybackEqualizer> createState() => _PlaybackEqualizerState();
}

class _PlaybackEqualizerState extends State<PlaybackEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );

  @override
  void initState() {
    super.initState();
    _updateAnimation();
  }

  @override
  void didUpdateWidget(covariant PlaybackEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing != oldWidget.playing) _updateAnimation();
  }

  void _updateAnimation() {
    if (widget.playing) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.playing) {
      return SylphyIcon(Icons.pause_rounded, size: 14, color: widget.color);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      return SylphyIcon(Icons.equalizer_rounded, size: 14, color: widget.color);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => SizedBox(
        width: 14,
        height: 14,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final offset in const [0.0, .28, .62])
              Container(
                width: 2.5,
                height:
                    4 +
                    10 *
                        (.5 +
                            .5 *
                                math.sin(
                                  2 * math.pi * (_controller.value + offset),
                                )),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
