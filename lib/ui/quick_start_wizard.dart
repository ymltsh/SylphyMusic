import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../core/appearance.dart';
import 'design_system/ui_style_availability.dart';
import 'design_system/miuix_adaptive.dart';
import 'design_system/iconography.dart';
import 'design_system/glass_surface.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../services/api_settings.dart';
import '../services/device_transfer_config.dart';
import 'device_transfer_page.dart';
import 'llm_recommendation_settings.dart';
import 'music_source_ui.dart';
import 'rp_user_profile_card.dart';

/// Welcome, transfer, sources, music penpal, then optional public APIs.
class QuickStartWizard extends StatefulWidget {
  const QuickStartWizard({
    super.key,
    required this.app,
    required this.onConnect,
    required this.onImportFiles,
    required this.onImportFolder,
    required this.onFinish,
  });

  final SylphyApp app;
  final Future<void> Function(SourceKind) onConnect;
  final Future<void> Function() onImportFiles;
  final Future<void> Function() onImportFolder;
  final Future<void> Function() onFinish;

  @override
  State<QuickStartWizard> createState() => _QuickStartWizardState();
}

class _QuickStartWizardState extends State<QuickStartWizard> {
  static const _stepCount = 7;
  int _step = 0;
  bool _llmBusy = false;
  bool _sourceWorking = false;
  bool _saving = false;
  bool _appearanceBusy = false;
  late final TextEditingController _quote;
  late final TextEditingController _mirror;
  final _apiForm = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _quote = TextEditingController(text: widget.app.apiSettings.quoteUrl);
    _mirror = TextEditingController(text: widget.app.apiSettings.githubMirror);
  }

  @override
  void dispose() {
    _quote.dispose();
    _mirror.dispose();
    super.dispose();
  }

  void _go(int step) => setState(() => _step = step);

  Future<void> _receiveFromDevice() => _runSource(() async {
    final scope = await Navigator.of(context).push<TransferScope>(
      MaterialPageRoute(
        builder: (_) => DeviceTransferReceivePage(app: widget.app),
      ),
    );
    if (!mounted || scope == null) return;
    // Review penpal settings after transfer; editors reflect imported API values.
    _quote.text = widget.app.apiSettings.quoteUrl;
    _mirror.text = widget.app.apiSettings.githubMirror;
    _go(2);
  });

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$error'), duration: const Duration(seconds: 6)),
    );
  }

  Future<void> _runSource(Future<void> Function() action) async {
    if (_sourceWorking || _saving || widget.app.busy) return;
    setState(() => _sourceWorking = true);
    try {
      await action();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _sourceWorking = false);
    }
  }

  Future<void> _localSource() async {
    final selection = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.audio_file_outlined),
              title: const Text('导入本地音频文件'),
              onTap: () => Navigator.pop(context, 'files'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text('添加本地音乐文件夹'),
              onTap: () => Navigator.pop(context, 'folder'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (selection == 'files') await _runSource(widget.onImportFiles);
    if (selection == 'folder') await _runSource(widget.onImportFolder);
  }

  Future<void> _complete({bool saveApi = false}) async {
    if (_saving) return;
    if (saveApi && !_apiForm.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (saveApi) {
        final settings = widget.app.apiSettings;
        // Validate both before persisting either, avoiding partial config changes.
        final quote = ApiSettings.validateQuoteUrl(_quote.text);
        final mirror = ApiSettings.validateGitHubMirror(_mirror.text);
        if (quote != settings.quoteUrl) await settings.setQuoteUrl(quote);
        if (mirror != settings.githubMirror) {
          await settings.setGitHubMirror(mirror);
        }
      }
      if (mounted) _go(6);
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _validateQuote(String? value) {
    try {
      ApiSettings.validateQuoteUrl(value ?? '');
      return null;
    } on FormatException catch (error) {
      return error.message;
    }
  }

  String? _validateMirror(String? value) {
    try {
      ApiSettings.validateGitHubMirror(value ?? '');
      return null;
    } on FormatException catch (error) {
      return error.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sourceBusy = _sourceWorking || _saving || widget.app.busy;
    return Scaffold(
      backgroundColor: _step <= 1 && theme.brightness == Brightness.light
          ? const Color(0xFFF7F9FE)
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                if (_step > 1 && _step < 6)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '快速上手  ·  ${_step + 1}/$_stepCount',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: (_step + 1) / _stepCount,
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero : const Duration(milliseconds: 220),
                    child: switch (_step) {
                      0 => _welcome(theme),
                      1 => _transferWelcome(theme, sourceBusy),
                      2 => _style(theme),
                      3 => _sources(theme, sourceBusy),
                      4 => _penpal(theme),
                      5 => _api(theme),
                      _ => const _WelcomeCompletion(key: ValueKey('quick-start-complete')),
                    },
                  ),
                ),
                if (_step > 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: _buttons(_saving || _llmBusy || _appearanceBusy),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A spacious welcome composition inspired by the introductory mockup.
  /// All spacing is flexible so the same page fits small phones and desktops.
  Widget _welcome(ThemeData theme) => LayoutBuilder(
    key: const ValueKey('quick-start-welcome'),
    builder: (context, constraints) {
      final compact = constraints.maxHeight < 700;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const Spacer(flex: 8),
            Icon(
              Icons.air_rounded,
              size: compact ? 76 : 92,
              color: theme.colorScheme.primary,
            ),
            SizedBox(height: compact ? 16 : 20),
            Text(
              '念念不忘，必有回响',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontSize: compact ? 24 : 28,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: compact ? 18 : 24),
            Text(
              '欢迎使用风灵音乐！\n'
              '让喜欢的角色，与你交换关于音乐的信。\n'
              '连接私人音乐库，让旋律与思念都有回声。',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: compact ? 13 : 14,
                height: 1.5,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(flex: 7),
            IconButton.filled(
              key: const ValueKey('quick-start-next'),
              tooltip: '开始使用',
              onPressed: _saving ? null : () => _go(1),
              style: IconButton.styleFrom(
                fixedSize: Size.square(compact ? 70 : 76),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 38),
            ),
            const Spacer(flex: 5),
          ],
        ),
      );
    },
  );

  Widget _transferWelcome(ThemeData theme, bool busy) => LayoutBuilder(
    key: const ValueKey('quick-start-transfer'),
    builder: (context, constraints) {
      final colors = theme.colorScheme;
      final compact = constraints.maxHeight < 700;
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: '返回欢迎页',
                      onPressed: busy ? null : () => _go(0),
                      icon: const SylphyNavigationGlyph(Icons.arrow_back_rounded),
                    ),
                    const Spacer(),
                    Text(
                      '02 / 07',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      _transferIllustration(theme, compact ? 168 : 208),
                      const SizedBox(height: 24),
                      Text(
                        '熟悉的一切，\n随音乐一起抵达',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: compact ? 26 : 30,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '从旧设备接过你的音乐源、API 与自定义外观。\n'
                        '少一些重新设置，多一些即刻熟悉。',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.7,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _transferHint(theme, Icons.wifi_rounded, '同一局域网'),
                          _transferHint(
                            theme,
                            Icons.lock_outline_rounded,
                            '配对加密',
                          ),
                          _transferHint(theme, Icons.tune_rounded, '仅迁移配置'),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      key: const ValueKey('quick-start-receive'),
                      onPressed: busy ? null : _receiveFromDevice,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('从旧设备迁移'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: busy ? null : () => _go(2),
                      child: const Text('首次使用，手动设置'),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '在旧设备打开「设置 → 设备间快速迁移 → 发送」',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _transferHint(ThemeData theme, IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: theme.colorScheme.primary),
      const SizedBox(width: 5),
      Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );

  Widget _transferIllustration(ThemeData theme, double size) {
    final colors = theme.colorScheme;
    Widget device(IconData icon) => Container(
      width: size * .34,
      height: size * .44,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.primary.withValues(alpha: .18)),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: .08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(icon, size: size * .21, color: colors.primary),
    );
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  colors.primary.withValues(alpha: .12),
                  colors.primary.withValues(alpha: .02),
                ],
              ),
              border: Border.all(color: colors.primary.withValues(alpha: .08)),
            ),
          ),
          Container(
            width: size * .72,
            height: size * .72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary.withValues(alpha: .12)),
            ),
          ),
          Positioned(
            left: size * .04,
            top: size * .2,
            child: Transform.rotate(
              angle: -.12,
              child: device(Icons.phonelink_rounded),
            ),
          ),
          Positioned(
            right: size * .04,
            bottom: size * .14,
            child: Transform.rotate(
              angle: .1,
              child: device(Icons.phone_android_rounded),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              color: colors.onPrimary,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sources(ThemeData theme, bool busy) => ListView(
    key: const ValueKey('quick-start-sources'),
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
    children: [
      Text('选择歌曲来源', style: theme.textTheme.headlineSmall),
      const SizedBox(height: 6),
      Text('连接一个音乐库，之后可继续添加。', style: theme.textTheme.bodyMedium),
      if (widget.app.busy)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('音乐库正在后台处理，可继续下一步。'),
        ),
      const SizedBox(height: 24),
      ...musicSourceOptions.map((option) {
        final connected = widget.app.sources.any((s) => s.kind == option.kind);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card.filled(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              leading: MusicSourceIcon(kind: option.kind, size: 52),
              title: Text(
                option.title,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
              ),
              subtitle: Text(option.description),
              trailing: Icon(
                connected ? Icons.check_circle : Icons.chevron_right,
                color: connected ? theme.colorScheme.primary : null,
              ),
              enabled: !busy,
              onTap: busy
                  ? null
                  : () => option.kind == SourceKind.local
                        ? _localSource()
                        : _runSource(() => widget.onConnect(option.kind)),
            ),
          ),
        );
      }),
      if (widget.app.sources.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '已接入 ${widget.app.sources.length} 个音乐来源',
            style: theme.textTheme.bodySmall,
          ),
        ),
    ],
  );

  Widget _penpal(ThemeData theme) => ListView(
    key: const ValueKey('quick-start-penpal'),
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
    children: [
      Icon(
        Icons.mark_email_unread_outlined,
        size: 44,
        color: theme.colorScheme.primary,
      ),
      const SizedBox(height: 16),
      Text('念念不忘，必有回响', style: theme.textTheme.headlineSmall),
      const SizedBox(height: 6),
      Text(
        'LLM 增强 · 音乐笔友与角色书信',
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        '选择或创建一位音乐笔友，让 TA 从你的收藏中分享旋律，'
        '用来信、聊天和留言回应，延续你们的相处。',
      ),
      const SizedBox(height: 16),
      RpUserProfileCard(app: widget.app),
      const SizedBox(height: 12),
      const Text('填写兼容 Chat Completions 的接口、模型和密钥，再选择笔友并开启增强。也可稍后配置。'),
      const SizedBox(height: 20),
      LlmRecommendationSettings(
        app: widget.app,
        disabled: _saving,
        onBusyChanged: (busy) {
          if (mounted) setState(() => _llmBusy = busy);
        },
      ),
      const SizedBox(height: 16),
      Text(
        '模型增强会发送候选歌曲信息、角色设定、个人资料及按设置引用的记忆；'
        '聊天和留言还会发送对应内容。不发送音频或音源登录凭据，服务可能收费。'
        '不开启也可使用全部音乐播放功能。',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );

  Widget _api(ThemeData theme) => Form(
    key: _apiForm,
    child: ListView(
      key: const ValueKey('quick-start-api'),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      children: [
        Text('其他 API 配置', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text('可保留默认设置。', style: theme.textTheme.bodyMedium),
        const SizedBox(height: 24),
        TextFormField(
          controller: _quote,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: '每日一言 API',
            prefixIcon: const Icon(Icons.format_quote_outlined),
            helperText: '留空恢复默认；需为 HTTPS JSON 接口',
            suffixIcon: IconButton(
              tooltip: '恢复默认每日一言 API',
              icon: const Icon(Icons.restart_alt),
              onPressed: () =>
                  setState(() => _quote.text = ApiSettings.defaultQuoteUrl),
            ),
          ),
          validator: _validateQuote,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _mirror,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: 'GitHub 加速 API',
            prefixIcon: const Icon(Icons.cloud_download_outlined),
            helperText: '用于更新检查及下载；留空恢复默认',
            suffixIcon: IconButton(
              tooltip: '恢复默认 GitHub 加速 API',
              icon: const Icon(Icons.restart_alt),
              onPressed: () => setState(
                () => _mirror.text = ApiSettings.defaultGitHubMirror,
              ),
            ),
          ),
          validator: _validateMirror,
        ),
      ],
    ),
  );

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onFinish();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setAppearance(Future<void> Function() change) async {
    if (_saving || _appearanceBusy) return;
    setState(() => _appearanceBusy = true);
    try {
      await change();
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _appearanceBusy = false);
    }
  }

  Widget _appearanceChoice({
    required String title,
    required String subtitle,
    required Widget leading,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: leading,
      title: Text(title),
      subtitle: Text(subtitle),
      selected: selected,
      selectedColor: colors.onSurface,
      trailing: SylphyIcon(
        selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: selected ? colors.primary : colors.onSurfaceVariant,
      ),
      onTap: _saving || _appearanceBusy ? null : onTap,
    );
  }

  Widget _appearanceGroup(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      SylphyAdaptiveCard(
        materialFilled: true,
        child: Column(children: children),
      ),
      const SizedBox(height: 16),
    ],
  );

  Widget _style(ThemeData theme) => ListView(
    key: const ValueKey('quick-start-style'),
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
    children: [
      Text('个性化外观', style: theme.textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text('选择喜欢的界面、图标和材质，之后也可以随时调整。',
          style: theme.textTheme.bodyMedium),
      const SizedBox(height: 24),
      Text('界面风格', style: theme.textTheme.titleMedium),
      const SizedBox(height: 10),
      for (final style in [
        if (UiStyleAvailability.miuixAvailable) UiStyle.miuix,
        UiStyle.material3,
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SylphyAdaptiveCard(
            materialFilled: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: _saving || _appearanceBusy ? null : () =>
                  _setAppearance(() => widget.app.appearance.setUiStyle(style)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _StylePreview(miuix: style == UiStyle.miuix),
                    const SizedBox(width: 16),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(style == UiStyle.miuix ? 'Miuix' : 'Material 3',
                            style: theme.textTheme.titleLarge),
                        const SizedBox(height: 6),
                        Text(style == UiStyle.miuix
                            ? '柔和分组与悬浮导航'
                            : '清晰色阶与标准 Material 导航'),
                      ],
                    )),
                    const SizedBox(width: 8),
                    SylphyIcon(
                      UiStyleAvailability.effective(widget.app.appearance.uiStyle) == style
                          ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      color: UiStyleAvailability.effective(widget.app.appearance.uiStyle) == style
                          ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      _appearanceGroup('图标风格', [
        for (final family in UiIconFamily.values)
          _appearanceChoice(
            title: switch (family) {
              UiIconFamily.material => 'Material',
              UiIconFamily.cupertino => 'Cupertino',
              UiIconFamily.pui => 'PUI',
              UiIconFamily.miui => 'MIUI',
            },
            subtitle: switch (family) {
              UiIconFamily.material => '经典 Material 图标',
              UiIconFamily.cupertino => '类苹果风格图标',
              UiIconFamily.pui => '双色实心图标',
              UiIconFamily.miui => 'Miuix 矢量图标',
            },
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final glyph in const [
                  Icons.home_outlined,
                  Icons.library_music_outlined,
                  Icons.favorite_outline,
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: SylphyIcon(glyph, family: family, size: 19),
                  ),
              ],
            ),
            selected: widget.app.appearance.iconFamily == family,
            onTap: () => _setAppearance(
              () => widget.app.appearance.setIconFamily(family),
            ),
          ),
      ]),
      if (UiStyleAvailability.miuixAvailable)
        _appearanceGroup('材质', [
          for (final material in UiSurfaceMaterial.values)
            _appearanceChoice(
              title: switch (material) {
                UiSurfaceMaterial.standard => '标准',
                UiSurfaceMaterial.liquidGlass => 'Liquid Glass',
                UiSurfaceMaterial.hyperGlass => 'Hyper Glass',
                UiSurfaceMaterial.softGlass => '柔光玻璃',
              },
              subtitle: switch (material) {
                UiSurfaceMaterial.standard => '清晰的实色表面',
                UiSurfaceMaterial.liquidGlass => '液态玻璃质感',
                UiSurfaceMaterial.hyperGlass => '轻透玻璃质感',
                UiSurfaceMaterial.softGlass => '柔和的磨砂质感',
              },
              leading: _MaterialPreview(material: material),
              selected: widget.app.appearance.surfaceMaterial == material,
              onTap: () => _setAppearance(
                () => widget.app.appearance.setSurfaceMaterial(material),
              ),
            ),
        ]),
    ],
  );

  Widget _buttons(bool busy) {
    if (_step == 6) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: busy ? null : _finish,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(busy ? '正在保存…' : '开始使用'),
                if (!busy) ...[
                  const SizedBox(width: 10),
                  const SylphyIcon(Icons.arrow_forward_rounded, size: 20),
                ],
              ],
            ),
          ),
        ],
      );
    }
    if (_step < 5) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OutlinedButton(
                onPressed: busy ? null : () => _go(_step - 1),
                child: const Text('上一步'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : () => _go(_step + 1),
                  child: Text(switch (_step) {
                    2 => '下一步：音乐来源',
                    3 => '下一步：音乐笔友',
                    _ => '下一步：其他 API',
                  }),
                ),
              ),
            ],
          ),
          if (_step == 4)
            TextButton(
              onPressed: busy ? null : () => _go(5),
              child: const Text('稍后配置，继续'),
            ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            OutlinedButton(
              onPressed: busy ? null : () => _go(4),
              child: const Text('上一步'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: busy ? null : () => _complete(saveApi: true),
                child: Text(busy ? '正在保存…' : '完成设置'),
              ),
            ),
          ],
        ),
        TextButton(
          onPressed: busy ? null : () => _complete(),
          child: const Text('跳过其他 API，完成设置'),
        ),
      ],
    );
  }
}

class _StylePreview extends StatelessWidget {
  const _StylePreview({required this.miuix});
  final bool miuix;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 86, height: 116,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Align(alignment: Alignment.centerLeft, child: Container(
            width: 35, height: 5, decoration: BoxDecoration(
              color: colors.onSurface, borderRadius: BorderRadius.circular(4),
            ),
          )),
          const SizedBox(height: 8),
          for (var i = 0; i < 2; i++) ...[
            Container(height: 23, decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(miuix ? 9 : 5),
            ), child: Row(children: [
              const SizedBox(width: 5),
              Icon(Icons.music_note_rounded, size: 13, color: colors.primary),
              const SizedBox(width: 4),
              Expanded(child: Container(height: 3, color: colors.onSurfaceVariant)),
              const SizedBox(width: 5),
            ])),
            const SizedBox(height: 4),
          ],
          const Spacer(),
          Container(
            margin: EdgeInsets.symmetric(horizontal: miuix ? 3 : 0),
            height: 15,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(miuix ? 20 : 3),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              Icon(Icons.home_rounded, size: 10, color: colors.onPrimaryContainer),
              Icon(Icons.library_music_rounded, size: 10, color: colors.onPrimaryContainer),
              Icon(Icons.person_rounded, size: 10, color: colors.onPrimaryContainer),
            ]),
          ),
        ],
      ),
    );
  }
}

/// A small preview of the shared route-local material renderer. Actual
/// floating navigation may use its own captured backdrop.
class _MaterialPreview extends StatelessWidget {
  const _MaterialPreview({required this.material});
  final UiSurfaceMaterial material;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 64,
          height: 42,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.primary, colors.tertiaryContainer],
                  ),
                ),
              ),
              Center(
                child: SylphyGlassSurface(
                  enabled: material != UiSurfaceMaterial.standard,
                  materialOverride: material,
                  radius: 12,
                  child: Container(
                    width: 48,
                    height: 26,
                    decoration: BoxDecoration(
                      color: material == UiSurfaceMaterial.standard
                          ? colors.surfaceContainer : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final icon in const [
                          Icons.home_outlined, Icons.music_note_rounded,
                        ])
                          SylphyIcon(icon, size: 13, color: colors.onSurface),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A single native timeline stages the typography and the celebration.
class _WelcomeCompletion extends StatefulWidget {
  const _WelcomeCompletion({super.key});

  @override
  State<_WelcomeCompletion> createState() => _WelcomeCompletionState();
}

class _WelcomeCompletionState extends State<_WelcomeCompletion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _timeline.value = 1;
    } else if (!_started) {
      _started = true;
      _timeline.forward();
    }
  }

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  Widget _reveal(
    Widget child,
    double start,
    double end, {
    double distance = 20,
    double initialScale = 1,
  }) => AnimatedBuilder(
    animation: _timeline,
    child: child,
    builder: (context, child) {
      final t = Interval(start, end, curve: Curves.easeOutCubic)
          .transform(_timeline.value);
      final scale = initialScale + (1 - initialScale) * t;
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, distance * (1 - t)),
          child: Transform.scale(scale: scale, child: child),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _reveal(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SylphyIcon(Icons.check_circle_rounded,
                            size: 20, color: colors.primary),
                        const SizedBox(width: 8),
                        Text(
                          '设置完成',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    0, .15, distance: 12,
                  ),
                  const SizedBox(height: 32),
                  _reveal(
                    Text(
                      '欢迎使用',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),
                    .08, .28,
                  ),
                  const SizedBox(height: 10),
                  _reveal(
                    Text(
                      '风灵音乐',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        letterSpacing: 3,
                      ),
                    ),
                    .18, .43, distance: 30, initialScale: .86,
                  ),
                  const SizedBox(height: 24),
                  _reveal(
                    Container(
                      width: 40,
                      height: 3,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: .65),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    .34, .48, distance: 0, initialScale: .4,
                  ),
                  const SizedBox(height: 20),
                  _reveal(
                    Text(
                      '念念不忘，必有回响。',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.6,
                        letterSpacing: 1,
                      ),
                    ),
                    .36, .57, distance: 12,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!MediaQuery.disableAnimationsOf(context))
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _WelcomeConfetti(
                  _timeline, colors.primary, colors.tertiary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Two staggered side bursts, with gravity and fading. Coordinates scale
/// with the actual viewport; only the particle overlay repaints each frame.
class _WelcomeConfetti extends CustomPainter {
  _WelcomeConfetti(this.timeline, this.primary, this.tertiary)
      : super(repaint: timeline);

  final Animation<double> timeline;
  final Color primary, tertiary;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = timeline.value;
    if (progress < .40 || progress >= 1 ||
        size.width <= 0 || size.height <= 0) return;
    final random = math.Random(2026);
    final colors = [
      primary, tertiary,
      const Color(0xffefb85a),
      const Color(0xffdd83ac),
      const Color(0xff7bbca4),
    ];
    final paint = Paint();
    final unit = math.min(size.width, size.height).clamp(200.0, 700.0).toDouble();
    for (var i = 0; i < 72; i++) {
      final left = i.isEven;
      final delay = random.nextDouble() * .12 + (left ? 0 : .04);
      final lifetime = (progress - .40 - delay) / (.60 - delay);
      final vx = (.22 + random.nextDouble() * .78) * unit;
      final vy = (.65 + random.nextDouble() * .85) * unit;
      final spin = (random.nextDouble() * 8 + 3) * (left ? 1 : -1);
      final initialAngle = random.nextDouble() * math.pi * 2;
      final particleSize = 3 + random.nextDouble() * 4;
      if (lifetime < 0 || lifetime >= 1) continue;
      final t = lifetime * 1.5;
      final x = (left ? size.width * .06 : size.width * .94) +
          (left ? vx : -vx) * t;
      final y = size.height * .72 - vy * t + unit * .62 * t * t;
      final fade = ((1 - lifetime) * 3.5).clamp(0.0, 1.0).toDouble();
      paint.color = colors[i % colors.length].withValues(alpha: fade * .92);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(initialAngle + spin * t);
      if (i % 5 == 0) {
        canvas.drawCircle(Offset.zero, particleSize * .5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero,
                width: particleSize, height: particleSize * 1.65),
            const Radius.circular(1),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _WelcomeConfetti oldDelegate) =>
      timeline != oldDelegate.timeline || primary != oldDelegate.primary ||
      tertiary != oldDelegate.tertiary;
}
