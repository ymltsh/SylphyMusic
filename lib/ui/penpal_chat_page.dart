import 'dart:async';

import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';
import 'design_system/glass_surface.dart';
import 'package:flutter/services.dart';

import '../core/app_controller.dart';
import '../core/penpal_chat_models.dart';
import '../core/penpal_song_reference.dart';
import '../services/api_settings.dart' show LlmTier;
import '../services/penpal_chat.dart';
import 'llm_model_settings_ui.dart';
import 'penpal_memory_page.dart';
import 'penpal_avatar.dart';
import 'penpal_song_picker.dart';
import 'design_system/adaptive_collapsing_chrome.dart';

class PenpalChatPage extends StatefulWidget {
  const PenpalChatPage({
    super.key,
    required this.app,
    required this.letterKey,
    required this.letterTitle,
    required this.letterContext,
  });
  final SylphyApp app;
  final String letterKey, letterTitle, letterContext;

  @override
  State<PenpalChatPage> createState() => _PenpalChatPageState();
}

class _PenpalChatPageState extends State<PenpalChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<PenpalChatMessage> _messages = [];
  final _draftSongs = <PenpalSongReference>[];
  PenpalChatRequest? _request;
  late String _persona;
  bool _loading = true, _busy = false, _failed = false, _older = false;
  bool _remember = true, _canRemember = true, _includeLetter = true;
  bool _pickingSong = false;
  String? _error;
  String? _chatModelId;
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _persona = widget.app.penpalChat.personaKey;
    widget.app.apiSettings.addListener(_settingsChanged);
    unawaited(_load());
  }

  void _settingsChanged() {
    if (!mounted) return;
    final persona = widget.app.penpalChat.personaKey;
    if (persona != _persona) {
      // The old letter context belongs to another character. Leave the route
      // rather than attaching it to a new card's conversation.
      _request?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.maybePop(context);
      });
      return;
    }
    setState(() {
      final id = _chatModelId;
      if (id != null && widget.app.apiSettings.llmModelById(id) == null) {
        _chatModelId = null;
      }
    });
  }

  Future<void> _chooseChatModel() async {
    final settings = widget.app.apiSettings;
    if (_busy || _loading || !settings.llmEnabled) return;
    FocusScope.of(context).unfocus();
    final defaultModel = settings.llmSelection(LlmTier.heavy)?.label;
    final selected = await showLlmModelPicker(
      context,
      title: '切换聊天模型',
      models: settings.llmModels,
      selectedId: _chatModelId,
      disabledId: null,
      backup: false,
      resetLabel: defaultModel == null ? '跟随默认（未配置）' : '跟随默认：$defaultModel',
      helperText: '仅当前聊天使用，后续消息会发给所选模型。重试和备用沿用重需求设置。',
    );
    if (!mounted ||
        selected == null ||
        _busy ||
        !settings.llmEnabled ||
        _persona != widget.app.penpalChat.personaKey)
      return;
    if (selected.isNotEmpty && settings.llmModelById(selected) == null) return;
    setState(() => _chatModelId = selected.isEmpty ? null : selected);
  }

  Future<void> _load() async {
    final epoch = ++_epoch;
    setState(() {
      _loading = true;
      _messages.clear();
      _busy = false;
      _failed = false;
      _error = null;
    });
    try {
      final state = await widget.app.penpalMemory.snapshot();
      final history = await widget.app.penpalChat.history(
        _persona,
        widget.letterKey,
      );
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _canRemember = state.enabled;
        _remember = _remember && state.enabled;
        _messages
          ..clear()
          ..addAll(history);
        _older = history.length == 40;
      });
      _toBottom();
    } catch (_) {
      if (mounted && epoch == _epoch)
        setState(() => _error = '聊天记录读取失败，请返回后重试');
    } finally {
      if (mounted && epoch == _epoch) setState(() => _loading = false);
    }
  }

  Future<void> _loadOlder() async {
    if (_loading || _busy || _messages.isEmpty) return;
    final epoch = _epoch;
    final before = _messages.first.id;
    if (before == null) return;
    setState(() => _loading = true);
    try {
      final rows = await widget.app.penpalChat.history(
        _persona,
        widget.letterKey,
        before: before,
      );
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _messages.insertAll(0, rows);
        _older = rows.length == 40;
      });
    } catch (_) {
      if (mounted) setState(() => _error = '更早的聊天暂时无法读取');
    } finally {
      if (mounted && epoch == _epoch) setState(() => _loading = false);
    }
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 220,
        ),
        curve: Curves.easeOut,
      );
    }
  });

  Future<void> _send({bool retry = false}) async {
    if (_busy || _loading || _pickingSong || (!retry && _failed)) return;
    final text = retry ? _messages.last.content : _input.text.trim();
    final songs = retry
        ? _messages.last.songReferences
        : List<PenpalSongReference>.unmodifiable(_draftSongs);
    if ((text.isEmpty && songs.isEmpty) || text.length > 2000) return;
    final epoch = _epoch;
    final request = PenpalChatRequest();
    final modelOverrideId = _chatModelId;
    _request = request;
    setState(() {
      _busy = true;
      _failed = false;
      _error = null;
      if (!retry) {
        _messages.add(
          PenpalChatMessage(
            role: 'user',
            content: text,
            songReferences: songs,
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
        _input.clear();
        _draftSongs.clear();
      }
    });
    _toBottom();
    try {
      final answer = await widget.app.penpalChat.send(
        persona: _persona,
        letter: widget.letterKey,
        letterContext: _includeLetter ? widget.letterContext : '',
        messages: List.of(_messages),
        remember: _remember,
        request: request,
        modelOverrideId: modelOverrideId,
      );
      if (!mounted || epoch != _epoch) return;
      setState(
        () => _messages.add(
          PenpalChatMessage(
            role: 'assistant',
            content: answer,
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        ),
      );
      _toBottom();
    } catch (error) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _failed = true;
        _error = error is StateError ? '${error.message}' : '回复未完成，请重试';
      });
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
    }
  }

  void _inputChanged(String _) {
    final offset = penpalSongTrigger(_input.value);
    if (offset != null) unawaited(_pickSong(offset));
  }

  Future<void> _pickSong([int? offset]) async {
    if (_pickingSong ||
        _busy ||
        _loading ||
        _failed ||
        !widget.app.apiSettings.llmEnabled)
      return;
    final original = _input.value;
    _pickingSong = true;
    try {
      final selected = await pickPenpalSong(context, widget.app, _draftSongs);
      if (!mounted) return;
      if (_persona != widget.app.penpalChat.personaKey) {
        await Navigator.maybePop(context);
        return;
      }
      if (selected == null) return;
      consumePenpalSongTrigger(_input, original, offset);
      setState(() => _draftSongs.add(selected));
    } finally {
      _pickingSong = false;
    }
  }

  Future<void> _clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空这段聊天？'),
        content: const Text('删除这封信下当前笔友的聊天，以及从中保存的个性化观点。信件本身会保留。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _loading = true);
    try {
      await widget.app.penpalChat.clear(_persona, widget.letterKey);
      if (!mounted) return;
      setState(() {
        _messages.clear();
        _failed = false;
        _error = null;
        _older = false;
      });
    } catch (_) {
      if (mounted) setState(() => _error = '清空失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    ++_epoch;
    _request?.cancel();
    widget.app.apiSettings.removeListener(_settingsChanged);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final settings = widget.app.apiSettings;
    final enabled = settings.llmEnabled;
    final chatModelId = _chatModelId;
    final temporaryModel = chatModelId == null
        ? null
        : settings.llmModelById(chatModelId);
    final defaultModel = settings.llmSelection(LlmTier.heavy);
    final modelLabel = temporaryModel?.label ?? defaultModel?.label ?? '未选择';

    return Scaffold(
      appBar: sylphyGradientAppBar(
        title: Row(
          children: [
            PenpalAvatar(store: widget.app.apiSettings.cards, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.app.apiSettings.cards.activeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          SylphyPopupMenuButton<String>(
            icon: const SylphyNavigationGlyph(Icons.more_horiz_rounded),
            enabled: !_busy && !_loading,
            onSelected: (action) async {
              if (action == 'clear') {
                await _clear();
              }
              if (action == 'memory' && mounted) {
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => PenpalMemoryPage(app: widget.app),
                  ),
                );
                if (mounted) await _load();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'memory', child: Text('管理笔友记忆')),
              const PopupMenuItem(value: 'clear', child: Text('清空这段聊天')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '聊聊你的看法，也可以只是说说话。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      FilterChip(
                        label: Text(
                          '关于《${widget.letterTitle}》',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: _includeLetter,
                        onSelected: _busy
                            ? null
                            : (v) => setState(() => _includeLetter = v),
                      ),
                    ],
                  ),
                ),
                if (_loading) const LinearProgressIndicator(),
                Expanded(
                  child: _messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(
                              enabled
                                  ? '这次的选曲，有哪一首让你想说点什么？\n\n也可以从今天的一件小事聊起。'
                                  : '请在「推荐与音乐笔友」开启模型增强，并配置模型连接。',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length + (_older ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_older && index == 0)
                              return TextButton(
                                onPressed: _loading ? null : _loadOlder,
                                child: const Text('查看更早的聊天'),
                              );
                            final message = _messages[index - (_older ? 1 : 0)];
                            final user = message.role == 'user';
                            return Align(
                              alignment: user
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                constraints: const BoxConstraints(
                                  maxWidth: 620,
                                ),
                                decoration: BoxDecoration(
                                  color: user
                                      ? colors.primaryContainer
                                      : colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user ? '你' : '笔友',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: user
                                                ? colors.onPrimaryContainer
                                                : colors.primary,
                                          ),
                                    ),
                                    if (message.content.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      SelectableText(
                                        message.content,
                                        style: TextStyle(
                                          height: 1.6,
                                          color: user
                                              ? colors.onPrimaryContainer
                                              : colors.onSurface,
                                        ),
                                      ),
                                    ],
                                    if (message.songReferences.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      PenpalSongReferences(
                                        songs: message.songReferences,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (_busy)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('笔友正在回复…'),
                      TextButton(
                        onPressed: () => _request?.cancel(),
                        child: const Text('停止'),
                      ),
                    ],
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        Text(_error!, style: TextStyle(color: colors.error)),
                        if (_failed)
                          Wrap(
                            spacing: 12,
                            children: [
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _send(retry: true),
                                child: const Text('重试这句话'),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                        final failed = _messages.removeLast();
                                        _input.text = failed.content;
                                        _draftSongs
                                          ..clear()
                                          ..addAll(failed.songReferences);
                                        _failed = false;
                                        _error = null;
                                      }),
                                child: const Text('编辑后重发'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Column(
                    children: [
                      PenpalComposerActions(
                        remember: FilterChip(
                          label: const Text('记住此聊天'),
                          selected: _canRemember && _remember,
                          onSelected: _busy || !_canRemember
                              ? null
                              : (value) => setState(() => _remember = value),
                        ),
                        model: enabled
                            ? ActionChip(
                                avatar: const Icon(Icons.swap_horiz, size: 18),
                                label: Text(
                                  '${temporaryModel == null ? '默认模型' : '聊天模型'}：$modelLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                tooltip: '切换聊天模型',
                                onPressed: _busy || _loading
                                    ? null
                                    : _chooseChatModel,
                              )
                            : null,
                        attachSong: IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            shape: const CircleBorder(),
                          ),
                          onPressed: enabled && !_busy && !_loading && !_failed
                              ? () => _pickSong()
                              : null,
                          tooltip: '引用歌曲',
                          icon: const Icon(Icons.add),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PenpalSongReferences(
                          songs: _draftSongs,
                          onRemove: (ref) => setState(
                            () => _draftSongs.removeWhere(
                              (song) => song.ref == ref,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: CallbackShortcuts(
                              bindings: {
                                const SingleActivator(
                                  LogicalKeyboardKey.enter,
                                  control: true,
                                ): () =>
                                    unawaited(_send()),
                              },
                              child: TextField(
                                controller: _input,
                                enabled: enabled && !_loading,
                                onChanged: _inputChanged,
                                minLines: 1,
                                maxLines: 5,
                                maxLength: 2000,
                                decoration: const InputDecoration(
                                  hintText: '和笔友说点什么…（@ 引用歌曲）',
                                  border: OutlineInputBorder(),
                                  counterText: '',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed:
                                enabled && !_busy && !_loading && !_failed
                                ? () => _send()
                                : null,
                            tooltip: '发送',
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps conversation controls together without overflowing at large text sizes.
class PenpalComposerActions extends StatelessWidget {
  const PenpalComposerActions({
    super.key,
    required this.remember,
    required this.model,
    required this.attachSong,
  });

  final Widget remember;
  final Widget? model;
  final Widget attachSong;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final canFitRow =
          constraints.maxWidth >= 280 &&
          MediaQuery.textScalerOf(context).scale(14) <= 19;
      final model = this.model;
      if (!canFitRow) {
        return Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [remember, if (model != null) model, attachSong],
          ),
        );
      }
      return Row(
        spacing: 8,
        children: [
          remember,
          if (model != null)
            Flexible(
              child: Align(alignment: Alignment.centerLeft, child: model),
            ),
          attachSong,
        ],
      );
    },
  );
}
