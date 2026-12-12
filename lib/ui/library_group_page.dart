import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../data/library_catalog.dart';
import 'app_background.dart';
import 'cover_art.dart';
import 'cover_palette.dart';
import 'design_system/iconography.dart';
import 'design_system/miuix_adaptive.dart';
import 'library_browser.dart';
import 'route_player_bar.dart';

/// Shared detail route for album and artist navigation from any entry point.
/// The supplied SQL query remains the authority for membership and playback.
class LibraryGroupPage extends StatefulWidget {
  const LibraryGroupPage({
    super.key,
    required this.app,
    required this.query,
    required this.track,
    required this.album,
    required this.onAction,
    this.reason,
  });

  final SylphyApp app;
  final CatalogQuery query;
  final Track track;
  final bool album;
  final Future<void> Function(String, Track) onAction;
  final String? reason;

  @override
  State<LibraryGroupPage> createState() => _LibraryGroupPageState();
}

class _LibraryGroupPageState extends State<LibraryGroupPage> {
  Future<CoverPalette?>? _palette;
  Brightness? _brightness;

  String get _title {
    final title = widget.album ? widget.track.album : widget.track.artist;
    return title.trim().isEmpty
        ? (widget.album ? '未知专辑' : '未知艺术家')
        : title;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_brightness == brightness) return;
    _brightness = brightness;
    _palette = _loadPalette(brightness);
  }

  Future<CoverPalette?> _loadPalette(Brightness brightness) async {
    try {
      final file = await widget.app.artwork.load(
        widget.track, artist: !widget.album,
      );
      if (!mounted || file == null) return null;
      return coverColorScheme(
        file,
        brightness: brightness,
        isCurrent: () => mounted && _brightness == brightness,
      );
    } catch (_) {
      return null;
    }
  }

  Widget _header(
    BuildContext context,
    CatalogPage result,
    VoidCallback? play,
    VoidCallback? shuffle,
    VoidCallback? locate,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final artist = widget.track.albumArtist.trim().isNotEmpty
        ? widget.track.albumArtist
        : widget.track.artist;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 640;
          final side = math.min(
            wide ? 260.0 : (widget.album ? 340.0 : 220.0),
            wide ? constraints.maxWidth * .40 : constraints.maxWidth,
          );
          final artwork = CoverArt(
            app: widget.app,
            track: widget.track,
            artist: !widget.album,
            size: side,
            borderRadius: widget.album
                ? (SylphyMiuixStyle.enabled(context) ? 22 : 18)
                : side / 2,
          );
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.album ? '专辑' : '艺术家',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                [
                  if (widget.album && artist.trim().isNotEmpty) artist,
                  '${result.total} 首歌曲',
                ].join(' · '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (widget.reason != null) ...[
                const SizedBox(height: 10),
                Text(widget.reason!, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: play,
                    icon: const SylphyIcon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('播放'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: shuffle,
                    icon: const SylphyIcon(Icons.shuffle_rounded, size: 20),
                    label: const Text('随机播放'),
                  ),
                  IconButton.filledTonal(
                    tooltip: '定位当前播放歌曲',
                    onPressed: locate,
                    icon: const SylphyIcon(Icons.gps_fixed_rounded, size: 20),
                  ),
                ],
              ),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    artwork,
                    const SizedBox(width: 28),
                    Expanded(child: info),
                  ],
                )
              else ...[
                Center(child: artwork),
                const SizedBox(height: 20),
                info,
              ],
              const SizedBox(height: 22),
              Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: .55)),
              const SizedBox(height: 12),
              Text('歌曲', style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              )),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.app.appearance,
      builder: (context, _) => FutureBuilder<CoverPalette?>(
        future: _palette,
        builder: (context, snapshot) {
          final palette = snapshot.data;
          final appearance = widget.app.appearance;
          final ambient = !appearance.solidBackground &&
              appearance.backgroundFile == null && palette != null;
          final scheme = ambient ? palette!.applyTo(base.colorScheme) : base.colorScheme;
          final dark = base.brightness == Brightness.dark;
          return Theme(
            data: base.copyWith(colorScheme: scheme),
            child: Scaffold(
              backgroundColor: scheme.surface,
              appBar: AppBar(
                title: Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis),
                backgroundColor: ambient
                    ? Color.alphaBlend(scheme.primary.withValues(alpha: dark ? .22 : .14), scheme.surface)
                    : scheme.surface,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
              ),
              extendBody: true,
              bottomNavigationBar: RoutePlayerBar(app: widget.app),
              body: AppBackground(
                appearance: appearance,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (ambient)
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color.alphaBlend(scheme.primary.withValues(alpha: dark ? .22 : .14), scheme.surface),
                                Color.alphaBlend(scheme.tertiary.withValues(alpha: dark ? .15 : .08), scheme.surface),
                                scheme.surface,
                              ],
                              stops: const [0, .52, 1],
                            ),
                          ),
                        ),
                      ),
                    Builder(
                      builder: (context) => LibraryBrowser(
                        app: widget.app,
                        query: widget.query,
                        onAction: widget.onAction,
                        bottomPadding: 16,
                        bottomOverlayPadding: MediaQuery.paddingOf(context).bottom,
                        detailHeader: _header,
                        albumDetail: widget.album,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
