import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../plugins/plugin_service.dart';
import '../plugins/plugin_store.dart';

class PluginSettingsPage extends StatefulWidget {
  const PluginSettingsPage({super.key, required this.service});
  final PluginService service;

  @override
  State<PluginSettingsPage> createState() => _PluginSettingsPageState();
}

class _PluginSettingsPageState extends State<PluginSettingsPage> {
  PluginService get service => widget.service;
  bool _busy = false;
  bool _switchBusy = false;

  Future<void> _toggleGlobal(bool value) async {
    if (_switchBusy) return;
    setState(() => _switchBusy = true);
    try {
      if (value && !await _confirm(
        '启用插件系统',
        const Text('插件为实验功能。开启后，已单独启用的插件可以运行。只使用信任的插件。'),
        '启用',
      )) return;
      if (!mounted) return;
      await service.setGlobalEnabled(value);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法保存插件开关，请检查设置。')),
      );
    } finally {
      if (mounted) setState(() => _switchBusy = false);
    }
  }

  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('插件操作失败，请检查文件、版本或运行状态。')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, Widget content, String label) async {
    if (!mounted) return false;
    return await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(label),
          ),
        ],
      ),
    ) ?? false;
  }

  String _permissionLabel(String id) => switch (id) {
    'sources.read' => '读取音乐源名称、类型、启用状态及远程地址',
    'storage.readwrite' => '读写此插件独立的本地数据（非加密）',
    'network.access' => '访问任意 HTTP / HTTPS 地址（包括局域网），可发送插件获得的数据',
    _ => id,
  };

  Future<void> _install() async {
    final result = await FilePicker.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    final package = await PluginPackage.read(path);
    if (!mounted) return;
    final manifest = package.manifest;
    final approved = await _confirm(
      '安装并授权插件',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(manifest.name),
          Text('ID：' + manifest.id),
          Text('版本：' + manifest.version),
          const SizedBox(height: 12),
          const Text('申请权限：'),
          if (manifest.permissions.isEmpty) const Text('无额外权限'),
          for (final permission in manifest.permissions)
            Text('• ' + _permissionLabel(permission)),
          const SizedBox(height: 12),
          const Text('仅安装信任来源的脚本。安装后仍需手动启用。'),
          const SizedBox(height: 8),
          SelectableText('SHA-256：' + package.digest),
        ],
      ),
      '授权并安装',
    );
    if (approved && mounted) await service.install(package);
  }

  Future<void> _run(InstalledPlugin plugin, String command) async {
    final result = await service.runCommand(plugin.id, command);
    if (!mounted || !service.enabled) return;
    final output = const JsonEncoder.withIndent('  ').convert(result);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(plugin.manifest.commands[command] ?? command),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: SelectableText(output.length > 8192
                ? output.substring(0, 8192) + '\n…（显示已截断）'
                : output),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('插件管理')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: SwitchListTile(
                    title: const Text('启用插件系统'),
                    subtitle: const Text('默认关闭；关闭后不加载脚本或执行插件命令。'),
                    value: service.enabled,
                    onChanged: _switchBusy || !service.ready ||
                            (_busy && !service.enabled)
                        ? null
                        : _toggleGlobal,
                  ),
                ),
                if (service.notice != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(service.notice!),
                  ),
                if (!service.ready || _busy || _switchBusy) const LinearProgressIndicator(),
                if (service.enabled) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _act(_install),
                    icon: const Icon(Icons.add),
                    label: const Text('安装本地插件'),
                  ),
                  const SizedBox(height: 8),
                  const Text('支持 .sylphyplugin JSON 包；当前仅提供实验 API。'),
                  if (service.installed.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('尚未安装插件'),
                    ),
                  for (final plugin in service.installed)
                    Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            title: Text(plugin.manifest.name),
                            subtitle: Text(
                              plugin.manifest.version + ' · ' +
                              (service.running(plugin.id) ? '运行中' :
                                service.failure(plugin.id) ??
                                (plugin.enabled ? '等待启动或已停止' : '已停用')),
                            ),
                            value: plugin.enabled,
                            onChanged: _busy ? null : (value) => _act(
                              () => service.setPluginEnabled(plugin.id, value),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(plugin.id),
                          ),
                          for (final permission in plugin.manifest.permissions)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(_permissionLabel(permission)),
                            ),
                          if (service.running(plugin.id))
                            for (final command in plugin.manifest.commands.entries)
                              ListTile(
                                title: Text(command.value),
                                trailing: const Icon(Icons.play_arrow),
                                onTap: _busy ? null : () => _act(
                                  () => _run(plugin, command.key),
                                ),
                              ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _busy ? null : () => _act(() async {
                                if (await _confirm(
                                  '卸载插件',
                                  Text('卸载 ' + plugin.manifest.name + '？'),
                                  '卸载',
                                )) await service.uninstall(plugin.id);
                              }),
                              child: const Text('卸载'),
                            ),
                          ),
                        ],
                      ),
                    ),
                ] else if (service.ready)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('插件系统已关闭。原有音乐源和播放功能不依赖插件。'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
