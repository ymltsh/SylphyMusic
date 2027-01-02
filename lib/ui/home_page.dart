import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'design_system/iconography.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../data/library_catalog.dart';
import '../core/recommendation_models.dart';
import 'daily_mix_page.dart';
import 'recommendation_showcase.dart';
import 'recommendation_delivery.dart';
import 'cover_art.dart';
import 'library_group_page.dart';
import 'playing_song_tile.dart';
import 'now_playing.dart';
import 'plugin_tools_page.dart';
import 'wide_card_ratio.dart';
import 'design_system/adaptive_collapsing_chrome.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.app,
    required this.onLibrary,
    required this.emptyHome,
    required this.onSources,
    required this.onAction,
    this.bottomOverlayPadding = 0,
    this.drawBehindHeader = false,
  });
  final SylphyApp app;
  final Widget emptyHome;
  final double bottomOverlayPadding;
  final bool drawBehindHeader;
  final void Function(int) onLibrary;
  final VoidCallback onSources;
  final Future<void> Function(String, Track) onAction;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  late Future<CatalogPage> albums;
  late Future<DailyMix> dailyMix;
  final Map<String, String> _albumReasons = {};
  late int revision;
  int _albumRefreshEpoch = 0;
  int _lastLlmRevision = -1;
  Timer? _catalogRefreshDelay;

  void _llmSettingsChanged() {
    final updated = widget.app.apiSettings.llmRevision;
    if (!mounted || updated == _lastLlmRevision) return;
    _lastLlmRevision = updated;
    _catalogRefreshDelay?.cancel();
    ++_albumRefreshEpoch;
    setState(() {
      dailyMix = widget.app.recommendations.daily();
      albums = _albums();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    revision = widget.app.recommendationListenable.value;
    albums = _albums();
    dailyMix = widget.app.recommendations.daily();
    widget.app.recommendationListenable.addListener(_catalogChanged);
    _lastLlmRevision = widget.app.apiSettings.llmRevision;
    widget.app.apiSettings.addListener(_llmSettingsChanged);
  }

  Future<CatalogPage> _albums() async {
    final recommended = await widget.app.recommendations.albums();
    if (recommended.isNotEmpty) {
      _albumReasons
        ..clear()
        ..addEntries(
          recommended.map(
            (item) => MapEntry(
              '${item.representative.ref.sourceId}|${item.groupKey}',
              item.reason,
            ),
          ),
        );
      return CatalogPage([
        for (final item in recommended)
          CatalogRow({
            ...item.representative.toRow(),
            'catalog_key': item.groupKey,
            'catalog_count': item.trackCount,
            'catalog_sources': 1,
          }),
      ], recommended.length);
    }
    final named = await widget.app.catalog.page(
      const CatalogQuery(view: 1, namedAlbumsOnly: true),
      limit: 8,
    );
    if (named.rows.isNotEmpty) return named;
    return widget.app.catalog.page(const CatalogQuery(view: 1), limit: 8);
  }

  void _catalogChanged() {
    if (!mounted || revision == widget.app.recommendationListenable.value) return;
    revision = widget.app.recommendationListenable.value;
    final epoch = ++_albumRefreshEpoch;
    _catalogRefreshDelay?.cancel();
    _catalogRefreshDelay = Timer(const Duration(milliseconds: 350), () {
      _catalogRefreshDelay = null;
      unawaited(_refreshAlbums(epoch));
    });
  }

  Future<void> _refreshAlbums(int epoch) async {
    try {
      final app = widget.app;
      final results = await Future.wait<Object>([
        _albums(),
        app.recommendations.daily(),
      ]);
      if (!mounted ||
          epoch != _albumRefreshEpoch ||
          !identical(app, widget.app))
        return;
      final updated = results[0] as CatalogPage;
      final mix = results[1] as DailyMix;
      // Retain the visible cards while WebDAV tags are being written.
      setState(() {
        albums = SynchronousFuture(updated);
        dailyMix = SynchronousFuture(mix);
      });
    } catch (_) {
      // A failed background refresh must not replace the current cards.
    }
  }

  @override
  void didUpdateWidget(HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.app, widget.app)) {
      oldWidget.app.recommendationListenable.removeListener(_catalogChanged);
      oldWidget.app.apiSettings.removeListener(_llmSettingsChanged);
      _catalogRefreshDelay?.cancel();
      ++_albumRefreshEpoch;
      widget.app.recommendationListenable.addListener(_catalogChanged);
      widget.app.apiSettings.addListener(_llmSettingsChanged);
      _lastLlmRevision = widget.app.apiSettings.llmRevision;
      revision = widget.app.recommendationListenable.value;
      _albumReasons.clear();
      albums = _albums();
      dailyMix = widget.app.recommendations.daily();
    } else if (revision != widget.app.recommendationListenable.value) {
      _catalogChanged();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() => dailyMix = widget.app.recommendations.daily());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _catalogRefreshDelay?.cancel();
    ++_albumRefreshEpoch;
    widget.app.recommendationListenable.removeListener(_catalogChanged);
    widget.app.apiSettings.removeListener(_llmSettingsChanged);
    super.dispose();
  }

  bool _exploring = false;

  Future<void> _exploreLibrary() async {
    final app = widget.app;
    if (_exploring) return;
    if (app.sources.isEmpty) {
      widget.onSources();
      return;
    }
    setState(() => _exploring = true);
    try {
      final tracks = await app.catalog.queue(const CatalogQuery());
      if (!mounted) return;
      if (tracks.isEmpty) {
        widget.onLibrary(0);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('音乐库暂无可播放的歌曲')));
        return;
      }
      tracks.shuffle(Random());
      await app.playbackTarget.setQueue(tracks);
      if (mounted) widget.onLibrary(0);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('随机播放失败，请检查音乐来源')));
      }
    } finally {
      if (mounted) setState(() => _exploring = false);
    }
  }

  Widget _albumCard(CatalogRow row, double size, {bool fillHeight = false}) {
    final app = widget.app, track = row.track;
    final artist = track.albumArtist.isEmpty ? track.artist : track.albumArtist;
    final album = track.album.trim().isNotEmpty
        ? track.album
        : (artist.trim().isNotEmpty ? '未分类 · $artist' : '未知专辑');
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LibraryGroupPage(
            app: app,
            track: track,
            album: true,
            reason: _albumReasons['${track.ref.sourceId}|${row.key}'],
            query: CatalogQuery(
              view: 1,
              sourceId: track.ref.sourceId,
              sort: 'track_number',
            ).songsIn('album', row.key),
            onAction: widget.onAction,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverArt(app: app, track: track, size: size, borderRadius: 12),
          if (fillHeight) const Spacer(),
          const SizedBox(height: 6),
          Text(
            album,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            _albumReasons['${track.ref.sourceId}|${row.key}'] == null
                ? artist
                : '$artist · ${_albumReasons['${track.ref.sourceId}|${row.key}']}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The album query falls back to all tracks, including unnamed albums.
    // Reuse it when a configured source has not supplied any songs yet.
    return FutureBuilder<CatalogPage>(
      future: albums,
      builder: (context, snapshot) {
        if (snapshot.data?.total == 0 &&
            widget.app.playbackTarget.current == null) {
          return widget.emptyHome;
        }
        return _content(context);
      },
    );
  }

  Widget _content(BuildContext context) {
    final app = widget.app, scheme = Theme.of(context).colorScheme;
    final desktop = MediaQuery.sizeOf(context).width > 750;
    final current = app.playbackTarget.current;
    return LayoutBuilder(
      builder: (context, viewport) {
        final compact =
            useWideCardRatio(
              context,
              app.desktopPreferences.compactPageCards,
            ) &&
            viewport.maxWidth >= 620;
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final sectionWidth = (viewport.maxWidth - (desktop ? 48 : 40) - 14) / 2;
        // Short landscape windows set the height budget, independently of width.
        final minimumHeight = 164 + (textScale - 1).clamp(0.0, 3.0) * 110;
        final sectionHeight = (viewport.maxHeight * .48)
            .clamp(minimumHeight, max(220.0, minimumHeight))
            .toDouble();
        final coverBudget = max(64.0, sectionHeight - 56 * textScale);
        final albumColumns = ((sectionWidth + 12) / (coverBudget + 12))
            .ceil()
            .clamp(1, 8);
        final albumSize = min(
          coverBudget,
          (sectionWidth - (albumColumns - 1) * 12) / albumColumns,
        );
        final dailySection = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '每日精选',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => DailyMixPage(app: app)),
                  ),
                  child: const Text('查看全部'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: compact ? sectionHeight : null,
              child: RecommendationDeliveryBuilder(
                key: ValueKey((
                  app.recommendations,
                  app.apiSettings.activeCardId,
                )),
                future: dailyMix,
                service: app.recommendations,
                compact: true,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return SizedBox(
                      height: 104,
                      child: Center(
                        child: snapshot.hasError
                            ? const Text('每日精选暂时不可用')
                            : const CircularProgressIndicator(),
                      ),
                    );
                  }
                  final mix = snapshot.data!;
                  if (mix.items.isEmpty) {
                    return Card.filled(
                      child: ListTile(
                        title: const Text('浏览音乐库'),
                        trailing: const SylphyIcon(Icons.chevron_right),
                        onTap: () => widget.onLibrary(0),
                      ),
                    );
                  }
                  return RecommendationShowcase(
                    app: app,
                    mix: mix,
                    fillHeight: compact,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DailyMixPage(app: app)),
                    ),
                    onPlay: () => unawaited(
                      app.playbackTarget.setQueue(mix.refs).catchError((Object _) {}),
                    ),
                  );
                },
              ),
            ),
          ],
        );
        final albumSection = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '专辑精选',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: () => widget.onLibrary(1),
                  child: const Text('查看全部'),
                ),
              ],
            ),
            SizedBox(
              height: compact
                  ? 8
                  : desktop
                  ? 6
                  : 10,
            ),
            SizedBox(
              height: compact ? sectionHeight : null,
              child: FutureBuilder<CatalogPage>(
                future: albums,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('专辑加载失败，请刷新音乐库后重试。'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const SizedBox(
                      height: 170,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.data!.rows.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: Text('暂无专辑')),
                    );
                  }
                  final rows = snapshot.data!.rows;
                  if (!desktop && !compact) {
                    return SizedBox(
                      height: 208,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 16),
                        itemBuilder: (_, index) => SizedBox(
                          width: 144,
                          child: _albumCard(rows[index], 144),
                        ),
                      ),
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = compact
                          ? albumColumns
                          : (constraints.maxWidth / 152).floor().clamp(3, 8);
                      final size = compact
                          ? albumSize
                          : (constraints.maxWidth - (columns - 1) * 12) /
                                columns;
                      return SizedBox(
                        height: compact ? sectionHeight : size + 56,
                        child: Row(
                          crossAxisAlignment: compact
                              ? CrossAxisAlignment.stretch
                              : CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < columns; i++) ...[
                              if (i != 0) const SizedBox(width: 12),
                              Expanded(
                                child: i < rows.length
                                    ? _albumCard(
                                        rows[i],
                                        size,
                                        fillHeight: compact,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
        final welcomeCard = compact
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: [
                      scheme.primaryContainer,
                      scheme.secondaryContainer.withValues(alpha: .45),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '属于你的音乐时光',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            app.apiSettings.quote,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: _exploring ? null : _exploreLibrary,
                      icon: _exploring
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : SylphyIcon(
                              app.sources.isEmpty
                                  ? Icons.add_link
                                  : Icons.play_arrow_rounded,
                            ),
                      label: Text(app.sources.isEmpty ? '连接音乐库' : '探索音乐库'),
                    ),
                  ],
                ),
              )
            : Container(
                padding: EdgeInsets.all(
                  compact
                      ? 14
                      : desktop
                      ? 18
                      : 24,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    compact
                        ? 18
                        : desktop
                        ? 20
                        : 28,
                  ),
                  gradient: LinearGradient(
                    colors: [
                      scheme.primaryContainer,
                      scheme.secondaryContainer.withValues(alpha: .45),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '属于你的音乐时光',
                            style:
                                (desktop
                                        ? Theme.of(context).textTheme.titleLarge
                                        : Theme.of(context)
                                              .textTheme
                                              .headlineSmall)
                                    ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: desktop ? 6 : 10),
                          Text(
                            app.apiSettings.quote,
                            maxLines: desktop ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(
                            height: compact
                                ? 8
                                : desktop
                                ? 12
                                : 20,
                          ),
                          FilledButton.icon(
                            onPressed: _exploring ? null : _exploreLibrary,
                            icon: _exploring
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : SylphyIcon(
                                    app.sources.isEmpty
                                        ? Icons.add_link
                                        : Icons.play_arrow_rounded,
                                  ),
                            label: Text(
                              app.sources.isEmpty ? '连接音乐库' : '探索音乐库',
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!compact && MediaQuery.sizeOf(context).width > 460)
                      Padding(
                        padding: const EdgeInsets.only(left: 24),
                        child: SylphyIcon(
                          Icons.air_rounded,
                          size: desktop ? 56 : 80,
                          color: scheme.primary.withValues(alpha: .5),
                        ),
                      ),
                  ],
                ),
              );
        final headerPadding = widget.drawBehindHeader
            ? MediaQuery.paddingOf(context).top
            : 0.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            desktop ? 24 : 20,
            headerPadding + (desktop ? 8 : 12),
            desktop ? 24 : 20,
            (desktop ? 24 : 110) + widget.bottomOverlayPadding,
          ),
          children: [
            welcomeCard,
            SizedBox(
              height: compact
                  ? 12
                  : desktop
                  ? 16
                  : 24,
            ),
            if (compact)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: dailySection),
                  const SizedBox(width: 14),
                  Expanded(child: albumSection),
                ],
              )
            else ...[
              dailySection,
              SizedBox(height: desktop ? 16 : 24),
              albumSection,
            ],
            HomePluginContent(app: app),
            // The desktop footer already shows the current track and its controls.
            if (!desktop && current != null) ...[
              const SizedBox(height: 24),
              Text('继续播放', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Card.filled(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CoverArt(app: app, track: current, size: 56),
                  title: Text(
                    current.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(current.artist),
                  trailing: const SylphyIcon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NowPlayingPage(app: app)),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class HomePluginContent extends StatelessWidget {
  const HomePluginContent({super.key, required this.app});
  final SylphyApp app;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListenableBuilder(
        listenable: app.plugins,
        builder: (context, _) {
          final actions = app.plugins.contributedActions('home.actions');
          if (actions.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Card.filled(
              child: Column(
                children: [
                  for (final action in actions)
                    ListTile(
                      title: Text(action.label),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        try {
                          await app.plugins.runContribution(
                            'home.actions',
                            action.token,
                          );
                        } catch (_) {
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('操作失败，请重试。')),
                            );
                        }
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
      PluginHomeCards(service: app.plugins),
      PluginNavigationMenu(service: app.plugins, expanded: true),
    ],
  );
}

class ListeningHistoryPage extends StatefulWidget {
  const ListeningHistoryPage({super.key, required this.app});
  final SylphyApp app;
  @override
  State<ListeningHistoryPage> createState() => _ListeningHistoryPageState();
}

class _ListeningHistoryPageState extends State<ListeningHistoryPage> {
  late Future<List<Track>> tracks = widget.app.history.tracks();
  void _changed() {
    if (mounted) setState(() => tracks = widget.app.history.tracks());
  }

  @override
  void initState() {
    super.initState();
    widget.app.history.addListener(_changed);
    widget.app.addListener(_changed);
  }

  @override
  void dispose() {
    widget.app.history.removeListener(_changed);
    widget.app.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Track>>(
    future: tracks,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Center(child: Text('播放记录加载失败，请稍后重试'));
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final items = snapshot.data!;
      if (items.isEmpty) return const Center(child: Text('还没有播放记录，去音乐库听听吧。'));
      return ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final track = items[index];
          return PlayingSongTile(
            app: widget.app,
            track: track,
            title: track.title,
            subtitle: track.artist,
            onTap: () async {
              try {
                await widget.app.playbackTarget.setQueue(
                  items.map((t) => t.ref).toList(),
                  start: index,
                );
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('播放失败，请检查来源状态')));
                }
              }
            },
          );
        },
      );
    },
  );
}
