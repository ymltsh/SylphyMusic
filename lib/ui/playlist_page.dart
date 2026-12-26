import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';
import 'design_system/glass_surface.dart';

import 'design_system/iconography.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import 'batch_selection.dart';
import 'cover_art.dart';
import 'playing_song_tile.dart';
import 'route_player_bar.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'design_system/miuix_adaptive.dart';

/// Cover-first playlist card used by the playlist grid.
class PlaylistGridCard extends StatefulWidget {
  const PlaylistGridCard({
    super.key,
    required this.app,
    required this.playlist,
    required this.sourceName,
    required this.onOpen,
    required this.onAction,
  });

  final SylphyApp app;
  final PlaylistModel playlist;
  final String sourceName;
  final VoidCallback onOpen;
  final ValueChanged<String> onAction;

  @override
  State<PlaylistGridCard> createState() => _PlaylistGridCardState();
}

class _PlaylistGridCardState extends State<PlaylistGridCard> {
  late Future<_PlaylistPreview> preview = _loadPreview();

  Future<_PlaylistPreview> _loadPreview() async {
    final info = await widget.app.db.playlistPreview(widget.playlist.id);
    final cover = info.firstKey == null
        ? null
        : await widget.app.db.track(TrackRef.parse(info.firstKey!));
    return _PlaylistPreview(count: info.count, cover: cover);
  }

  @override
  void initState() {
    super.initState();
    widget.app.playlistDataListenable.addListener(_refresh);
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      preview = _loadPreview();
    });
  }

  @override
  void didUpdateWidget(covariant PlaylistGridCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app != widget.app) {
      oldWidget.app.playlistDataListenable.removeListener(_refresh);
      widget.app.playlistDataListenable.addListener(_refresh);
    }
    if (oldWidget.playlist.id != widget.playlist.id ||
        oldWidget.app != widget.app) {
      preview = _loadPreview();
    }
  }

  @override
  void dispose() {
    widget.app.playlistDataListenable.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_PlaylistPreview>(
    future: preview,
    builder: (context, snapshot) {
      final data = snapshot.data;
      final scheme = Theme.of(context).colorScheme;
      final count = snapshot.hasError
          ? '读取失败'
          : data == null
          ? '正在读取…'
          : '${data.count} 首';
      final subtitle = widget.playlist.kind == PlaylistKind.cloud
          ? '$count · ${widget.sourceName}\n${_syncStatusLabel(widget.playlist.status)}'
                '${widget.playlist.message.isEmpty ? '' : ' · ${widget.playlist.message}'}'
          : count;

      return Material(
        color: Colors.transparent,
        child: SylphyAdaptivePressable(
          cornerRadius: 14,
          onTap: widget.onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (context, constraints) => ClipPath(
                    clipper: ShapeBorderClipper(
                      shape: SylphyMiuixStyle.cardShape(
                        context,
                        cornerRadius: 12,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (data != null && data.cover != null)
                          CoverArt(
                            app: widget.app,
                            track: data.cover!,
                            size: constraints.maxWidth,
                            borderRadius: 0,
                          )
                        else
                          ColoredBox(
                            color: scheme.surfaceContainerHigh,
                            child: Center(
                              child: SylphyIcon(
                                _playlistIcon(widget.playlist.kind),
                                size: constraints.maxWidth * .34,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Material(
                            color: Colors.transparent,
                            child: SylphyPopupMenuButton<String>(
                              tooltip: '歌单操作',
                              onSelected: widget.onAction,
                              padding: EdgeInsets.zero,
                              icon: const SylphyIcon(
                                Icons.more_vert,
                                size: 21,
                                color: Colors.white,
                                shadows: [
                                  Shadow(color: Colors.black87, blurRadius: 4),
                                ],
                              ),
                              itemBuilder: (context) => playlistMenuItems(
                                widget.app,
                                widget.playlist,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  widget.playlist.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.3),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PlaylistPreview {
  const _PlaylistPreview({required this.count, required this.cover});

  final int count;
  final Track? cover;
}

/// Loads the first track's artwork for a playlist Cover Flow item.
class PlaylistCoverFlowArt extends StatefulWidget {
  const PlaylistCoverFlowArt({
    super.key,
    required this.app,
    required this.playlist,
    required this.size,
  });

  final SylphyApp app;
  final PlaylistModel playlist;
  final double size;

  @override
  State<PlaylistCoverFlowArt> createState() => _PlaylistCoverFlowArtState();
}

class _PlaylistCoverFlowArtState extends State<PlaylistCoverFlowArt> {
  late Future<Track?> cover = _loadCover();

  Future<Track?> _loadCover() async {
    final info = await widget.app.db.playlistPreview(widget.playlist.id);
    if (info.firstKey == null) return null;
    return widget.app.db.track(TrackRef.parse(info.firstKey!));
  }

  @override
  void initState() {
    super.initState();
    widget.app.playlistDataListenable.addListener(_refresh);
  }

  void _refresh() {
    if (!mounted) return;
    setState(() => cover = _loadCover());
  }

  @override
  void didUpdateWidget(covariant PlaylistCoverFlowArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app != widget.app) {
      oldWidget.app.playlistDataListenable.removeListener(_refresh);
      widget.app.playlistDataListenable.addListener(_refresh);
    }
    if (oldWidget.app != widget.app ||
        oldWidget.playlist.id != widget.playlist.id) {
      cover = _loadCover();
    }
  }

  @override
  void dispose() {
    widget.app.playlistDataListenable.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Track?>(
    future: cover,
    builder: (context, snapshot) {
      final track = snapshot.data;
      final scheme = Theme.of(context).colorScheme;
      return SizedBox.square(
        dimension: widget.size,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: track == null
              ? ColoredBox(
                  color: scheme.surfaceContainerHigh,
                  child: Center(
                    child: SylphyIcon(
                      _playlistIcon(widget.playlist.kind),
                      size: widget.size * .34,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : CoverArt(
                  app: widget.app,
                  track: track,
                  size: widget.size,
                  borderRadius: 0,
                ),
        ),
      );
    },
  );
}

IconData _playlistIcon(PlaylistKind kind) => switch (kind) {
  PlaylistKind.favorites => Icons.favorite_outline_rounded,
  PlaylistKind.local => Icons.queue_music_rounded,
  PlaylistKind.cloud => Icons.cloud_outlined,
};

String _syncStatusLabel(SyncStatus status) => switch (status) {
  SyncStatus.synced => '已同步',
  SyncStatus.pending => '等待同步',
  SyncStatus.syncing => '正在同步',
  SyncStatus.conflict => '存在冲突',
  SyncStatus.failed => '同步失败',
  SyncStatus.readonly => '只读',
};

bool playlistCanEdit(SylphyApp app, PlaylistModel playlist) {
  if (playlist.kind == PlaylistKind.favorites && playlist.sourceId != null) {
    return false;
  }
  if (playlist.kind != PlaylistKind.cloud) return true;
  final source = app.sources
      .where((s) => s.id == playlist.sourceId)
      .firstOrNull;
  return source != null &&
      source.kind.cloudPlaylistWritable &&
      playlist.status != SyncStatus.readonly &&
      playlist.status != SyncStatus.syncing;
}

const _cachePlaylistMenuItem = PopupMenuItem<String>(
  value: 'cache',
  child: Text('缓存歌单'),
);

List<PopupMenuEntry<String>> playlistMenuItems(
  SylphyApp app,
  PlaylistModel playlist,
) {
  final cloud = playlist.kind == PlaylistKind.cloud;
  final editable = playlistCanEdit(app, playlist);
  final source = app.sources
      .where((s) => s.id == playlist.sourceId)
      .firstOrNull;
  final online = source != null && source.enabled;
  return [
    const PopupMenuItem(value: 'enqueue', child: Text('添加到播放队列')),
    _cachePlaylistMenuItem,
    const PopupMenuItem(value: 'export_json', child: Text('导出歌单（JSON）')),
    if (playlist.kind != PlaylistKind.favorites && editable)
      const PopupMenuItem(value: 'rename', child: Text('重命名歌单')),
    if (playlist.kind != PlaylistKind.local)
      const PopupMenuItem(value: 'copy_local', child: Text('复制为本地歌单')),
    if (!cloud &&
        app.sources.any((s) => s.enabled && s.kind.cloudPlaylistWritable))
      const PopupMenuItem(value: 'copy_cloud', child: Text('复制为云端歌单')),
    if (cloud && online && playlist.status != SyncStatus.syncing)
      const PopupMenuItem(value: 'sync', child: Text('同步此云歌单')),
    if (cloud && editable && playlist.status == SyncStatus.conflict)
      const PopupMenuItem(value: 'resolve', child: Text('解决同步冲突')),
    if (playlist.kind != PlaylistKind.favorites)
      PopupMenuItem(value: 'remove', child: Text(cloud ? '从本设备移除' : '删除本地歌单')),
    if (cloud && editable && online)
      const PopupMenuItem(value: 'delete_remote', child: Text('从服务器删除（在线）')),
    for(final action in app.plugins.contributedActions('playlist.context'))
      PopupMenuItem(value:action.token,child:Text(action.label)),
  ];
}

typedef _PlaylistTracks = ({List<Track> tracks, List<String> entryIds});

class PlaylistPage extends StatefulWidget {
  const PlaylistPage({
    super.key,
    required this.app,
    required this.id,
    required this.buildTracks,
    required this.onCache,
    this.buildEntryTracks,
    this.onAction,
  });

  final SylphyApp app;
  final String id;
  final Widget Function(List<Track>) buildTracks;
  final Widget Function(List<Track>, List<String>, BatchSelection, double)?
  buildEntryTracks;
  final ValueChanged<String>? onAction;
  final VoidCallback onCache;

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  late Future<_PlaylistTracks> tracks = _load();
  bool starting = false;
  final BatchSelection _selection = BatchSelection();
  final _scrollView = GlobalKey<NestedScrollViewState>();

  void _selectionChanged() {
    if (mounted) setState(() {});
  }

  Future<_PlaylistTracks> _load() async {
    final entries = await widget.app.db.playlistTrackSnapshot(widget.id);
    final items = <Track>[];
    for (final entry in entries) {
      items.add(
        entry.track ??
            Track(
              ref: entry.ref,
              title: '不可用歌曲',
              artist: '来源已移除',
              album: '',
              missing: true,
            ),
      );
    }
    return (tracks: items, entryIds: entries.map((e) => e.id).toList());
  }

  @override
  void initState() {
    super.initState();
    widget.app.playlistDataListenable.addListener(_refresh);
    _selection.addListener(_selectionChanged);
  }

  @override
  void didUpdateWidget(covariant PlaylistPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app != widget.app) {
      oldWidget.app.playlistDataListenable.removeListener(_refresh);
      widget.app.playlistDataListenable.addListener(_refresh);
    }
    if (oldWidget.id != widget.id || oldWidget.app != widget.app) {
      tracks = _load();
    }
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      tracks = _load();
    });
  }

  @override
  void dispose() {
    widget.app.playlistDataListenable.removeListener(_refresh);
    _selection.removeListener(_selectionChanged);
    _selection.dispose();
    super.dispose();
  }

  double _rowExtent(BuildContext context) =>
      76 * max(1.0, MediaQuery.textScalerOf(context).scale(20) / 20);

  Future<void> _searchPlaylist(PlaylistModel playlist) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _PlaylistSearchPage(
          app: widget.app,
          playlistId: playlist.id,
          name: playlist.name,
          items: tracks,
          reload: _load,
        ),
      ),
    );
  }

  Future<void> _locateCurrentTrack() async {
    final app = widget.app;
    final playlistId = widget.id;
    if (app.playbackTarget.currentRef == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('当前没有播放歌曲')));
      return;
    }
    try {
      final pending = tracks;
      final items = (await pending).tracks;
      if (mounted && _scrollView.currentState == null && items.isNotEmpty) {
        // The menu can be used while the song list is still loading.
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted ||
          widget.app != app ||
          widget.id != playlistId ||
          !identical(pending, tracks) ||
          _selection.active) {
        return;
      }
      final ref = app.playbackTarget.currentRef;
      if (ref == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('当前没有播放歌曲')));
        return;
      }
      var index = items.indexWhere((track) => track.ref == ref);
      if (index < 0) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('当前播放的歌曲不在这个歌单里')));
        return;
      }
      final queue = app.playbackTarget.snapshot;
      // When playing this exact playlist order, prefer the active occurrence.
      // Otherwise find by track identity, never by the unrelated queue index.
      if (queue.index != index &&
          queue.tracks.length == items.length &&
          queue.index >= 0 &&
          queue.index < items.length &&
          items[queue.index].ref == ref) {
        var sameOrder = true;
        for (var i = 0; i < items.length; i++) {
          if (queue.tracks[i] != items[i].ref.key) {
            sameOrder = false;
            break;
          }
        }
        if (sameOrder) index = queue.index;
      }

      final controller = _scrollView.currentState?.innerController;
      if (controller == null || !controller.hasClients) return;
      final position = controller.position;
      if (!position.hasContentDimensions) return;
      final extent = _rowExtent(context);
      final offset =
          (index * extent - (position.viewportDimension - extent) / 2)
              .clamp(0.0, position.maxScrollExtent)
              .toDouble();
      // Avoid building intermediate rows and loading their covers on long jumps.
      if (MediaQuery.disableAnimationsOf(context) ||
          (offset - position.pixels).abs() > position.viewportDimension * 3) {
        controller.jumpTo(offset);
      } else {
        await controller.animateTo(
          offset,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法定位歌曲，请重试')));
      }
    }
  }

  Future<void> _startPlayback(List<Track> items, {bool shuffle = false}) async {
    if (starting || items.isEmpty) return;
    setState(() => starting = true);
    try {
      await widget.app.playbackTarget.setPlaybackMode(
        shuffle ? PlaybackMode.shuffle : PlaybackMode.listLoop,
      );
      await widget.app.playbackTarget.setQueue(
        items.map((track) => track.ref).toList(),
        start: shuffle ? Random().nextInt(items.length) : 0,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法开始播放，请重试')));
      }
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  Widget _cover(List<Track> items, double size) {
    final scheme = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: scheme.surfaceContainerHigh,
          child: Center(
            child: SylphyIcon(
              Icons.queue_music_rounded,
              size: size * .34,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return CoverArt(
      app: widget.app,
      track: items.first,
      size: size,
      borderRadius: 12,
    );
  }

  Future<void> _batchSelected(
    List<Track> items,
    List<String> entryIds,
    PlaylistModel playlist,
  ) async {
    final selected = _selection;
    final success = await showBatchTrackActions(
      context,
      widget.app,
      count: selected.count,
      resolve: () async => [
        for (var i = 0; i < items.length; i++)
          if (selected.contains(entryIds[i]) && !items[i].missing) items[i].ref,
      ],
      removalPlaylistId: playlistCanEdit(widget.app, playlist)
          ? playlist.id
          : null,
      resolveRemovalEntries: playlistCanEdit(widget.app, playlist)
          ? () async => {
              for (final id in entryIds)
                if (selected.contains(id)) id,
            }
          : null,
    );
    if (success) selected.clear();
  }

  @override
  Widget build(BuildContext context) {
    final playlist = widget.app.playlists
        .where((item) => item.id == widget.id)
        .firstOrNull;
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_selection.active,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _selection.clear();
      },
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: sylphyGradientAppBar(
          contentBehind: true,
          leading: _selection.active
              ? IconButton(
                  tooltip: '退出多选',
                  icon: const SylphyIcon(Icons.close),
                  onPressed: _selection.clear,
                )
              : null,
          title: Text(_selection.active ? '已选 ${_selection.count} 首' : '歌单详情'),
          actions: [
            if (!_selection.active && playlist != null)
              SylphyPopupMenuButton<String>(
                tooltip: '歌单操作',
                icon: const SylphyNavigationGlyph(Icons.more_horiz_rounded),
                onSelected: (action) {
                  if (action == 'search_playlist') {
                    unawaited(_searchPlaylist(playlist));
                  } else if (action == 'locate_current') {
                    _locateCurrentTrack();
                  } else if (action == 'cache') {
                    widget.onCache();
                  } else {
                    widget.onAction?.call(action);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'search_playlist',
                    child: Text('歌单内搜索'),
                  ),
                  if (widget.buildEntryTracks != null)
                    const PopupMenuItem(
                      value: 'locate_current',
                      child: Text('定位当前播放'),
                    ),
                  if (widget.onAction != null)
                    ...playlistMenuItems(widget.app, playlist)
                  else
                    _cachePlaylistMenuItem,
                ],
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: FutureBuilder<_PlaylistTracks>(
            future: tracks,
            builder: (context, snapshot) {
              if (playlist == null) return const Center(child: Text('歌单已移除'));
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: _refresh,
                    child: const Text('读取歌单失败，点击重试'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!.tracks;
              final headerInset = MediaQuery.paddingOf(context).top;
              return NestedScrollView(
                key: _scrollView,
                headerSliverBuilder: (context, innerScrolled) => [
                  SliverToBoxAdapter(child: SizedBox(height: headerInset)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final coverSize = (constraints.maxWidth * .42).clamp(
                            100.0,
                            220.0,
                          );
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox.square(
                                dimension: coverSize,
                                child: _cover(items, coverSize),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Tooltip(
                                      message: playlist.name,
                                      child: Text(
                                        playlist.name,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${items.length} 首歌曲${playlist.kind == PlaylistKind.cloud ? ' · 云端' : ''}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                    if (playlist.kind == PlaylistKind.cloud)
                                      Text(
                                        '${_syncStatusLabel(playlist.status)}${playlist.message.isEmpty ? '' : ' · ${playlist.message}'}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    const SizedBox(height: 16),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        IconButton.filledTonal(
                                          tooltip: '随机播放歌单',
                                          onPressed: items.isEmpty || starting
                                              ? null
                                              : () => _startPlayback(
                                                  items,
                                                  shuffle: true,
                                                ),
                                          icon: const SylphyIcon(
                                            Icons.shuffle_rounded,
                                          ),
                                        ),
                                        FilledButton.icon(
                                          key: const ValueKey('playlist-play'),
                                          onPressed: items.isEmpty || starting
                                              ? null
                                              : () => _startPlayback(items),
                                          icon: const SylphyIcon(
                                            Icons.play_arrow_rounded,
                                          ),
                                          label: const Text('播放'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Row(
                        children: [
                          Text(
                            '歌曲',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          if (_selection.active) ...[
                            TextButton(
                              onPressed: _selection.all
                                  ? _selection.deselectAll
                                  : () => _selection.selectAll(items.length),
                              child: Text(_selection.all ? '取消全选' : '全选'),
                            ),
                            IconButton(
                              key: const ValueKey('playlist-batch-more'),
                              tooltip: '多选的更多操作',
                              icon: const SylphyIcon(Icons.more_vert),
                              onPressed:
                                  _selection.count == 0 || playlist == null
                                  ? null
                                  : () => _batchSelected(
                                      items,
                                      snapshot.data!.entryIds,
                                      playlist,
                                    ),
                            ),
                          ] else
                            Text(
                              '${items.length} 首',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                // The outer slivers already reserve the app bar inset.
                // Do not let the inner ListView auto-pad it a second time.
                // Keep the bottom inset for the route player bar.
                body: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: items.isEmpty
                      ? const Center(child: Text('这个歌单暂无歌曲'))
                      : widget.buildEntryTracks?.call(
                              items,
                              snapshot.data!.entryIds,
                              _selection,
                              _rowExtent(context),
                            ) ??
                            widget.buildTracks(items),
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: RoutePlayerBar(
          app: widget.app,
          showWhenIdle: true,
        ),
      ),
    );
  }
}

/// A separate route keeps the parent playlist's scroll position and batch
/// actions untouched. Typing only filters the playlist data already loaded.
class _PlaylistSearchPage extends StatefulWidget {
  const _PlaylistSearchPage({
    required this.app,
    required this.playlistId,
    required this.name,
    required this.items,
    required this.reload,
  });

  final SylphyApp app;
  final String playlistId, name;
  final Future<_PlaylistTracks> items;
  final Future<_PlaylistTracks> Function() reload;

  @override
  State<_PlaylistSearchPage> createState() => _PlaylistSearchPageState();
}

class _PlaylistSearchPageState extends State<_PlaylistSearchPage> {
  final _input = TextEditingController();
  late Future<_PlaylistTracks> _items = widget.items;
  static final _spaces = RegExp(r'\s+');
  Timer? _debounce;
  String _query = '';
  String? _matchedQuery;
  List<Track>? _matchedTracks;
  List<int> _matchingRows = const [];
  bool _starting = false;

  void _search(String value, {bool immediate = false}) {
    _debounce?.cancel();
    final query = value.trim().toLowerCase();
    void apply() {
      if (mounted && query != _query) setState(() => _query = query);
    }

    if (query.isEmpty || immediate) {
      apply();
    } else {
      _debounce = Timer(const Duration(milliseconds: 150), apply);
    }
  }

  Future<void> _play(String entryId) async {
    if (_starting) return;
    _starting = true;
    FocusScope.of(context).unfocus();
    try {
      // Re-read ordered IDs once on playback in case sync/reordering changed
      // the playlist while searching. Track IDs alone cannot identify repeats.
      final entries = await widget.app.db.playlistEntries(widget.playlistId);
      if (!mounted) return;
      final start = entries.indexWhere((entry) => entry.id == entryId);
      if (start < 0) {
        setState(() => _items = widget.reload());
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('这首歌已不在歌单里')));
        return;
      }
      await widget.app.playbackTarget.setQueue([
        for (final entry in entries) TrackRef.parse(entry.key),
      ], start: start);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法开始播放，请重试')));
      }
    } finally {
      _starting = false;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  bool _matches(Track track, List<String> terms) {
    final text =
        '${track.title}\n${track.artist}\n${track.album}\n${track.albumArtist}'
            .toLowerCase();
    return terms.every(text.contains);
  }

  Widget _results(_PlaylistTracks items) {
    if (items.tracks.isEmpty) {
      return const Center(child: Text('这个歌单暂无歌曲'));
    }
    if (_query.isEmpty) {
      return const Center(child: Text('可按歌名、艺术家或专辑搜索'));
    }
    if (!identical(_matchedTracks, items.tracks) || _matchedQuery != _query) {
      final terms = _query.split(_spaces);
      _matchingRows = [
        for (var i = 0; i < items.tracks.length; i++)
          if (_matches(items.tracks[i], terms)) i,
      ];
      _matchedTracks = items.tracks;
      _matchedQuery = _query;
    }
    final matches = _matchingRows;
    if (matches.isEmpty) {
      return const Center(child: Text('歌单里没有匹配的歌曲'));
    }
    final sourceNames = {
      for (final source in widget.app.sources) source.id: source.name,
    };
    return ListView.builder(
      key: ValueKey(_query),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: matches.length,
      itemBuilder: (_, resultIndex) {
        final index = matches[resultIndex];
        final track = items.tracks[index];
        final id = items.entryIds[index];
        return PlayingSongTile(
          key: ValueKey(id),
          app: widget.app,
          track: track,
          title: track.title,
          subtitle: [
            track.artist,
            track.album,
            sourceNames[track.ref.sourceId] ?? '',
          ].where((part) => part.isNotEmpty).join(' · '),
          onTap: track.missing ? null : () => unawaited(_play(id)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: sylphyGradientAppBar(
      title: TextField(
        controller: _input,
        autofocus: true,
        textInputAction: TextInputAction.search,
        decoration: SylphyMiuixStyle.searchDecoration(
          context,
          hintText: '歌单内搜索',
          suffixIcon: IconButton(
            tooltip: '清空搜索',
            icon: const SylphyIcon(Icons.close_rounded, size: 20),
            onPressed: () {
              _input.clear();
              _search('');
            },
          ),
        ),
        onChanged: _search,
        onSubmitted: (value) {
          _search(value, immediate: true);
          FocusScope.of(context).unfocus();
        },
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              widget.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          Expanded(
            child: FutureBuilder<_PlaylistTracks>(
              future: _items,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(() => _items = widget.reload()),
                      child: const Text('读取歌单失败，点击重试'),
                    ),
                  );
                }
                final items = snapshot.data;
                if (items == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _results(items);
              },
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom == 0
        ? RoutePlayerBar(app: widget.app)
        : null,
  );
}
