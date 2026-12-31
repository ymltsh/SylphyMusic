import 'package:flutter/material.dart';

import '../services/launcher_icon_service.dart';
import '../services/api_settings.dart';
import 'settings_controls.dart';

/// Uses installed Android aliases as the source of truth; preview is local.
class LauncherIconPicker extends StatefulWidget {
  const LauncherIconPicker({
    super.key,
    this.service = const LauncherIconService(),
    this.apiSettings,
  });

  final LauncherIconService service;
  final ApiSettings? apiSettings;

  @override
  State<LauncherIconPicker> createState() => _LauncherIconPickerState();
}

class _IconCopy {
  const _IconCopy(this.tag, this.story, [this.inspiration]);

  final String tag;
  final String story;
  final String? inspiration;
}

class _LauncherIconPickerState extends State<LauncherIconPicker> {
  static const _copy = <String, _IconCopy>{
    '风动晨雾': _IconCopy('默认 · 晨光', '晨雾中的风，轻轻唤醒旋律。'),
    '微风与低音': _IconCopy('自由之风', '风起之时，故事与旋律一起出发。', '《Genshin Impact》· 微风与少年'),
    '高气压': _IconCopy('轻盈 · 音浪', '气压正在升高，下一阵音浪即将抵达。'),
    '春风拂面': _IconCopy('自然 · 春日', '春风有信，音符有期。'),
    '杨柳依依': _IconCopy('柔和 · 春意', '杨柳依依，旋律随风轻轻摇曳。'),
    '吹响！上低音号': _IconCopy('青春 · 合奏', '四季流转，我们的合奏仍在继续。', '《吹响！上低音号》· 季节与音符'),
    '点阵白': _IconCopy('星辰 · 晨光', '三十三束火光，等待黎明点火。', 'Starship · 33 台猛禽发动机'),
    '点阵黑': _IconCopy('星辰 · 夜航', '三十三台引擎，向星海齐声轰鸣。', 'Starship · 33 台猛禽发动机'),
    '风精灵': _IconCopy('真挚 · 温柔', '有一位风精灵，悄悄住进了旋律里。', '《Mushoku Tensei》· Sylphy'),
  };

  late Future<LauncherIconSelection> _selection = widget.service.load();
  String? _previewId;
  String? _sylphyStyleId;
  String? _changingId;
  bool _showInspiration = false;
  bool _applyingCard = false;

  Future<void> _applyCharacter(bool venti) async {
    final name = venti ? '温迪' : '希露菲';
    final settings = widget.apiSettings;
    if (settings == null || _applyingCard) return;
    setState(() => _applyingCard = true);
    try {
      if (!mounted) return;
      final previousId = settings.activeCardId;
      final selected = await settings.cards.discover(
        venti ? 'venti' : 'sylphiette',
      );
      final unchanged = previousId == selected.id;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            persist: false,
            showCloseIcon: true,
            content: Text(
              unchanged
                  ? '当前已是${name}的提示词'
                  : settings.llmEnabled
                  ? '${name}已成为音乐笔友，新推荐将使用这张卡'
                  : '已应用${name}提示词，开启 LLM 后用于新推荐',
            ),
            duration: const Duration(seconds: 8),
            action: unchanged
                ? null
                : SnackBarAction(
                    label: '撤销',
                    onPressed: () async {
                      // Never undo a later edit made from another settings page.
                      if (settings.activeCardId != selected.id) return;
                      try {
                        await settings.cards.activate(previousId);
                      } catch (_) {
                        if (mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('撤销失败，请稍后重试')),
                          );
                      }
                    },
                  ),
          ),
        );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('角色提示词未能应用，请稍后重试')));
    } finally {
      if (mounted) setState(() => _applyingCard = false);
    }
  }

  String _name(String label) => label
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('（默认）', '')
      .replaceAll('(默认)', '');

  bool _isSylphy(LauncherIconOption option) => switch (_name(option.label)) {
    '风精灵' || '风精灵·风格二' => true,
    _ => false,
  };

  String _groupName(LauncherIconOption option) =>
      _isSylphy(option) ? '风精灵' : _name(option.label);

  _IconCopy _description(LauncherIconOption option) =>
      _copy[_groupName(option)] ??
      const _IconCopy('个性 · 自由', '为喜欢的音乐，选择喜欢的样子。');

  void _preview(LauncherIconOption option) {
    if (_changingId != null) return;
    setState(() {
      _previewId = option.id;
      if (_isSylphy(option)) _sylphyStyleId = option.id;
      _showInspiration = false;
    });
  }

  void _switchSylphyStyle(
    LauncherIconOption preview,
    List<LauncherIconOption> styles,
  ) {
    if (_changingId != null || styles.length < 2) return;
    final current = styles.indexWhere((style) => style.id == preview.id);
    final next = styles[(current + 1) % styles.length];
    setState(() {
      _previewId = next.id;
      _sylphyStyleId = next.id;
      // Keep the inspiration panel open while comparing the two styles.
    });
  }

  Future<void> _apply(LauncherIconOption option) async {
    if (_changingId != null) return;
    setState(() => _changingId = option.id);
    try {
      await widget.service.select(option.id);
      final selection = await widget.service.load();
      if (selection.selected != option.id) throw StateError('系统未完成图标切换，请重试');
      if (!mounted) return;
      setState(() {
        _selection = Future.value(selection);
        _previewId = option.id;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已切换为 ${_name(option.label)}')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('切换应用图标失败：$error')));
    } finally {
      if (mounted) setState(() => _changingId = null);
    }
  }

  Widget _iconImage(LauncherIconOption option, double size) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .22),
    child: Image.asset(
      option.preview,
      width: size,
      height: size,
      fit: BoxFit.cover,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(
        1,
        512,
      ),
      errorBuilder: (context, error, stackTrace) => SizedBox(
        width: size,
        height: size,
        child: const SettingsIcon(Icons.image_not_supported_outlined),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<LauncherIconSelection>(
    future: _selection,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return ListTile(
          leading: const SettingsIcon(Icons.error_outline),
          title: const Text('读取应用图标失败'),
          subtitle: Text('${snapshot.error}'),
          trailing: const SettingsIcon(Icons.refresh),
          onTap: () => setState(() => _selection = widget.service.load()),
        );
      }
      final data = snapshot.data;
      if (data == null) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (data.options.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Text('当前安装版本没有可用图标。'),
        );
      }

      final active = data.options.firstWhere(
        (option) => option.id == data.selected,
        orElse: () => data.options.first,
      );
      final preview = data.options.firstWhere(
        (option) => option.id == _previewId,
        orElse: () => active,
      );
      final copy = _description(preview);
      final isVenti = _name(preview.label) == '微风与低音';
      final isSylphy = _isSylphy(preview);
      final sylphyStyles = data.options
          .where(_isSylphy)
          .toList(growable: false);
      final sylphyChoice = sylphyStyles.isEmpty
          ? null
          : sylphyStyles.firstWhere(
              (option) => option.id == _sylphyStyleId,
              orElse: () => _isSylphy(active) ? active : sylphyStyles.first,
            );
      // Both aliases remain real launcher choices, but occupy a single grid
      // cell. The preview and current card still distinguish the exact style.
      final options = [
        for (final option in data.options)
          if (!_isSylphy(option))
            option
          else if (option.id == sylphyStyles.first.id)
            sylphyChoice!,
      ];
      final canSwitchStyle = isSylphy && sylphyStyles.length > 1;
      final sylphyStyleIndex =
          sylphyStyles.indexWhere((style) => style.id == preview.id) + 1;
      final canApplyCard = (isVenti || isSylphy) && widget.apiSettings != null;
      final isActive = preview.id == active.id;
      final colors = Theme.of(context).colorScheme;
      final textTheme = Theme.of(context).textTheme;

      return LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 600
              ? 4
              : constraints.maxWidth >= 450
              ? 3
              : 2;
          final content = Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'MAKE IT YOURS',
                  style: textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '风的形状',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '为音乐挑选一张面孔。\n每一阵风，都藏着一段小小的故事。',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      colors: [
                        colors.primary.withValues(alpha: .19),
                        colors.primary.withValues(alpha: .045),
                      ],
                    ),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: .28),
                    ),
                  ),
                  child: Semantics(
                    label: '当前桌面图标',
                    child: Row(
                      children: [
                        _iconImage(active, 76),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            _name(active.label),
                            textAlign: TextAlign.start,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SettingsIcon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '选择一阵风',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: options.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisExtent: 165,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final selected = preview.id == option.id;
                    final current = active.id == option.id;
                    final info = _description(option);
                    return AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: selected
                            ? colors.primary.withValues(alpha: .12)
                            : colors.surfaceContainerLow,
                        border: Border.all(
                          width: selected ? 1.7 : 1,
                          color: selected
                              ? colors.primary
                              : colors.outlineVariant,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _changingId == null
                              ? () => _preview(option)
                              : null,
                          borderRadius: BorderRadius.circular(18),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 16, 8, 9),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Center(child: _iconImage(option, 72)),
                                    const SizedBox(height: 10),
                                    Text(
                                      _groupName(option),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      info.tag,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: SettingsIcon(
                                    Icons.check_circle_rounded,
                                    size: 20,
                                    color: colors.primary,
                                  ),
                                ),
                              if (current)
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Text(
                                    '使用中',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A LITTLE STORY',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _groupName(preview),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        copy.story,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      if (copy.inspiration != null) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => setState(
                            () => _showInspiration = !_showInspiration,
                          ),
                          icon: SettingsIcon(
                            _showInspiration
                                ? Icons.expand_less
                                : Icons.auto_awesome,
                            size: 16,
                          ),
                          label: Text(_showInspiration ? '收起彩蛋' : '发现灵感彩蛋'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        if (_showInspiration) ...[
                          Text(
                            copy.inspiration!,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          if (canApplyCard) ...[
                            const SizedBox(height: 10),
                            Text(
                              isVenti ? '温迪 · 音乐笔友' : '希露菲 · 音乐笔友',
                              style: textTheme.labelLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isVenti
                                  ? '让吟游诗人的风，带来一点意外的好音乐。温迪会带着他的故事、俏皮与真心，为你选歌写信。'
                                  : '温柔，也有自己的主意。让希露菲带着原本的故事与性格，为你选歌写信。',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (canApplyCard || canSwitchStyle) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (canApplyCard)
                                  OutlinedButton.icon(
                                    onPressed: _applyingCard
                                        ? null
                                        : () => _applyCharacter(isVenti),
                                    icon: const SettingsIcon(
                                      Icons.auto_fix_high_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      _applyingCard ? '正在应用…' : '应用为音乐笔友',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                if (canSwitchStyle)
                                  Tooltip(
                                    message: '切换风精灵风格',
                                    child: OutlinedButton.icon(
                                      key: const ValueKey('sylphy-icon-style'),
                                      onPressed: _changingId != null
                                          ? null
                                          : () => _switchSylphyStyle(
                                              preview,
                                              sylphyStyles,
                                            ),
                                      icon: const SettingsIcon(
                                        Icons.swap_horiz_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        '风格 $sylphyStyleIndex/${sylphyStyles.length}',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: SingleChildScrollView(child: content)),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: isActive || _changingId != null
                            ? null
                            : () => _apply(preview),
                        icon: _changingId != null
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : SettingsIcon(
                                isActive
                                    ? Icons.check
                                    : Icons.app_shortcut_rounded,
                              ),
                        label: Text(
                          _changingId != null
                              ? '正在切换…'
                              : isActive
                              ? '当前桌面图标'
                              : '设为桌面图标',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
