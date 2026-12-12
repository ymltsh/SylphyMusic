import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/openlist_lite.dart';
import 'settings_controls.dart';
import 'design_system/adaptive_collapsing_chrome.dart';

class OpenListLiteSettingsPage extends StatefulWidget {
  const OpenListLiteSettingsPage({super.key, required this.setEnabled});

  final Future<void> Function(bool) setEnabled;

  @override
  State<OpenListLiteSettingsPage> createState() =>
      _OpenListLiteSettingsPageState();
}

class _OpenListLiteSettingsPageState extends State<OpenListLiteSettingsPage> {
  String _mode = 'smart';
  bool _enabled = true;
  bool _running = false;
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  String _message(Object error) {
    if (error is PlatformException) {
      final message = error.message ?? '';
      if (message.contains('EADDRINUSE') ||
          message.contains('Address already in use')) {
        return 'OpenList 端口被占用，请重试';
      }
      if (message.isNotEmpty && !message.contains('Exception')) return message;
    }
    return 'OpenList 操作失败，请重试';
  }

  Future<void> _refresh({bool preserveError = false}) async {
    if (!preserveError) {
      setState(() {
        _busy = true;
        _error = null;
      });
    }
    try {
      final status = await OpenListLite.status();
      if (!mounted) return;
      setState(() {
        _mode = status['mode'] == 'continuous' ? 'continuous' : 'smart';
        _running = status['running'] == true;
        _enabled = status['enabled'] != false;
        _busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _message(e);
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      _error = _message(e);
    }
    if (!mounted) return;
    await _refresh(preserveError: true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: sylphyGradientAppBar(
      leading: settingsBackButton(context),
      title: const Text('网盘管理'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const SettingsIcon(Icons.hub_outlined),
                title: const Text('内置 OpenList'),
                subtitle: Text(
                  _busy
                      ? '处理中…'
                      : (!_enabled ? '已关闭' : (_running ? '运行中' : '待启动')),
                ),
                trailing: IconButton(
                  onPressed: _busy ? null : () => _refresh(),
                  icon: const SettingsIcon(Icons.refresh),
                  tooltip: '刷新状态',
                ),
              ),
              SwitchListTile(
                title: const Text('启用服务'),
                subtitle: const Text('关闭后暂停网盘播放和同步'),
                value: _enabled,
                onChanged: _busy
                    ? null
                    : (value) => _run(() => widget.setEnabled(value)),
              ),
              const Divider(height: 1),
              RadioGroup<String>(
                groupValue: _mode,
                onChanged: (value) {
                  if (!_busy && _enabled && value != null) {
                    _run(() => OpenListLite.setMode(value));
                  }
                },
                child: Column(
                  children: [
                    RadioListTile<String>(
                      title: const Text('智能运行（推荐）'),
                      subtitle: const Text('按需启动，空闲 3 分钟后停止'),
                      value: 'smart',
                      enabled: !_busy && _enabled,
                    ),
                    RadioListTile<String>(
                      title: const Text('持续运行'),
                      subtitle: const Text('保持运行，受系统后台限制'),
                      value: 'continuous',
                      enabled: !_busy && _enabled,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy || !_enabled
              ? null
              : () => _run(OpenListLite.openUi),
          icon: const SettingsIcon(Icons.open_in_browser),
          label: const Text('管理网盘'),
        ),
        const SizedBox(height: 12),
        ListTile(
          title: const Text('WebDAV 地址'),
          subtitle: const Text(OpenListLite.webDavUrl),
          trailing: IconButton(
            icon: const SettingsIcon(Icons.copy),
            tooltip: '复制地址',
            onPressed: () => Clipboard.setData(
              const ClipboardData(text: OpenListLite.webDavUrl),
            ),
          ),
        ),
        ListTile(
          title: const Text('查看初始管理员密码'),
          subtitle: const Text('账号：admin'),
          trailing: const SettingsIcon(Icons.lock_outline),
          onTap: _busy
              ? null
              : () => _run(() async {
                  final password = await OpenListLite.adminPassword();
                  if (!context.mounted) return;
                  await showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('初始管理员密码'),
                      content: SelectableText(
                        '账号：admin\n初始密码：$password\n已修改密码时，请使用新密码。',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Clipboard.setData(
                            const ClipboardData(text: 'admin'),
                          ),
                          child: const Text('复制账号'),
                        ),
                        TextButton(
                          onPressed: () =>
                              Clipboard.setData(ClipboardData(text: password)),
                          child: const Text('复制密码'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('关闭'),
                        ),
                      ],
                    ),
                  );
                }),
        ),
        ListTile(
          title: const Text('WebDAV 默认账号'),
          subtitle: const SelectableText(
            '账号：sylphy\n初始密码：sylphy',
          ),
          trailing: Wrap(
            children: [
              IconButton(
                tooltip: '复制账号',
                icon: const SettingsIcon(Icons.person_outline),
                onPressed: () => Clipboard.setData(
                  const ClipboardData(text: OpenListLite.webDavUsername),
                ),
              ),
              IconButton(
                tooltip: '复制初始密码',
                icon: const SettingsIcon(Icons.copy),
                onPressed: () => Clipboard.setData(
                  const ClipboardData(text: OpenListLite.webDavPassword),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            '添加网盘后，在「音乐源管理」选择 OpenList 和音乐目录。',
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
  );
}
