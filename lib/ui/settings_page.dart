import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'playback_target_button.dart';
import 'design_system/material_popup_menu.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_controller.dart';
import '../core/appearance.dart';
import '../core/player_layout.dart';
import '../services/api_settings.dart' show LlmTier, SavedLlmModel;
import '../services/audio_output_precision.dart';
import '../services/llm_recommendations.dart';
import 'about_page.dart';
import 'app_background.dart';
import 'cache_storage.dart';
import 'cache_tasks.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'design_system/miuix_adaptive.dart';
import 'design_system/iconography.dart';
import 'design_system/ui_style_availability.dart';
import 'desktop_settings_page.dart';
import 'device_transfer_page.dart';
import 'eq_settings_page.dart';
import 'launcher_icon_picker.dart';
import 'llm_model_settings_ui.dart';
import 'player_layout/layout_editor.dart';
import 'recommendation_letters_page.dart';
import 'recommendation_settings_page.dart';
import 'settings_cache_overview.dart';
import 'settings_controls.dart';
import 'plugin_settings_page.dart';
import 'plugin_tools_page.dart';
import 'theme_color_dialog.dart';

part 'settings_directory.dart';
part 'settings_theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.app, required this.onSources})
    : _destination = null;
  const SettingsPage.llmConnection({super.key, required this.app})
    : onSources = null,
      _destination = _Destination.llmConnection;

  const SettingsPage._({required this.app, required this._destination})
    : onSources = null;

  final SylphyApp app;
  final VoidCallback? onSources;
  final _Destination? _destination;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SylphyApp get app => widget.app;
  bool _llmTestRunning = false;
  bool _llmSaving = false;
  final _searchController = TextEditingController();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _open(_Destination destination) async {
    FocusScope.of(context).unfocus();
    if (destination == _Destination.sources) {
      widget.onSources?.call();
      return;
    }
    if (destination == _Destination.playerEditor) {
      await _editPlayerLayout();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => switch (destination) {
          _Destination.transfer => DeviceTransferPage(app: app),
          _Destination.desktop => DesktopSettingsPage(app: app),
          _Destination.plugins => PluginSettingsPage(service: app.plugins),
          _Destination.recommendation => RecommendationSettingsPage(app: app),
          _Destination.letters => RecommendationLettersPage(app: app),
          _Destination.cacheStorage => CacheStoragePage(app: app),
          _Destination.downloads => CacheTasksPage(app: app),
          _Destination.about => AboutPage(
            onCheckForUpdates: app.checkForUpdates,
            updateMirror: app.apiSettings.githubMirror,
          ),
          _ => SettingsPage._(app: app, destination: destination),
        },
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _editPlayerLayout() async {
    final track = app.playback.current;
    final theme = Theme.of(context);
    final layout = app.playerLayouts.active ?? playerTemplate();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PlayerLayoutEditor(
          app: app,
          initial: layout,
          theme: theme,
          track: track,
          lyrics: track == null ? null : app.loadLyrics(track),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      app,
      app.appearance,
      app.playback.viewState,
      app.playbackTarget.viewState,
      app.playerLayouts,
      app.apiSettings,
      app.plugins,
    ]),
    builder: (context, _) {
      final destination = widget._destination;
      final miuix = SylphyMiuixStyle.enabled(context);
      final background = miuix ? miuixSettingsBackground(context) : null;
      // Use the same untinted backdrop blur as the main tabs. The launcher
      // picker owns its layout, so keep it below the toolbar instead.
      final overlayHeader = destination != _Destination.icon;
      final topInset = overlayHeader
          ? MediaQuery.paddingOf(context).top + kToolbarHeight
          : 0.0;
      return Scaffold(
        backgroundColor: background,
        extendBodyBehindAppBar: overlayHeader,
        appBar: AppBar(
          toolbarHeight: kToolbarHeight,
          forceMaterialTransparency: true,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          flexibleSpace: SylphyGradientHeader(
            solidBackground: app.appearance.solidBackground,
            surfaceOverride: background,
            contentBehind: overlayHeader,
          ),
          leading: settingsBackButton(context),
          title: Text(destination?.title ?? '设置'),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: destination == _Destination.icon
                  ? LauncherIconPicker(apiSettings: app.apiSettings)
                  : ListView(
                      key: PageStorageKey(destination ?? 'settings'),
                      padding: EdgeInsets.fromLTRB(16, 8 + topInset, 16, 24),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: _pageContent(destination),
                    ),
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _pageContent(_Destination? destination) => switch (destination) {
    null => [
      ..._directory(),
      if (app.plugins.hasTools)
        ListTile(
          leading: const SylphyIcon(Icons.extension_outlined, highlighted: true),
          title: const Text('插件工具'),
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => PluginToolsPage(service: app.plugins)),
          ),
        ),
    ],
    _Destination.library => _libraryCards(),
    _Destination.playback => _playbackCards(),
    _Destination.lyrics => _lyricCards(),
    _Destination.theme => _themeCards(),
    _Destination.player => _playerAppearanceCards(),
    _Destination.cache => _cacheCards(),
    _Destination.onlineServices => _onlineServiceCards(),
    _Destination.onlineLyrics => [_onlineLyricsCard()],
    _Destination.llmConnection => [
      _group('模型连接', [
        _serviceEntry(
          _Destination.llmModels,
          Icons.dns_outlined,
          '已保存 ${app.apiSettings.llmModels.length} 个模型 · 添加、编辑与测试',
        ),
        _serviceEntry(
          _Destination.llmUsage,
          Icons.alt_route_outlined,
          _llmUsageSummary,
        ),
      ]),
    ],
    _Destination.llmModels => [_llmModelCatalog()],
    _Destination.llmUsage => [
      for (final tier in LlmTier.values) _llmTierCard(tier),
    ],
    _Destination.diagnostics => _diagnosticCards(),
    _ => throw StateError('No settings content for $destination'),
  };

  List<Widget> _playerAppearanceCards() => [
    SettingsGroup(
      title: '播放页面',
      children: [
        ListTile(
          key: const ValueKey('edit-player-layout'),
          leading: const SettingsIcon(Icons.dashboard_customize_outlined),
          title: Text(_Destination.playerEditor.title),
          subtitle: Text('当前布局：${app.playerLayouts.active?.name ?? '系统默认'}'),
          trailing: const SettingsIcon(Icons.chevron_right),
          onTap: () => _open(_Destination.playerEditor),
        ),
      ],
    ),
    SettingsGroup(
      title: '迷你播放器',
      children: [
        SettingsSelect<bool>(
          title: '默认播放器样式',
          value: app.appearance.playerFab,
          labels: const {false: '底部横条', true: '悬浮按钮'},
          onChanged: (value) =>
              _act(() => app.appearance.update(playerFab: value)),
        ),
        SwitchListTile(
          title: const Text('磨砂迷你播放器'),
          value: app.appearance.glass,
          onChanged: (v) => _act(() => app.appearance.update(frost: v)),
        ),
        SettingsSelect<MiniPlayerBarStyle>(
          key: const ValueKey('mini-player-bar-style'),
          title: '横条样式',
          value: app.appearance.miniPlayerBarStyle,
          labels: const {
            MiniPlayerBarStyle.automatic: '自动',
            MiniPlayerBarStyle.pc: 'PC 横条',
            MiniPlayerBarStyle.standard: '普通横条',
          },
          onChanged: (value) =>
              _act(() => app.appearance.update(miniPlayerBarStyle: value)),
        ),
      ],
    ),
  ];

  Widget _entry(_SettingEntry entry, String detail) => ListTile(
    leading: SizedBox.square(
      dimension: SylphyMiuixStyle.enabled(context) ? 28 : 32,
      child: Center(
        child: SettingsIcon(
          entry.icon,
          size: 23,
         ),
      ),
    ),
    title: Text(entry.title),
    subtitle: Text(detail),
    trailing: const SettingsIcon(Icons.chevron_right),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    onTap: () => _open(entry.destination),
  );

  Widget _serviceEntry(
    _Destination destination,
    IconData icon,
    String summary,
  ) => ListTile(
    leading: SettingsIcon(icon),
    title: Text(destination.title),
    subtitle: Text(summary),
    trailing: const SettingsIcon(Icons.chevron_right),
    onTap: () => _open(destination),
  );

  Widget _onlineLyricsEntry() => _serviceEntry(
    _Destination.onlineLyrics,
    Icons.cloud_outlined,
    app.apiSettings.lrcApiEnabled ? '已开启自动补充' : '已关闭自动补充',
  );

  Future<void> _testLlmConnection(SavedLlmModel model) async {
    if (_llmTestRunning) return;
    setState(() => _llmTestRunning = true);
    final future = app.recommendations.checkLlmConnection(
      endpoint: model.endpoint,
    );
    try {
      await showLlmSettingsPanel<void>(
        context,
        title: '连接测试',
        content: FutureBuilder<LlmConnectionTestResult>(
          future: future,
          builder: (context, snapshot) {
            final result = snapshot.data;
            final waiting = snapshot.connectionState != ConnectionState.done;
            Widget detail(String title, String value) => Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 6),
                  SelectableText(value),
                ],
              ),
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (waiting) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                  const Text('正在发送合成歌曲元数据并验证模型输出，请稍候…'),
                ] else if (result != null) ...[
                  Text(result.success ? '连接成功，已验证推荐 JSON 输出。' : '测试失败'),
                  const SizedBox(height: 8),
                  Text('HTTP 状态：${result.statusCode ?? "未收到响应"}'),
                  Text(
                    '耗时：${(result.elapsed.inMilliseconds / 1000).toStringAsFixed(2)} 秒',
                  ),
                  if (result.error.isNotEmpty) detail('具体错误', result.error),
                  if (result.modelContent.isNotEmpty)
                    detail('模型响应内容', result.modelContent),
                  detail(
                    '服务响应正文',
                    result.responseBody.isEmpty
                        ? '未收到响应正文'
                        : result.responseBody,
                  ),
                ] else
                  const Text('测试未能完成，请重试。'),
              ],
            );
          },
        ),
      );
    } finally {
      // Closing the dialog does not start another request while this one runs.
      await future;
      if (mounted) setState(() => _llmTestRunning = false);
    }
  }

  List<Widget> _onlineServiceCards() => [
    _group('每日一言', [
      ListTile(
        key: const ValueKey('api-quote'),
        leading: const SettingsIcon(Icons.format_quote_rounded),
        title: const Text('每日一言 API'),
        subtitle: Text(app.apiSettings.quoteUrl),
        trailing: const SettingsIcon(Icons.edit_outlined),
        onTap: () => _editApiUrl(quote: true),
      ),
    ]),
    _group('GitHub 加速', [
      ListTile(
        key: const ValueKey('api-github-mirror'),
        leading: const SettingsIcon(Icons.cloud_download_outlined),
        title: const Text('GitHub 加速 API'),
        subtitle: Text(app.apiSettings.githubMirror),
        trailing: const SettingsIcon(Icons.edit_outlined),
        onTap: () => _editApiUrl(quote: false),
      ),
    ]),
    _group('在线歌词', [_onlineLyricsEntry()]),
    _group('LLM 模型', [
      _serviceEntry(
        _Destination.llmConnection,
        Icons.hub_outlined,
        _llmUsageSummary,
      ),
    ]),
  ];

  Widget _onlineLyricsCard() => _group('自动补充歌词', [
    SwitchListTile(
      key: const ValueKey('api-lrc-enabled'),
      secondary: const SettingsIcon(Icons.lyrics_outlined),
      title: const Text('补充在线歌词'),
      subtitle: const Text('自动补充缺失的歌词'),
      value: app.apiSettings.lrcApiEnabled,
      onChanged: (value) => _act(() async {
        if (value &&
            !await _confirm('开启后，将歌曲名称、艺术家和专辑发送到歌词服务，以查找缺失的歌词。是否开启？')) {
          return;
        }
        await app.apiSettings.setLrcApiEnabled(value);
      }),
    ),
    ListTile(
      key: const ValueKey('api-lrc-url'),
      leading: const SettingsIcon(Icons.link_outlined),
      title: const Text('歌词服务地址'),
      subtitle: Text(app.apiSettings.lrcApiUrl),
      trailing: const SettingsIcon(Icons.edit_outlined),
      onTap: _editLrcApiUrl,
    ),
    ListTile(
      key: const ValueKey('api-lrc-auth'),
      leading: const SettingsIcon(Icons.key_outlined),
      title: const Text('歌词服务密钥'),
      subtitle: const Text('可选'),
      trailing: const SettingsIcon(Icons.edit_outlined),
      onTap: _editLrcApiToken,
    ),
  ]);

  String _tierName(LlmTier tier) => tier == LlmTier.heavy ? '重需求' : '轻需求';

  String get _llmUsageSummary =>
      '重：${app.apiSettings.llmSelection(LlmTier.heavy)?.label ?? '未选择'} · '
      '轻：${app.apiSettings.llmSelection(LlmTier.light)?.label ?? '未选择'}';

  Future<void> _saveLlm(Future<void> Function() action) async {
    if (_llmSaving) return;
    setState(() => _llmSaving = true);
    try {
      await _act(action);
    } finally {
      if (mounted) setState(() => _llmSaving = false);
    }
  }

  Widget _llmTierCard(LlmTier tier) {
    final settings = app.apiSettings;
    final route = settings.llmRoute(tier);
    return _group(_tierName(tier), [
      ListTile(
        title: Text(tier == LlmTier.heavy ? '音乐笔友聊天和写信' : '选歌、专辑精选和记忆整理'),
      ),
      for (final backup in [false, true])
        ListTile(
          title: Text(backup ? '备用模型' : '主模型'),
          subtitle: Text(
            settings.llmSelection(tier, backup: backup)?.label ?? '未选择',
          ),
          trailing: const SettingsIcon(Icons.unfold_more),
          onTap: _llmSaving
              ? null
              : () => _chooseLlmModel(tier, backup: backup),
        ),
      ListTile(
        title: const Text('额外尝试次数'),
        subtitle: Text('${route.retries} 次 · 重试与切换备用共用此上限，0 次不启用备用'),
        trailing: const SettingsIcon(Icons.unfold_more),
        onTap: _llmSaving ? null : () => _chooseLlmRetries(tier),
      ),
    ]);
  }

  Future<void> _chooseLlmModel(LlmTier tier, {required bool backup}) async {
    final settings = app.apiSettings;
    final current = settings.llmSelection(tier, backup: backup)?.id;
    final other = settings.llmSelection(tier, backup: !backup)?.id;
    final selected = await showLlmModelPicker(
      context,
      title: '${_tierName(tier)} · ${backup ? '备用模型' : '主模型'}',
      models: settings.llmModels,
      selectedId: current,
      disabledId: other,
      backup: backup,
    );
    if (selected == null || !mounted || selected == (current ?? '')) return;
    await _saveLlm(
      () => settings.selectLlmModel(
        tier,
        backup: backup,
        id: selected.isEmpty ? null : selected,
      ),
    );
  }

  Future<void> _chooseLlmRetries(LlmTier tier) async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('${_tierName(tier)} · 额外尝试次数'),
        children: [
          for (var i = 0; i <= 3; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Text(i == 0 ? '0 次（关闭）' : '$i 次'),
            ),
        ],
      ),
    );
    if (selected != null && mounted) {
      await _saveLlm(() => app.apiSettings.setLlmRetries(tier, selected));
    }
  }

  Widget _llmModelCatalog() => _group('已保存的模型', [
    ListTile(
      leading: const SettingsIcon(Icons.add),
      title: const Text('添加模型'),
      onTap: _llmSaving ? null : () => _editLlmModel(),
    ),
    for (final item in app.apiSettings.llmModels)
      ListTile(
        key: ValueKey('api-llm-model-${item.id}'),
        title: Text(item.label),
        subtitle: Text(llmModelDescription(item)),
        onTap: _llmSaving ? null : () => _editLlmModel(item),
        trailing: SylphyPopupMenuButton<String>(
          tooltip: '模型操作',
          icon: const SylphyIcon(Icons.more_horiz_rounded),
          enabled: !_llmSaving,
          onSelected: (action) async {
            switch (action) {
              case 'edit':
                await _editLlmModel(item);
              case 'test':
                await _testLlmConnection(item);
              case 'delete':
                await _removeLlmModel(item);
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('编辑')),
            PopupMenuItem(
              value: 'test',
              enabled: !_llmTestRunning,
              child: const Text('测试连接（一次请求）'),
            ),
            const PopupMenuItem(value: 'delete', child: Text('删除')),
          ],
        ),
      ),
  ]);

  Future<void> _editLlmModel([SavedLlmModel? item]) async {
    final value = await showLlmModelEditor(context, initial: item);
    if (value == null || !mounted) return;
    await _saveLlm(
      () => app.apiSettings.saveLlmModel(
        id: item?.id,
        name: value.name,
        url: value.url,
        model: value.model,
        token: value.token,
        clearToken: value.clearToken,
        vault: app.vault,
      ),
    );
  }

  Future<void> _removeLlmModel(SavedLlmModel item) async {
    final settings = app.apiSettings;
    if (settings.llmModelInUse(item.id)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请先在「模型用途」取消对该模型的选择')));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('删除 ${item.label}？'),
        content: const Text('此操作会移除该模型及其已保存的密钥。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _saveLlm(() => settings.removeLlmModel(item.id, app.vault));
    }
  }

  List<Widget> _lyricCards() => [
    _group('歌词页面', [
      SettingsSelect<LyricVisualTheme>(
        icon: Icons.auto_awesome_outlined,
        title: '歌词主题',
        value: app.appearance.lyricTheme,
        labels: {for (final theme in LyricVisualTheme.values) theme: theme.label},
        onChanged: (value) =>
            _act(() => app.appearance.update(lyricTheme: value)),
      ),
      ListTile(
        leading: const SettingsIcon(Icons.lyrics_outlined),
        title: const Text('完整歌词字号'),
        subtitle: LyricFontSizeSlider(appearance: app.appearance),
      ),
      SettingsSelect<LyricColorMode>(
        icon: Icons.palette_outlined,
        title: '歌词取色',
        value: app.appearance.lyricPageColorMode,
        labels: const {
          LyricColorMode.album: '专辑取色',
          LyricColorMode.system: '跟随系统',
          LyricColorMode.fixed: '固定颜色',
        },
        onChanged: (value) =>
            _act(() => app.appearance.update(lyricPageColorMode: value)),
      ),
      if (app.appearance.lyricPageColorMode == LyricColorMode.fixed)
        ListTile(
          leading: CircleAvatar(
            radius: 12,
            backgroundColor: app.appearance.lyricPageFixedColor,
          ),
          title: const Text('选择歌词颜色'),
          onTap: () => _pickLyricsColor(desktop: false),
          trailing: const SettingsIcon(Icons.chevron_right),
        ),
    ]),
    if (app.desktopLyrics.supported)
      _group('桌面歌词', [
        SwitchListTile(
          secondary: const SettingsIcon(Icons.picture_in_picture_alt_outlined),
          title: const Text('显示桌面歌词'),
          subtitle: Text(Platform.isWindows ? '可拖动位置，点击 × 关闭' : '在其他应用上方显示歌词'),
          value: app.appearance.desktopLyricsEnabled,
          onChanged: (value) => _act(() async {
            final enabled = await app.desktopLyrics.setEnabled(value);
            if (value && !enabled && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('请在系统设置中授权悬浮窗，返回后将自动开启')),
              );
            }
          }),
        ),
        SettingsSelect<LyricColorMode>(
          icon: Icons.format_color_text,
          title: '桌面歌词取色',
          value: app.appearance.desktopLyricColorMode,
          labels: const {
            LyricColorMode.system: '跟随系统',
            LyricColorMode.fixed: '固定颜色',
          },
          onChanged: (value) =>
              _act(() => app.appearance.update(desktopLyricColorMode: value)),
        ),
        SettingsSlider(
          title: '桌面歌词大小',
          formatValue: (value) => '${value.round()}',
          min: 12,
          max: 40,
          divisions: 14,
          value: app.appearance.desktopLyricFontSize,
          onChanged: (value) =>
              _act(() => app.appearance.update(desktopLyricFontSize: value)),
        ),
        if (app.appearance.desktopLyricColorMode == LyricColorMode.fixed)
          ListTile(
            leading: CircleAvatar(
              radius: 12,
              backgroundColor: app.appearance.desktopLyricFixedColor,
            ),
            title: const Text('选择桌面歌词颜色'),
            trailing: const SettingsIcon(Icons.chevron_right),
            onTap: () => _pickLyricsColor(desktop: true),
          ),
      ]),
    _group('在线补充', [_onlineLyricsEntry()]),
  ];

  Future<void> _pickLyricsColor({required bool desktop}) async {
    final initial = desktop
        ? app.appearance.desktopLyricFixedColor
        : app.appearance.lyricPageFixedColor;
    final picked = await showDialog<Color>(
      context: context,
      builder: (_) => ThemeColorDialog(initial: initial),
    );
    if (picked == null || !mounted) return;
    await _act(
      () => desktop
          ? app.appearance.update(desktopLyricFixedColor: picked)
          : app.appearance.update(lyricPageFixedColor: picked),
    );
  }

  List<Widget> _directory() {
    final query = _searchController.text.trim().toLowerCase();
    final clearButton = _searchController.text.isEmpty
        ? null
        : IconButton(
            tooltip: '清空搜索',
            icon: const SylphyIcon(Icons.clear, size: 20),
            onPressed: () => setState(_searchController.clear),
          );
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: SylphyMiuixStyle.searchDecoration(
            context,
            hintText: '搜索设置',
            suffixIcon: clearButton,
            prominent: true,
          ),
        ),
      ),
      if (query.isEmpty)
        for (final group in _settingsGroups)
          SettingsGroup(
            title: group.title,
            children: [
              for (final entry in group.entries)
                if (entry.available) _entry(entry, entry.summary),
            ],
          )
      else
        _searchResults(query),
    ];
  }

  Widget _searchResults(String query) {
    final terms = query
        .split(RegExp(r'[\s、，,]+'))
        .where((term) => term.isNotEmpty)
        .toList();
    final results = <({_SettingEntry entry, String path, int rank})>[];

    void addMatches(List<_SettingEntry> entries, String path) {
      for (final entry in entries) {
        if (!entry.available) continue;
        final rank = entry.match(terms);
        if (rank > 0) results.add((entry: entry, path: path, rank: rank));
        addMatches(entry.children, '$path → ${entry.title}');
      }
    }

    if (terms.isNotEmpty) {
      for (final group in _settingsGroups) {
        addMatches(group.entries, group.title);
      }
    }
    if (results.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('没有找到匹配的设置，试试其他关键词。'),
      );
    }
    return SettingsGroup(
      children: [
        for (final rank in [4, 3, 2, 1])
          for (final result in results)
            if (result.rank == rank) _entry(result.entry, result.path),
      ],
    );
  }

  List<Widget> _libraryCards() => [
    _group('音乐库显示', [
      for (var category = 0; category < 4; category++)
        SwitchListTile(
          title: Text(Appearance.libraryCategoryNames[category]),
          secondary: SettingsIcon(Appearance.libraryCategoryIcons[category]),
          value: app.appearance.libraryCategories.contains(category),
          onChanged:
              app.appearance.libraryCategories.length == 1 &&
                  app.appearance.libraryCategories.contains(category)
              ? null
              : (enabled) => _act(
                  () => app.appearance.setLibraryCategory(category, enabled),
                ),
        ),
    ]),
    _group('自动同步', [
      SettingsSelect<int>(
        title: '自动同步间隔',
        description: '仅在前台更新',
        value: app.autoSyncMinutes,
        labels: const {
          0: '关闭',
          5: '5 分钟',
          15: '15 分钟',
          30: '30 分钟',
          60: '1 小时',
          360: '6 小时',
          1440: '24 小时',
        },
        onChanged: (value) => _act(() => app.setAutoSyncMinutes(value)),
      ),
      if (_isAndroid ||
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows))
        SwitchListTile(
          title: const Text('同步完成通知'),
          subtitle: const Text('同步完成时通知我'),
          value: app.autoSyncNotice,
          onChanged: (v) => _act(() => app.setAutoSyncNotice(v)),
        ),
    ]),
    _group('收藏偏好', [
      SettingsSelect<bool>(
        title: '默认收藏位置',
        description: '云端收藏保存到歌曲所属服务器',
        value: app.cloudFavoritesByDefault,
        labels: const {false: '本地', true: '云端'},
        onChanged: (value) => _act(() async {
          if (value &&
              !await _confirm(
                '云端收藏会更新歌曲所属服务器账号的收藏；支持 Emby、Navidrome 和 OpenSubsonic，其他来源仍保存到本地。是否使用云端收藏？',
              )) {
            return;
          }
          await app.setCloudFavoritesByDefault(value);
        }),
      ),
    ]),
  ];

  Future<void> _openEqSettings() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => EqSettingsPage(app: app)));
  }

  List<Widget> _playbackCards() => [
    if (app.playbackTarget.showPicker)
      ListTile(title: const Text('播放设备'), trailing: PlaybackTargetButton(app: app)),
    _group('音量与速度', [
      SettingsSlider(
        title: '应用内音量',
        formatValue: (value) => '${value.round()}%',
        min: 0,
        max: 100,
        value: app.playbackTarget.volume,
        onChanged: (v) => _act(() => app.playbackTarget.setVolume(v)),
      ),
      SettingsSlider(
        title: '播放速度',
        formatValue: (value) => '${value.toStringAsFixed(2)}×',
        min: .5,
        max: 2,
        divisions: 30,
        value: app.playbackTarget.speed,
        onChanged: (v) => _act(() => app.playbackTarget.setSpeed(v)),
      ),
    ]),
    _group('声音处理', [
      SettingsSelect<String>(
        title: '响度均衡',
        description: '减小不同歌曲之间的音量差异',
        value: app.playback.replayGain,
        labels: const {'no': '关闭', 'track': '按曲目', 'album': '按专辑'},
        onChanged: (value) => _act(() => app.playback.setReplayGain(value)),
      ),
    ]),
    if (_isAndroid)
      _group('与其他应用同时播放', [
        SwitchListTile(
          title: const Text('允许与其他应用同时播放'),
          subtitle: const Text('按需启用'),
          value: app.playback.mixWithOthers,
          onChanged: (value) =>
              _act(() => app.playback.setMixWithOthers(value)),
        ),
      ]),
    if (_isAndroid)
      _group('音频输出', [
        SettingsSelect<AudioOutputPrecision>(
          title: '音频输出精度',
          description: switch (app.playback.outputPrecision) {
            AudioOutputPrecision.auto => '根据音源选择 PCM 格式，优先保留精度，必要时回退。',
            AudioOutputPrecision.high => '优先使用 32 位浮点 PCM，设备不支持时回退。',
            AudioOutputPrecision.compatible => '优先使用 16 位 PCM，兼顾设备兼容性。',
          },
          value: app.playback.outputPrecision,
          labels: const {
            AudioOutputPrecision.auto: '自动（推荐）',
            AudioOutputPrecision.high: '高精度模式',
            AudioOutputPrecision.compatible: '兼容模式',
          },
          onChanged: (value) => _act(() => app.playback.setOutputPrecision(value)),
        ),
        const ListTile(
          subtitle: Text('不强制升采样，也不保证绕过系统混音或重采样。'),
        ),
      ]),
    if (_isAndroid)
      _group('USB 音频输出', [
        ListTile(
          title: const Text('USB DAC / 小尾巴兼容'),
          subtitle: Text(
            app.playback.usbAudioConnected
                ? '已检测到 USB 音频输出设备。'
                : '未检测到 USB 音频输出设备。',
          ),
        ),
      ]),
    if (_isAndroid)
      _group('EQ 均衡器', [
        SwitchListTile(
          title: const Text('启用 EQ'),
          subtitle: const Text('默认关闭'),
          value: app.playback.eqEnabled,
          onChanged: (enabled) async {
            await _act(() => app.playback.setEqEnabled(enabled));
            if (enabled && mounted && app.playback.eqEnabled) {
              await _openEqSettings();
            }
          },
        ),
        if (app.playback.eqEnabled)
          ListTile(
            title: const Text('调整 EQ'),
            subtitle: const Text('预设与 10 段均衡器'),
            trailing: const SylphyIcon(Icons.chevron_right),
            onTap: _openEqSettings,
          ),
      ]),
  ];

  List<Widget> _cacheCards() => [
    SettingsCacheOverview(
      app: app,
      onManage: () => _open(_Destination.cacheStorage),
      onTasks: () => _open(_Destination.downloads),
      onLimit: _changeBudget,
      onClearAll: () async {
        if (await _confirm('清理音频、封面和远程歌词，并取消相关下载任务？手动歌词和原始音乐将保留。') && mounted) {
          await _act(app.clearCache);
        }
      },
    ),
  ];

  List<Widget> _diagnosticCards() => [
    SettingsGroup(
      children: [
        SwitchListTile(
          key: const ValueKey('diagnostics-toggle'),
          secondary: const SettingsIcon(Icons.bug_report_outlined),
          title: const Text('记录诊断日志'),
          subtitle: const Text('记录运行状态及原始崩溃信息，仅保存在本地'),
          value: app.diagnostics.enabled,
          onChanged: (v) => _act(() => app.setDiagnosticLogging(v)),
        ),
        ListTile(
          key: const ValueKey('diagnostics-export'),
          leading: const SettingsIcon(Icons.save_alt),
          title: const Text('导出诊断日志'),
          subtitle: const Text('保存 ZIP 报告'),
          onTap: () => _act(_exportDiagnosticLogs),
        ),
        ListTile(
          key: const ValueKey('diagnostics-share'),
          leading: const SettingsIcon(Icons.share_outlined),
          title: const Text('分享诊断日志'),
          subtitle: Text(Platform.isLinux ? '保存到文件' : '通过系统分享'),
          onTap: () => _act(_shareDiagnosticLogs),
        ),
        ListTile(
          key: const ValueKey('diagnostics-clear'),
          leading: const SettingsIcon(Icons.delete_outline),
          title: const Text('清除诊断日志'),
          onTap: () async {
            if (await _confirm('确认删除全部已记录的诊断日志？')) {
              await _act(app.clearDiagnosticLogs);
            }
          },
        ),
      ],
    ),
  ];

  SettingsGroup _group(String title, List<Widget> children) =>
      SettingsGroup(title: title, children: children);

  Future<void> _editApiUrl({required bool quote}) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _ApiValueDialog(
        title: quote ? '每日一言 API' : 'GitHub 加速 API',
        initial: quote
            ? app.apiSettings.quoteUrl
            : app.apiSettings.githubMirror,
        label: 'HTTPS URL',
        helper: quote
            ? '返回 hitokoto/text/content 字段的 JSON'
            : '例如 https://hub.wgen.top/ （GitHub URL 前缀）',
      ),
    );
    if (value == null || !mounted) return;
    await _act(
      () => quote
          ? app.apiSettings.setQuoteUrl(value)
          : app.apiSettings.setGitHubMirror(value),
    );
  }

  Future<void> _editLrcApiUrl() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _ApiValueDialog(
        title: 'LrcApi 接口地址',
        initial: app.apiSettings.lrcApiUrl,
        label: 'HTTP(S) URL',
        helper: '默认 https://api.lrc.cx/lyrics；自部署可填根地址、/lyrics 或 /jsonapi',
      ),
    );
    if (value != null && mounted) {
      await _act(() => app.apiSettings.setLrcApiUrl(value));
    }
  }

  Future<void> _editLrcApiToken() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => const _ApiValueDialog(
        title: 'LrcApi 鉴权密钥',
        label: '鉴权密钥（可选）',
        helper: '留空清除密钥',
        secret: true,
      ),
    );
    if (value == null || !mounted) return;
    await _act(() async {
      if (value.trim().isEmpty) {
        await app.vault.delete('lrcapi');
      } else {
        await app.vault.write('lrcapi', 'token', value.trim());
      }
    });
  }

  Future<void> _chooseThemeColor() async {
    final chosen = await showDialog<Color>(
      context: context,
      builder: (_) => ThemeColorDialog(initial: app.appearance.seed),
    );
    if (chosen != null) await _act(() => app.appearance.update(color: chosen));
  }

  Future<void> _exportDiagnosticLogs() async {
    final bytes = await app.diagnostics.exportReportBytes();
    final saved = await FilePicker.saveFile(
      dialogTitle: '导出诊断日志',
      fileName: app.diagnostics.exportReportFileName,
      bytes: bytes,
      mimeType: 'application/zip',
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('诊断日志已导出')));
    }
  }

  Future<void> _shareDiagnosticLogs() async {
    if (!await _confirm('报告包含原始异常和调用堆栈，可能含文件路径、服务器地址、账号或凭据。请检查内容，仅分享给可信接收方。继续分享？')) return;
    // share_plus does not support file sharing on Linux.
    if (Platform.isLinux) {
      await _exportDiagnosticLogs();
      return;
    }
    final bytes = await app.diagnostics.exportReportBytes();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/zip')],
        fileNameOverrides: [app.diagnostics.exportReportFileName],
        title: 'SylphyMusic 诊断日志',
      ),
    );
  }

  Future<void> _changeBudget() async {
    var amount = '${(app.cache.maxBytes / 1073741824).round()}';
    final form = GlobalKey<FormState>();
    final answer = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('缓存上限（GiB）'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(helperText: '可设置 1–200 GiB'),
            onChanged: (value) => amount = value,
            validator: (value) {
              final n = int.tryParse(value ?? '');
              return n == null || n < 1 || n > 200 ? '请输入 1–200 的整数' : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(ctx, int.parse(amount));
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (answer != null) {
      await _act(() async {
        app.cache.maxBytes = answer * 1073741824;
        await app.db.setSetting('cache_limit', '${app.cache.maxBytes}');
        await app.cache.enforceQuota();
      });
    }
  }

  Future<bool> _confirm(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('请确认'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认'),
            ),
          ],
        ),
      ) ??
      false;
}

class _ApiValueDialog extends StatefulWidget {
  const _ApiValueDialog({
    required this.title,
    required this.label,
    required this.helper,
    this.initial = '',
    this.secret = false,
  });
  final String title, label, helper, initial;
  final bool secret;
  @override
  State<_ApiValueDialog> createState() => _ApiValueDialogState();
}

class _ApiValueDialogState extends State<_ApiValueDialog> {
  late final controller = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: controller,
      obscureText: widget.secret,
      keyboardType: widget.secret ? TextInputType.text : TextInputType.url,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        helperMaxLines: 3,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, controller.text),
        child: const Text('保存'),
      ),
    ],
  );
}

/// Editable recommendation guidance; candidate and output contracts stay fixed.
