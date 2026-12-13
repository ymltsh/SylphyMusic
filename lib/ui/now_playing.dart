import 'package:flutter/material.dart';
import 'playback_target_button.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/player_layout.dart';
import 'cover_palette.dart';
import 'lyrics_page.dart';
import 'player_layout/layout_editor.dart';
import 'player_scene.dart';
import 'player_visuals.dart';
import 'song_info_sheet.dart';
import 'system_bars.dart';

class NowPlayingPage extends StatefulWidget {
  const NowPlayingPage({super.key, required this.app});
  final SylphyApp app;
  @override
  State<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends State<NowPlayingPage> {
  static final _fallbackLayout = playerTemplate();
  String? lyricsKey;
  Future<String?>? lyrics;
  String? _paletteKey;
  Future<CoverPalette?>? _paletteFuture;
  Animation<double>? _entryAnimation;
  bool _entryReady = false;
  ThemeData? _themeBase, _playerTheme;
  CoverPalette? _themePalette;
  double _dragOffset = 0;
  bool _dragging = false;
  double _horizontalOffset = 0;
  bool _openingLyrics = false;
  @override
  void initState() {
    super.initState();
    widget.app.assets.addListener(_assetChanged);
    widget.app.plugins.extensionRevision.addListener(_extensionChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (!identical(animation, _entryAnimation)) {
      _entryAnimation?.removeStatusListener(_entryStatusChanged);
      _entryAnimation = animation;
      animation?.addStatusListener(_entryStatusChanged);
    }
    if (animation == null || animation.status == AnimationStatus.completed) {
      _entryReady = true;
    }
  }

  void _entryStatusChanged(AnimationStatus status) {
    if (status != AnimationStatus.completed || _entryReady || !mounted) return;
    // Apply prewarmed colors only after the slide transition has finished.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_entryReady) setState(() => _entryReady = true);
    });
  }

  ThemeData _themeFor(ThemeData base, CoverPalette? palette) {
    if (!identical(base, _themeBase) || !identical(palette, _themePalette)) {
      _themeBase = base;
      _themePalette = palette;
      final scheme = palette?.applyTo(base.colorScheme) ?? base.colorScheme;
      _playerTheme = base.copyWith(
        colorScheme: scheme,
        scaffoldBackgroundColor: scheme.surface,
      );
    }
    return _playerTheme!;
  }

  void _extensionChanged() {
    if (mounted) setState(() { lyricsKey = null; lyrics = null; });
  }

  void _assetChanged() {
    final track = widget.app.playbackTarget.current,
        change = widget.app.assets.lastChange;
    if (track == null) return;
    if (change != null &&
        (change.sourceId != track.ref.sourceId ||
            (change.key != widget.app.artwork.key(track) &&
                change.key != widget.app.lyrics.key(track) &&
                change.key != widget.app.lyrics.manualKey(track)))) {
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _entryAnimation?.removeStatusListener(_entryStatusChanged);
    widget.app.assets.removeListener(_assetChanged);
    widget.app.plugins.extensionRevision.removeListener(_extensionChanged);
    super.dispose();
  }

  PlayerLayout get _layout =>
      widget.app.playerLayouts.active ?? _fallbackLayout;

  Future<CoverPalette?> _paletteFor(Track track, Brightness brightness) {
    final revision = widget.app.artwork.revision(track);
    final key =
        '${track.ref.key}/${track.artworkVersion}/$revision/${brightness.name}';
    if (_paletteKey != key) {
      _paletteKey = key;
      _paletteFuture = _loadPalette(
        track,
        brightness,
        () =>
            mounted &&
            _paletteKey == key &&
            widget.app.playbackTarget.currentRef == track.ref &&
            widget.app.playbackTarget.current?.artworkVersion ==
                track.artworkVersion &&
            widget.app.artwork.revision(track) == revision,
      );
    }
    return _paletteFuture!;
  }

  Future<CoverPalette?> _loadPalette(
    Track track,
    Brightness brightness,
    bool Function() isCurrent,
  ) async {
    final file = await widget.app.artwork.load(track);
    return file == null || !isCurrent()
        ? null
        : coverColorScheme(file, brightness: brightness, isCurrent: isCurrent);
  }

  Future<void> _openLyrics(
    Track track,
    ThemeData theme,
    PlayerLayout layout,
  ) async {
    if (_openingLyrics) return;
    _openingLyrics = true;
    try {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => LyricsPage(
            app: widget.app,
            track: track,
            theme: theme,
            lyrics: lyrics,
            background: layout.background,
            backgroundOpacity: layout.backgroundOpacity,
          ),
        ),
      );
    } finally {
      _openingLyrics = false;
    }
    if (mounted && widget.app.playbackTarget.currentRef == track.ref) {
      setState(() {
        lyrics = widget.app.loadDisplayLyrics(track);
      });
    }
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _horizontalOffset = 0;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (details.delta.dx < 0) {
      _horizontalOffset += details.delta.dx;
    }
  }

  void _onHorizontalDragEnd(
    DragEndDetails details,
    Track track,
    ThemeData theme,
    PlayerLayout layout,
  ) {
    final velocity = details.primaryVelocity ?? 0;
    final open = _horizontalOffset < -56 || velocity < -500;
    _horizontalOffset = 0;
    if (open) _openLyrics(track, theme, layout);
  }

  void _onHorizontalDragCancel() {
    _horizontalOffset = 0;
  }

  Future<void> _openEditor(
    Track track,
    ThemeData theme,
    PlayerLayout layout,
  ) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerLayoutEditor(
          app: widget.app,
          initial: layout,
          theme: theme,
          track: track,
          lyrics: lyrics,
        ),
      ),
    );
  }

  void _onVerticalDragStart(DragStartDetails details) {
    _dragging = true;
    if (_dragOffset != 0) setState(() => _dragOffset = 0);
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (details.delta.dy <= 0) return;
    setState(() {
      _dragOffset = (_dragOffset + details.delta.dy).clamp(0.0, 220.0);
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    _dragging = false;
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > 110 || velocity > 700) {
      Navigator.maybePop(context);
      return;
    }
    if (_dragOffset != 0) setState(() => _dragOffset = 0);
  }

  void _onVerticalDragCancel() {
    _dragging = false;
    if (_dragOffset != 0) setState(() => _dragOffset = 0);
  }

  void _showSongInfo(Track track) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SongInfoSheet(
      track: track,
      source: widget.app.sources
          .where((source) => source.id == track.ref.sourceId)
          .firstOrNull,
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      widget.app.playbackTarget.viewState,
      widget.app.appearance,
      widget.app.playerLayouts,
    ]),
    builder: (context, _) {
      final track = widget.app.playbackTarget.current;
      if (track == null) {
        return Scaffold(
          appBar: AppBar(actions: [PlaybackTargetButton(app: widget.app)]),
          body: SafeArea(child: Center(child: Text(widget.app.playbackTarget.remote
            ? widget.app.playbackTarget.status : '队列为空'))),
        );
      }
      final nextLyricsKey =
          '${track.ref.key}/${track.resourceVersion}/${track.displayLyrics.hashCode}/${widget.app.lyrics.revision(track)}/${widget.app.plugins.extensionRevision.value}';
      if (_entryReady && lyricsKey != nextLyricsKey) {
        lyricsKey = nextLyricsKey;
        lyrics = widget.app.loadDisplayLyrics(track);
      }
      final layout = _layout;
      // The app already generated this theme; playback ticks only reuse it.
      final baseTheme = Theme.of(context);
      final brightness = baseTheme.brightness;
      final paletteFuture = _entryReady ? _paletteFor(track, brightness) : null;
      return FutureBuilder<CoverPalette?>(
        // Discard the previous track's result while the next one loads.
        key: ValueKey(_entryReady ? _paletteKey : 'palette-pending'),
        future: paletteFuture,
        builder: (context, paletteSnapshot) {
          final palette =
              paletteSnapshot.connectionState == ConnectionState.done
              ? paletteSnapshot.data
              : null;
          final theme = _themeFor(baseTheme, palette);
          return Theme(
            data: theme,
            child: AppSystemBars(
              child: Scaffold(
                body: Stack(
                  children: [
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: PlayerBackdrop(
                          app: widget.app,
                          track: track,
                          background: layout.background,
                          opacity: layout.backgroundOpacity,
                          layoutOwnsBlur: true,
                          // Defer loading the cover backdrop until the
                          // entry transition finishes.
                          showAmbientBlur: _entryReady,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragStart: _onVerticalDragStart,
                        onVerticalDragUpdate: _onVerticalDragUpdate,
                        onVerticalDragEnd: _onVerticalDragEnd,
                        onVerticalDragCancel: _onVerticalDragCancel,
                        child: AnimatedContainer(
                          duration:
                              MediaQuery.disableAnimationsOf(context) ||
                                  _dragging
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          transform: Matrix4.translationValues(
                            0,
                            _dragOffset,
                            0,
                          ),
                          child: SafeArea(
                            top: false,
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onHorizontalDragStart: _onHorizontalDragStart,
                              onHorizontalDragUpdate: _onHorizontalDragUpdate,
                              onHorizontalDragEnd: (details) =>
                                  _onHorizontalDragEnd(
                                    details,
                                    track,
                                    theme,
                                    layout,
                                  ),
                              onHorizontalDragCancel: _onHorizontalDragCancel,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1200,
                                  ),
                                  child: PlayerScene(
                                    app: widget.app,
                                    layout: layout,
                                    track: track,
                                    lyrics: lyrics,
                                    onOpenLyrics: () =>
                                        _openLyrics(track, theme, layout),
                                    onOpenEditor: () =>
                                        _openEditor(track, theme, layout),
                                    onQuality: () => _showSongInfo(track),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
