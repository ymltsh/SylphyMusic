import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/penpal_song_reference.dart';
import '../data/library_catalog.dart';

/// The offset of a mention trigger just typed at the cursor.
int? penpalSongTrigger(TextEditingValue value) {
  final cursor = value.selection.extentOffset;
  if (!value.selection.isCollapsed ||
      cursor < 1 ||
      cursor > value.text.length) {
    return null;
  }
  final character = value.text[cursor - 1];
  return character == '@' || character == '＠' ? cursor - 1 : null;
}

void consumePenpalSongTrigger(
  TextEditingController editor,
  TextEditingValue original,
  int? offset,
) {
  if (offset == null || editor.text != original.text) return;
  editor.value = TextEditingValue(
    text: original.text.replaceRange(offset, offset + 1, ''),
    selection: TextSelection.collapsed(offset: offset),
  );
}

Future<PenpalSongReference?> pickPenpalSong(
  BuildContext context,
  SylphyApp app,
  List<PenpalSongReference> selected,
) => showModalBottomSheet<PenpalSongReference>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: FractionallySizedBox(
      heightFactor: .88,
      child: SafeArea(
        top: false,
        child: _PenpalSongPicker(
          app: app,
          selected: {for (final song in selected) song.ref},
        ),
      ),
    ),
  ),
);

class _PenpalSongPicker extends StatefulWidget {
  const _PenpalSongPicker({required this.app, required this.selected});

  final SylphyApp app;
  final Set<TrackRef> selected;

  @override
  State<_PenpalSongPicker> createState() => _PenpalSongPickerState();
}

class _PenpalSongPickerState extends State<_PenpalSongPicker> {
  final _tracks = <Track>[];
  Timer? _debounce;
  String _query = '';
  int _generation = 0, _total = 0;
  bool _loading = false, _failed = false, _selecting = false;

  void _search(String text) {
    final query = text.trim();
    if (query == _query) return;
    _debounce?.cancel();
    final generation = ++_generation;
    setState(() {
      _query = query;
      _tracks.clear();
      _total = 0;
      _loading = query.isNotEmpty;
      _failed = false;
    });
    if (query.isNotEmpty) {
      _debounce = Timer(
        const Duration(milliseconds: 250),
        () => _load(generation),
      );
    }
  }

  Future<void> _load(int generation) async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await widget.app.catalog.page(
        CatalogQuery(search: _query),
        offset: _tracks.length,
        limit: 40,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _tracks.addAll(page.rows.map((row) => row.track));
        _total = page.total;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _select(Track track) async {
    if (_selecting || widget.selected.contains(track.ref)) return;
    FocusScope.of(context).unfocus();
    setState(() => _selecting = true);
    final song = await widget.app.referencePenpalSong(track);
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, song);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sources = {
      for (final source in widget.app.sources) source.id: source.name,
    };
    final footer = _failed || _tracks.length < _total;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            autofocus: true,
            readOnly: _selecting,
            onChanged: _search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: '引用歌曲',
              hintText: '搜索歌名、歌手或专辑',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        if (_selecting) const Text('正在读取歌词…'),
        if (_loading || _selecting) const LinearProgressIndicator(),
        Expanded(
          child: _tracks.isEmpty && !footer
              ? Center(
                  child: Text(
                    _query.isEmpty
                        ? '从你的音乐库选择歌曲'
                        : _loading
                        ? ''
                        : '没有找到歌曲',
                  ),
                )
              : ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: _tracks.length + (footer ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _tracks.length) {
                      return TextButton(
                        onPressed: _loading || _selecting
                            ? null
                            : () => _load(_generation),
                        child: Text(_failed ? '搜索失败，点击重试' : '加载更多'),
                      );
                    }
                    final track = _tracks[index];
                    final selected = widget.selected.contains(track.ref);
                    final subtitle = [
                      track.artist,
                      track.album,
                      sources[track.ref.sourceId] ?? '',
                    ].where((part) => part.isNotEmpty).join(' · ');
                    return ListTile(
                      enabled: !selected && !_selecting,
                      leading: const Icon(Icons.music_note_outlined),
                      title: Text(track.title.isEmpty ? '未命名歌曲' : track.title),
                      subtitle: subtitle.isEmpty ? null : Text(subtitle),
                      trailing: Icon(selected ? Icons.check : Icons.add),
                      onTap: () => _select(track),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class PenpalSongReferences extends StatelessWidget {
  const PenpalSongReferences({super.key, required this.songs, this.onRemove});

  final List<PenpalSongReference> songs;
  final ValueChanged<TrackRef>? onRemove;

  @override
  Widget build(BuildContext context) {
    if (songs.isEmpty) return const SizedBox.shrink();
    final chips = [
      for (final song in songs)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 250),
          child: InputChip(
            avatar: const Icon(Icons.music_note_outlined, size: 18),
            label: Text(song.label, overflow: TextOverflow.ellipsis),
            onPressed: () => _showSong(context, song),
            onDeleted: onRemove == null ? null : () => onRemove!(song.ref),
            deleteButtonTooltipMessage: '移除歌曲引用',
          ),
        ),
    ];
    if (onRemove == null) return Wrap(spacing: 6, children: chips);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(spacing: 6, children: chips),
    );
  }

  Future<void> _showSong(
    BuildContext context,
    PenpalSongReference song,
  ) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(song.title),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: SelectableText(
            [
              if (song.artist.isNotEmpty) song.artist,
              if (song.album.isNotEmpty) '专辑 ${song.album}',
              if (song.durationMs > 0)
                '时长 ${(song.durationMs ~/ 60000)}:${(song.durationMs ~/ 1000 % 60).toString().padLeft(2, '0')}',
              '',
              song.lyrics.isEmpty ? '暂无可用歌词' : song.lyrics,
            ].join('\n'),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    ),
  );
}
