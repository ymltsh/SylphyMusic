import 'dart:async';

import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';

import 'design_system/iconography.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../data/library_catalog.dart';
import '../plugins/plugin_extension_points.dart';
import 'playing_song_tile.dart';
import 'capsule_toggle.dart';
import 'library_browser.dart';
import 'route_player_bar.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'design_system/miuix_adaptive.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.app,
    required this.onAction,
    this.initialSource,
  });
  final SylphyApp app;
  final Future<void> Function(String, Track) onAction;
  final String? initialSource;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final input = TextEditingController();
  Timer? debounce;
  String query = '';
  String? source;
  int view = 0;
  bool pluginSearch = false;
  @override
  void initState() {
    super.initState();
    source = widget.initialSource;
  }

  @override
  void dispose() {
    debounce?.cancel();
    _remember(input.text);
    input.dispose();
    super.dispose();
  }

  void _search(String value) {
    debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() => query = '');
      return;
    }
    debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => query = value.trim());
    });
  }

  void _remember(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    unawaited(
      widget.app.searchHistory.remember(trimmed).catchError((Object _) {
        if (mounted) _historyError();
      }),
    );
  }

  void _historyError() {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('搜索历史保存失败，请重试')));
  }

  Future<void> _editHistory(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) _historyError();
    }
  }

  void _submit(String value) {
    debounce?.cancel();
    final trimmed = value.trim();
    input.value = TextEditingValue(
      text: trimmed,
      selection: TextSelection.collapsed(offset: trimmed.length),
    );
    setState(() => query = trimmed);
    _remember(trimmed);
    FocusScope.of(context).unfocus();
  }

  Widget _history() => ListenableBuilder(
    listenable: widget.app.searchHistory,
    builder: (context, _) {
      final entries = widget.app.searchHistory.entries;
      if (entries.isEmpty) {
        return const Center(child: Text('输入关键词，搜索你的音乐库'));
      }
      return ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          96 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '搜索历史',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              TextButton(
                onPressed: () => _editHistory(widget.app.searchHistory.clear),
                child: const Text('清空历史'),
              ),
            ],
          ),
          for (final entry in entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const SylphyIcon(Icons.history, size: 22),
              title: Text(entry, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => _submit(entry),
              trailing: IconButton(
                tooltip: '删除这条历史',
                icon: const SylphyIcon(Icons.close, size: 20),
                onPressed: () =>
                    _editHistory(() => widget.app.searchHistory.remove(entry)),
              ),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    bottomNavigationBar: RoutePlayerBar(app: widget.app),
    appBar: sylphyGradientAppBar(
      title: TextField(
        controller: input,
        autofocus: true,
        textInputAction: TextInputAction.search,
        decoration: SylphyMiuixStyle.searchDecoration(
          context,
          hintText: '搜索歌曲、专辑、艺术家',
          suffixIcon: IconButton(
            tooltip: '清空搜索',
            icon: const SylphyIcon(Icons.close, size: 20),
            onPressed: () {
              _remember(input.text);
              input.clear();
              _search('');
            },
          ),
        ),
        onChanged: _search,
        onSubmitted: _submit,
      ),
      actions: [
        IconButton(
          tooltip: '搜索历史',
          icon: const SylphyIcon(Icons.history_rounded, size: 22),
          onPressed: () {
            _remember(input.text);
            _submit('');
          },
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: CapsuleToggle<int>(
                  keyPrefix: 'search-filter',
                  selected: view,
                  onChanged: (value) => setState(() => view = value),
                  options: const [
                    CapsuleOption(
                      value: 0,
                      label: '歌曲',
                      icon: Icons.music_note_outlined,
                    ),
                    CapsuleOption(
                      value: 1,
                      label: '专辑',
                      icon: Icons.album_outlined,
                    ),
                    CapsuleOption(
                      value: 2,
                      label: '艺术家',
                      icon: Icons.person_outline,
                    ),
                  ],
                ),
              ),
              SylphyPopupMenuButton<String>(
                tooltip: '搜索来源',
                icon: const SylphyIcon(Icons.filter_list),
                onSelected: (v) =>
                    setState(() => source = v == 'all' ? null : v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'all', child: Text('全部来源')),
                  ...widget.app.sources.map(
                    (s) => PopupMenuItem(value: s.id, child: Text(s.name)),
                  ),
                ],
              ),
            ],
          ),
        ),
        ListenableBuilder(listenable:widget.app.plugins.extensionRevision,builder:(context,_){
          if(query.isEmpty || view!=0 || !widget.app.plugins.hasActiveExtension(PluginExtensionPoint.searchResults))return const SizedBox.shrink();
          return Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
            TextButton(onPressed:()=>setState(()=>pluginSearch=false),child:Text(pluginSearch?'本地搜索':'✓ 本地搜索')),
            TextButton(onPressed:()=>setState(()=>pluginSearch=true),child:Text(pluginSearch?'✓ 插件搜索':'插件搜索')),
          ]));
        }),
        Expanded(
          child: query.isEmpty
              ? _history()
              : ListenableBuilder(listenable:widget.app.plugins.extensionRevision,builder:(context,_) {
                  if(pluginSearch && view==0 && widget.app.plugins.hasActiveExtension(PluginExtensionPoint.searchResults)){
                    return _PluginSearchResults(key:ValueKey((query,source,widget.app.plugins.extensionRevision.value)),app:widget.app,query:query,source:source,onUsed:()=>_remember(query),onFallback:()=>setState(()=>pluginSearch=false));
                  }
                  return LibraryBrowser(
                    app: widget.app,
                    query: CatalogQuery(
                      view: view,
                      search: query,
                      sourceId: source,
                    ),
                    bottomPadding: 16,
                    bottomOverlayPadding: MediaQuery.paddingOf(context).bottom,
                    onResultUsed: () => _remember(query),
                    onAction: (action, track) {
                      _remember(query);
                      return widget.onAction(action, track);
                    },
                  );
                }),
        ),
      ],
    ),
  );
}

class _PluginSearchResults extends StatefulWidget {
  const _PluginSearchResults({super.key,required this.app,required this.query,required this.source,required this.onUsed,required this.onFallback});
  final SylphyApp app;
  final String query;
  final String? source;
  final VoidCallback onUsed,onFallback;
  @override State<_PluginSearchResults> createState()=>_PluginSearchResultsState();
}
class _PluginSearchResultsState extends State<_PluginSearchResults>{
  int offset=0;
  late Future<({List<Track> tracks,bool more})?> result=widget.app.pluginSearch(widget.query,widget.source,offset);
  void _page(int next)=>setState((){
    offset=next;result=widget.app.pluginSearch(widget.query,widget.source,offset);
  });
  @override Widget build(BuildContext context)=>FutureBuilder(
    future:result,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
      final data=snapshot.data;
      if(data==null)return Center(child:TextButton(onPressed:widget.onFallback,child:const Text('返回本地搜索')));
      final tracks=data.tracks;
      return ListView(children:[
        if(tracks.isEmpty)const ListTile(title:Text('没有匹配的歌曲')),
        for(var i=0;i<tracks.length;i++)PlayingSongTile(app:widget.app,track:tracks[i],title:tracks[i].title,subtitle:tracks[i].artist,onTap:()async{
          widget.onUsed();
          try{await widget.app.playbackTarget.setQueue(tracks.map((t)=>t.ref).toList(),start:i);}
          catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('播放失败，请重试')));}
        }),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          TextButton(onPressed:offset==0?null:()=>_page(offset-100),child:const Text('上一页')),
          TextButton(onPressed:data.more?()=>_page(offset+100):null,child:const Text('下一页')),
        ]),
      ]);
    });
}
