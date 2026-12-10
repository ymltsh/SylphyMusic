import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import 'penpal_cards_page.dart';
import 'penpal_memory_page.dart';
import 'settings_controls.dart';
import 'settings_page.dart';

class LlmRecommendationSettings extends StatefulWidget {
  const LlmRecommendationSettings({
    super.key,
    required this.app,
    this.disabled = false,
    this.onBusyChanged,
  });
  final SylphyApp app;
  final bool disabled;
  final ValueChanged<bool>? onBusyChanged;

  @override
  State<LlmRecommendationSettings> createState() =>
      _LlmRecommendationSettingsState();
}

class _LlmRecommendationSettingsState extends State<LlmRecommendationSettings> {
  SylphyApp get app => widget.app;
  bool _saving = false;
  bool get _locked => _saving || widget.disabled;

  Future<void> _act(Future<void> Function() action) async {
    if (_locked) return;
    setState(() => _saving = true);
    widget.onBusyChanged?.call(true);
    try {
      await action();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('保存推荐设置失败，请稍后重试')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        widget.onBusyChanged?.call(false);
      }
    }
  }

  Future<void> _toggle(bool value) => _act(() async {
    if (value) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('开启 LLM 增强推荐？'),
          content: const Text(
            '候选歌曲信息、有限的收听统计和个人资料会发送给所配置的模型；'
            '按设置还会发送角色记忆与已保存观点，聊天会发送输入内容。'
            '不自动发送音源地址、账号或音频文件。服务可能收费。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('开启增强'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    await app.apiSettings.setLlmEnabled(value);
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app.apiSettings, app.apiSettings.cards]),
    builder: (context, _) {
      final enabled = app.apiSettings.llmEnabled;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsGroup(
            title: '模型增强',
            children: [
              SwitchListTile(
                key: const ValueKey('recommendation-llm-enabled'),
                title: const Text('启用增强推荐'),
                subtitle: Text(enabled ? '模型参与推荐；失败时回退基础推荐' : '开启后使用所配置的模型与笔友'),
                value: enabled,
                onChanged: _locked ? null : _toggle,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const SettingsIcon(Icons.hub_outlined),
                title: const Text('模型连接'),
                subtitle: Text(
                  '${app.apiSettings.llmModel} · 接口、密钥与连接测试',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const SettingsIcon(Icons.chevron_right),
                onTap: _locked
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SettingsPage.llmConnection(app: app),
                        ),
                      ),
              ),
              SettingsSelect<String>(
                key: const ValueKey('recommendation-llm-mode'),
                title: '参与方式',
                description: app.apiSettings.llmMode == 'lead'
                    ? '扩大候选范围，由模型选曲并写信'
                    : '重排基础候选并撰写推荐词',
                value: app.apiSettings.llmMode,
                labels: const {'assist': '辅助选曲', 'lead': '主导选曲'},
                onChanged: !enabled || _locked
                    ? null
                    : (value) {
                        if (value != app.apiSettings.llmMode) {
                          _act(() => app.apiSettings.setLlmMode(value));
                        }
                      },
              ),
              SettingsSelect<int>(
                key: const ValueKey('recommendation-llm-timeout'),
                icon: Icons.timer_outlined,
                title: '等待时间',
                description: '选曲与写信共用',
                value: app.apiSettings.llmTimeoutSeconds,
                labels: const {60: '60 秒', 90: '90 秒', 120: '120 秒'},
                onChanged: !enabled || _locked
                    ? null
                    : (value) => _act(
                        () => app.apiSettings.setLlmTimeoutSeconds(value),
                      ),
              ),
              if (_saving) const LinearProgressIndicator(),
            ],
          ),
          SettingsGroup(
            title: '音乐笔友',
            children: [
              ListTile(
                key: const ValueKey('recommendation-llm-user-prompt'),
                leading: const SettingsIcon(Icons.badge_outlined),
                title: const Text('音乐笔友与角色卡'),
                subtitle: Text(
                  '当前：${app.apiSettings.cards.activeName} · 管理角色与提示词',
                ),
                trailing: const SettingsIcon(Icons.chevron_right),
                onTap: _locked
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PenpalCardsPage(app: app),
                        ),
                      ),
              ),
              ListTile(
                leading: const SettingsIcon(Icons.auto_stories_outlined),
                title: const Text('记忆与相处'),
                trailing: const SettingsIcon(Icons.chevron_right),
                onTap: _locked
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PenpalMemoryPage(app: app),
                        ),
                      ),
              ),
            ],
          ),
        ],
      );
    },
  );
}
