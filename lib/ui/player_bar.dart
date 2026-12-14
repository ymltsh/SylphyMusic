import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import 'design_system/iconography.dart';
import 'design_system/miuix_adaptive.dart';
import 'design_system/glass_surface.dart';
import 'design_system/ui_style_availability.dart';

import '../core/app_controller.dart';
import '../core/appearance.dart';
import '../core/models.dart';
import 'cover_art.dart';
import 'wide_mini_player.dart';
import 'cover_palette.dart';
import 'now_playing.dart';
import 'playing_song_tile.dart';
import 'playback_mode_button.dart';
import 'playback_controls.dart';
import 'playback_target_button.dart';
import 'track_lookup.dart';

String formatTime(Duration time) =>
    '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

// The mini player opens as a bottom sheet-like full page, with a matching
// downward exit animation when the user dismisses it.
Route<void> _nowPlayingRoute(SylphyApp app) => PageRouteBuilder<void>(
  pageBuilder: (_, _, _) => NowPlayingPage(app: app),
  transitionDuration: const Duration(milliseconds: 320),
  reverseTransitionDuration: const Duration(milliseconds: 260),
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            ),
          ),
      child: child,
    );
  },
);

class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.app,
    this.compact = false,
    this.immersive = false,
    this.docked = false,
    this.onCollapse,
    this.glassBackdrop,
  });
  final MiuixBackdrop? glassBackdrop;
  final SylphyApp app;
  final bool compact;
  final bool immersive;
  final bool docked;
  final VoidCallback? onCollapse;
  Future<void> _act(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('播放操作失败，请重试')));
      }
    }
  }

  bool _liquidGlass(BuildContext context) =>
      UiStyleAvailability.miuixAvailable &&
      app.appearance.miuixLiquidGlass &&
      !MediaQuery.highContrastOf(context);

  bool _plainBlur(BuildContext context) => app.appearance.glass &&
      !MediaQuery.highContrastOf(context);

  Widget _floatingBar(BuildContext context, Widget bar) {
    final track = app.playbackTarget.current;
    final scheme = Theme.of(context).colorScheme;
    final miuix = SylphyMiuixStyle.enabled(context);
    final shape = SylphyMiuixStyle.cardShape(
      context, cornerRadius: miuix ? 24 : 20,
    );
    return Stack(
      children: [
        if (track != null) _NowPlayingCoverWarmup(app: app, track: track),
        if (_liquidGlass(context))
          SylphyGlassSurface(
            enabled: true,
            backdrop: glassBackdrop,
            radius: miuix ? 24 : 20,
            child: bar,
          )
        else
        DecoratedBox(
          decoration: ShapeDecoration(
            shape: shape,
            shadows: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: miuix ? .13 : .09),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: _plainBlur(context)
                ? BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: bar,
                  )
                : bar,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = app.playbackTarget, track = app.playbackTarget.current;
    final scheme = Theme.of(context).colorScheme;
    final enabled = player.hasMediaOrQueue;
    final size = MediaQuery.sizeOf(context);
    final usePcBar =
        docked ||
        switch (app.appearance.miniPlayerBarStyle) {
          MiniPlayerBarStyle.automatic =>
            (Platform.isWindows || size.width > size.height) &&
                size.width >= 600 &&
                !immersive,
          MiniPlayerBarStyle.pc => true,
          MiniPlayerBarStyle.standard => false,
        };
    if (compact && usePcBar) {
      final bar = WideMiniPlayer(
        app: app,
        onOpen: () => Navigator.of(context).push(_nowPlayingRoute(app)),
        onQueue: () => showQueue(context),
        onCollapse: onCollapse,
        transparentSurface: !docked && (_liquidGlass(context) || _plainBlur(context)),
        includeBottomInset: docked,
      );
      return docked ? bar : _floatingBar(context, bar);
    }
    if (compact) {
      final bar = Material(
        color: _liquidGlass(context) || _plainBlur(context)
            ? Colors.transparent
            : scheme.surfaceContainer,
        child: InkWell(
          onTap: track == null
              ? null
              : () => Navigator.of(context).push(_nowPlayingRoute(app)),
          onLongPress: onCollapse,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  children: [
                    if (track != null)
                      CoverArt(app: app, track: track, size: 44)
                    else
                      const SizedBox.square(
                        dimension: 44,
                        child: SylphyIcon(Icons.headphones_rounded),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track?.title ?? (player.remote ? player.status : '选择一首音乐开始播放'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (track != null)
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onLongPress: () {},
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PlaybackTargetButton(app: app),
                          PlaybackModeButton(playback: player),
                          IconButton.filled(
                            tooltip: player.playing ? '暂停' : '播放',
                            onPressed: enabled
                                ? () => _act(context, player.toggle)
                                : null,
                            icon: SylphyIcon(
                              player.playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                          ),
                          IconButton(
                            tooltip: '播放队列',
                            onPressed: () => showQueue(context),
                            icon: const SylphyIcon(Icons.queue_music),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (player.buffering)
                const LinearProgressIndicator(minHeight: 2)
              else
                ListenableBuilder(
                  listenable: player,
                  builder: (context, _) => LinearProgressIndicator(
                    minHeight: 2,
                    value: player.duration.inMilliseconds <= 0
                        ? 0
                        : (player.position.inMilliseconds /
                                  player.duration.inMilliseconds)
                              .clamp(0, 1),
                  ),
                ),
            ],
          ),
        ),
      );
      return _floatingBar(context, bar);
    }
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlaybackTargetButton(app: app),
        PlaybackModeButton(playback: player),
        IconButton(
          tooltip: '上一首',
          onPressed: enabled ? () => _act(context, player.previous) : null,
          icon: const SylphyIcon(Icons.skip_previous),
        ),
        IconButton.filled(
          style: IconButton.styleFrom(
            minimumSize: Size.square(immersive ? 68 : 56),
            iconSize: immersive ? 36 : 28,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          tooltip: player.playing ? '暂停' : '播放',
          onPressed: enabled ? () => _act(context, player.toggle) : null,
          icon: SylphyIcon(
            player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
        ),
        IconButton(
          tooltip: '下一首',
          onPressed: enabled ? () => _act(context, player.next) : null,
          icon: const SylphyIcon(Icons.skip_next),
        ),
        IconButton(
          tooltip: '播放队列',
          onPressed: () => showQueue(context),
          icon: const SylphyIcon(Icons.queue_music_rounded),
        ),
      ],
    );
    if (immersive) {
      return SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PlayerProgress(app: app),
                  const SizedBox(height: 16),
                  SizedBox(height: 72, child: PlayerControls(app: app)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final description = Expanded(
      child: InkWell(
        onTap: track == null
            ? null
            : () => Navigator.of(context).push(_nowPlayingRoute(app)),
        child: Row(
          children: [
            if (track != null) _NowPlayingCoverWarmup(app: app, track: track),
            if (track != null) CoverArt(app: app, track: track),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track?.title ?? (player.remote ? player.status : '选择一首音乐开始播放'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (track != null)
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Material(
      elevation: 4,
      color: scheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (player.buffering) const LinearProgressIndicator(minHeight: 2),
              LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth < 620
                    ? Column(
                        children: [
                          Row(children: [description]),
                          controls,
                        ],
                      )
                    : Row(children: [description, controls]),
              ),
              if (track != null)
                ListenableBuilder(
                  listenable: player,
                  builder: (context, _) => Row(
                    children: [
                      Text(
                        formatTime(player.position),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Expanded(
                        child: Slider(
                          value: player.position.inMilliseconds
                              .clamp(0, player.duration.inMilliseconds)
                              .toDouble(),
                          max: player.duration.inMilliseconds <= 0
                              ? 1
                              : player.duration.inMilliseconds.toDouble(),
                          onChanged: player.duration > Duration.zero
                              ? (value) => _act(
                                  context,
                                  () => player.seek(
                                    Duration(milliseconds: value.round()),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Text(
                        formatTime(player.duration),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void showQueue(BuildContext context) {
    final glass = _liquidGlass(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: !glass,
      backgroundColor: glass ? Colors.transparent : null,
      elevation: glass ? 0 : null,
      builder: (context) {
        final queue = SizedBox(
          height: MediaQuery.sizeOf(context).height * .7,
          child: _PlaybackQueueSheet(app: app),
        );
        if (!glass) return queue;
        return SylphyGlassSurface(
          enabled: true,
          panel: true,
          radius: 28,
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.onSurfaceVariant
                          .withValues(alpha: .4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                queue,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NowPlayingCoverWarmup extends StatefulWidget {
  const _NowPlayingCoverWarmup({required this.app, required this.track});

  final SylphyApp app;
  final Track track;

  @override
  State<_NowPlayingCoverWarmup> createState() => _NowPlayingCoverWarmupState();
}

class _NowPlayingCoverWarmupState extends State<_NowPlayingCoverWarmup> {
  String? _scheduled;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant _NowPlayingCoverWarmup oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  void _schedule() {
    if (!TickerMode.valuesOf(context).enabled) {
      _scheduled = null;
      return;
    }
    final track = widget.track;
    final brightness = Theme.of(context).brightness;
    final key =
        '${track.ref.key}/${track.artworkVersion}/${widget.app.artwork.revision(track)}/${brightness.name}';
    if (_scheduled == key) return;
    _scheduled = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _scheduled != key) return;
      // Start asynchronous I/O and worker quantization immediately after the
      // first mini-player frame. An idle-priority task can starve while the
      // player has continuous animation frames.
      unawaited(_precache(key, track, brightness));
    });
  }

  Future<void> _precache(String key, Track track, Brightness brightness) async {
    try {
      final file = await widget.app.artwork.load(track);
      if (!mounted || _scheduled != key || file == null) return;
      // Same single-flight palette used by the full-screen player; the CPU-
      // intensive portion runs on a worker isolate, never on the UI isolate.
      // The ambient background uses its own 256px image; a separate
      // large FileImage would not warm that cache.
      await coverColorScheme(
        file,
        brightness: brightness,
        isCurrent: () => mounted && _scheduled == key,
      );
    } catch (_) {
      // Prefetch is best-effort; normal artwork loading remains unchanged.
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _PlaybackQueueSheet extends StatefulWidget {
  const _PlaybackQueueSheet({required this.app});

  final SylphyApp app;

  @override
  State<_PlaybackQueueSheet> createState() => _PlaybackQueueSheetState();
}

class _PlaybackQueueSheetState extends State<_PlaybackQueueSheet> {
  static const double _rowExtent = 76;
  final ScrollController _scrollController = ScrollController(
    keepScrollOffset: false,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToCurrent(animate: false);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('播放操作失败，请重试')));
      }
    }
  }

  void _scrollToCurrent({bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final snapshot = widget.app.playbackTarget.snapshot;
    if (widget.app.playbackTarget.queueLength==0) return;

    final position = _scrollController.position;
    final offset =
        (snapshot.index * _rowExtent -
                (position.viewportDimension - _rowExtent) / 2)
            .clamp(0.0, position.maxScrollExtent)
            .toDouble();
    if (animate) {
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(offset);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: AnimatedBuilder(
      animation: widget.app.playbackTarget.viewState,
      builder: (context, _) {
        final player = widget.app.playbackTarget;
        final snapshot = player.snapshot;
        final scheme = Theme.of(context).colorScheme;
        return Column(
          children: [
            ListTile(
              title: Text('播放队列 · ${player.queueLength} 首'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '定位当前播放歌曲',
                    icon: const SylphyIcon(Icons.gps_fixed_rounded, size: 24),
                    onPressed: player.queueLength==0
                        ? null
                        : () => _scrollToCurrent(),
                  ),
                  TextButton(
                    onPressed: player.queueLength==0
                        ? null
                        : () => _act(player.clearQueue),
                    child: const Text('清空'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RawScrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                interactive: true,
                thickness: 5,
                radius: const Radius.circular(8),
                thumbColor: scheme.onSurfaceVariant.withValues(alpha: .38),
                child: ListView.builder(
                  controller: _scrollController,
                  cacheExtent: 0,
                  padding: const EdgeInsets.only(bottom: 8, right: 8),
                  itemExtent: _rowExtent,
                  itemCount: player.queueLength,
                  itemBuilder: (context, index) {
                    final isCurrent = index == snapshot.index;
                    final targetEpoch=player.targetEpoch,queueEpoch=player.queueEpoch;
                    Future<void> act(Future<void> Function() command)async{
                      if(player.targetEpoch!=targetEpoch||(player.remote&&player.queueEpoch!=queueEpoch))return;
                      await command();
                    }
                    Widget tile(BuildContext context,Track? track)=>ListTile(
                        selected: isCurrent,
                        selectedTileColor: scheme.primary.withValues(
                          alpha: .08,
                        ),
                        leading: track == null
                            ? const SizedBox.square(
                                dimension: 48,
                                child: SylphyIcon(Icons.music_note_outlined),
                              )
                            : SizedBox.square(
                                dimension: 48,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CoverArt(
                                      app: widget.app,
                                      track: track,
                                      size: 48,
                                    ),
                                    if (isCurrent)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(2),
                                            child: PlaybackEqualizer(
                                              playing: player.playing,
                                              color: scheme.onPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                        title: Text(
                          track?.title ?? '不可用歌曲',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          track?.artist ?? '来源已移除',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _act(() => act(() => player.jumpTo(index))),
                        trailing: IconButton(
                          tooltip: '移出队列',
                          icon: const SylphyIcon(Icons.close),
                          onPressed: () => _act(() => act(() => player.removeAt(index))),
                        ),
                      );
                    if(player.remote){
                      return _ProjectedQueueRow(key:ValueKey((player.targetEpoch,player.queueEpoch,index)),app:widget.app,index:index,builder:tile);
                    }
                    final key=snapshot.tracks[index];
                    return TrackLookup(key:ValueKey('queue:$index:$key'),app:widget.app,ref:TrackRef.parse(key),builder:tile);
                  },
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ProjectedQueueRow extends StatefulWidget{
  const _ProjectedQueueRow({super.key,required this.app,required this.index,required this.builder});
  final SylphyApp app;
  final int index;
  final Widget Function(BuildContext,Track?) builder;
  @override State<_ProjectedQueueRow> createState()=>_ProjectedQueueRowState();
}
class _ProjectedQueueRowState extends State<_ProjectedQueueRow>{
  late final Future<Track?> _track=widget.app.playbackTarget.queueEntry(widget.index);
  @override Widget build(BuildContext context){
    final player=widget.app.playbackTarget;
    if(player.snapshot.index==widget.index&&player.current!=null)return widget.builder(context,player.current);
    return FutureBuilder<Track?>(future:_track,builder:(context,snapshot)=>widget.builder(context,snapshot.data));
  }
}
