import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/models.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_endpoints.dart';
import '../plugins/plugin_store.dart';
import '../plugins/plugin_distribution.dart';
import '../plugins/plugin_extension_points.dart';
import 'plugin_configuration_dialog.dart';
import 'plugin_tools_page.dart';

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
    'sources.endpoint.route' => '在逐地址授权后切换原生音乐源的读取连接',
    'sources.provide' => '提供独立的音乐源、曲库及媒体地址',
    'sources.endpoint.probe' => '使用已授权音乐源凭据探测单独批准的地址，不读取凭据内容',
    'library.read' => '读取曲库歌曲及其元数据',
    'player.components' => '在用户添加的播放页组件中提供内容',
    'player.read' => '读取当前播放状态及队列',
    'player.control' => '控制播放、音量、进度、播放模式及队列',
    'playlists.read' => '读取歌单与收藏的名称及条目',
    'playlists.write' => '创建本地歌单及其初始条目',
    'playlists.edit' => '重命名本地歌单、追加和移除歌单条目',
    'favorites.read' => '查询本地收藏状态',
    'favorites.write' => '添加或取消本地收藏（不写云端）',
    'lyrics.provide' => '在用户选择后接收歌曲信息并提供缺失歌词',
    'lyrics.transform' => '在用户选择后读取并修改歌词展示内容',
    'lyrics.read' => '读取歌曲歌词，可能触发现有歌词获取服务',
    'artwork.read' => '读取缓存中的专辑封面图片内容',
    'tasks.schedule' => '在应用进程存活期间执行延迟及周期任务，可触发已授权操作',
    'storage.readwrite' => '读写此插件独立的本地数据（非加密）',
    'network.access' => '访问任意 HTTP / HTTPS 地址（包括局域网），可发送插件获得的数据',
    _ => id,
  };

  Future<void> _install() async {
    final result = await FilePicker.pickFiles(type: FileType.any);
    if (result.isEmpty) return;
    if (result.length != 1) {
      throw const FormatException('请一次选择一个插件包');
    }
    final path = result.single.path;
    if (path == null || !mounted) return;
    final package = await PluginPackage.read(path);
    await _approvePackage(package);
  }

  Future<void> _approvePackage(PluginPackage package, {DownloadedPlugin? remote}) async {
    if (!mounted || !service.enabled) return;
    final manifest = package.manifest;
    final existing = service.installed.where((item) => item.id == manifest.id).firstOrNull;
    final approved = await _confirm(
      existing == null ? '安装并授权插件' : '替换并重新授权插件',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(manifest.name),
          Text('ID：' + manifest.id),
          Text('版本：' + manifest.version),
          if (manifest.sourceProviders.isNotEmpty)
            Text('音源提供者：' + manifest.sourceProviders.values.join('、')),
          if (manifest.playerComponents.isNotEmpty) ...[
            Text('播放页组件：' + manifest.playerComponents.values.map((item) => item.label).join('、')),
            const Text('启用后，引用相同插件 ID 和组件 ID 的布局可调用此版本。'),
          ],
          if (remote != null) ...[
            const Text('下载来源：'),
            SelectableText(remote.origin.toString()),
            SelectableText('包 SHA-256：' + remote.packageDigest),
            Text(remote.catalogVerified ? '与所选仓库索引摘要一致（不代表发布者认证）' : '直接下载，未通过仓库摘要比对'),
          ],
          if (!manifest.ui.isEmpty)
            Text('工具入口：' + [...manifest.ui.pages.values, for (final id in manifest.ui.shortcuts) manifest.commands[id]!].join('、')),
          if (existing != null) ...[
            Text('原版本：' + existing.manifest.version),
            const Text('替换后停用，保留上一版本。此 ID 的私有数据及既有资源授权将保留；请确认新代码可信。'),
          ],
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
      existing == null ? '授权并安装' : '授权并替换',
    );
    if (approved && mounted && service.enabled) {
      if (existing == null) {
        await service.install(package);
      } else {
        await service.replace(existing, package);
      }
    }
  }

  Future<String?> _urlDialog(String title) async {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (text) => value = text,
          decoration: const InputDecoration(labelText: 'HTTPS 地址'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, value.trim()), child: const Text('获取')),
        ],
      ),
    );
  }

  Future<void> _remoteInstall() async {
    final url = await _urlDialog('从链接安装插件');
    if (url == null || !mounted || !service.enabled) return;
    final remote = await service.fetchPackage(url);
    await _approvePackage(remote.package, remote: remote);
  }

  Future<void> _browseCatalog() async {
    final url = await _urlDialog('打开第三方插件仓库');
    if (url == null || !mounted || !service.enabled) return;
    final catalog = await service.fetchCatalog(url);
    if (!mounted || !service.enabled) return;
    final release = await showDialog<PluginRelease>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(catalog.name),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(catalog.origin.toString()),
                const Text('第三方仓库内容未经官方审核。'),
                if (catalog.releases.isEmpty) const Text('没有插件。'),
                for (final release in catalog.releases)
                  ListTile(
                    title: Text(release.name + ' · ' + release.version),
                    subtitle: Text(release.id + '\n' + release.description),
                    enabled: release.apiVersion == pluginApiVersion &&
                        !service.installed.any((p) => p.id == release.id &&
                            p.manifest.version == release.version),
                    trailing: const Icon(Icons.download_outlined),
                    onTap: () => Navigator.pop(dialogContext, release),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('关闭')),
        ],
      ),
    );
    if (release == null || !mounted || !service.enabled) return;
    final remote = await service.fetchPackage(release.url.toString(), release: release);
    await _approvePackage(remote.package, remote: remote);
  }

  Future<void> _selectExtension(PluginExtensionPoint point) async {
    final candidates = service.extensionCandidates(point);
    final selected = service.selectedExtension(point);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(point.label),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, ''),
            child: const Text('原生行为（不使用插件）'),
          ),
          for (final item in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, item.id),
              child: Text(item.manifest.name + (identical(item, selected) ? ' · 当前选择' : '')),
            ),
          if (candidates.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('没有符合条件且正在运行的插件。')),
        ],
      ),
    );
    if (result == null || !mounted || !service.enabled) return;
    final candidate = candidates.where((item) => item.id == result).firstOrNull;
    if (result.isNotEmpty && candidate == null) return;
    await service.selectExtension(point, candidate);
  }

  Future<void> _addProviderSource(InstalledPlugin plugin, String id, String label) async {
    var name = label;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('添加音源 · ' + label),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('由 ' + plugin.manifest.name + ' 提供曲库及媒体地址。请确认插件可信。更换账号或音乐库时请新建音源。停用插件后，已索引歌曲和缓存仍保留，在线读取不可用。'),
          TextFormField(initialValue: label, maxLength: 80,
            decoration: const InputDecoration(labelText: '音源名称'),
            onChanged: (value) => name = value),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, name), child: const Text('添加并同步')),
        ],
      ),
    );
    if (result == null || !mounted || !service.enabled) return;
    await service.addPluginSource(plugin, id, result);
  }

  Future<void> _configure(InstalledPlugin plugin) async {
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => PluginConfigurationDialog(plugin: plugin),
    );
    if (values != null && mounted && service.enabled) {
      await service.saveConfiguration(plugin, values);
    }
  }

  Future<void> _rollback(InstalledPlugin plugin) async {
    final previous = plugin.previous;
    if (previous == null) return;
    final approved = await _confirm(
      '回滚插件',
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('恢复版本：' + previous.manifest.version),
          const Text('恢复旧脚本、旧声明配置及以下权限；回滚后保持停用。私有存储和外部操作不会回滚。'),
          for (final permission in previous.manifest.permissions)
            Text('• ' + _permissionLabel(permission)),
          SelectableText('SHA-256：' + previous.digest),
        ],
      ),
      '确认回滚',
    );
    if (approved && mounted && service.enabled) await service.rollback(plugin);
  }

  Future<void> _addEndpoint(InstalledPlugin plugin) async {
    final sources = await service.endpointSources(plugin.id);
    if (!mounted || !service.enabled) return;
    if (sources.isEmpty) {
      throw StateError('没有已启用的远程音乐源');
    }
    final source = await showDialog<SourceProfile>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('选择音乐源'),
        children: [
          for (final source in sources)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, source),
              child: Text(source.name + ' · ' + source.kind.name),
            ),
        ],
      ),
    );
    if (source == null || !mounted || !service.enabled) return;
    var address = '';
    final raw = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('授权连接地址'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (value) => address = value,
          decoration: const InputDecoration(
            labelText: '完整 HTTP / HTTPS 地址',
            hintText: 'https://example.com/music',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, address),
            child: const Text('下一步'),
          ),
        ],
      ),
    );
    if (raw == null || !mounted || !service.enabled) return;
    final uri = parsePluginEndpoint(raw);
    final weakIdentity = source.kind == SourceKind.webdav ||
        source.kind == SourceKind.subsonic;
    final routing = plugin.manifest.permissions.contains(endpointRoutePermission);
    final approved = await _confirm(
      routing ? '允许使用凭据及临时读取路由？' : '允许使用音乐源凭据？',
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('插件：' + plugin.manifest.name),
          Text('音乐源：' + source.name),
          const Text('原地址：'),
          SelectableText(source.url),
          const Text('授权地址：'),
          SelectableText(uri.toString()),
          const SizedBox(height: 12),
          const Text('允许此插件请求应用使用该音乐源当前及后续更新的凭据访问上述地址。请确认它属于你信任的服务。插件不会获得密码或令牌内容。'),
          if (routing)
            const Text('允许插件将该来源的后续索引、播放、下载、封面与歌词读取临时指向此地址。写操作仍使用原地址。'),
          if (weakIdentity)
            const Text('此协议无法证明服务器稳定身份。你必须确认两个地址对应同一账号及音乐目录。'),
          if (uri.scheme == 'http')
            const Text('此地址使用明文 HTTP，网络中间方可能读取认证信息。'),
        ],
      ),
      '确认授权',
    );
    if (approved && mounted && service.enabled) {
      await service.grantEndpoint(plugin.id, source, uri, allowRouting: routing);
    }
  }

  Future<void> _manageEndpoints(InstalledPlugin plugin) async {
    final grants = await service.endpointGrants(plugin.id);
    if (!mounted || !service.enabled) return;
    final choice = await showDialog<EndpointGrant>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('端点授权'),
        children: [
          if (grants.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('尚无授权地址。'),
            ),
          for (final grant in grants)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, grant),
              child: Text(grant.endpoint.toString() + (grant.allowRouting ? ' · 可路由' : ' · 仅探测') + '\n点击撤销'),
            ),
        ],
      ),
    );
    if (choice == null || !mounted || !service.enabled) return;
    if (await _confirm(
      '撤销端点授权',
      SelectableText(choice.endpoint.toString()),
      '撤销',
    ) && mounted && service.enabled) {
      await service.revokeEndpoint(plugin.id, choice);
    }
  }

  Future<void> _showDiagnostics(InstalledPlugin plugin) async {
    final entries = service.diagnostics(plugin.id);
    final events = service.registeredEvents(plugin.id);
    final hooks = service.registeredHooks(plugin.id);
    final providers = service.registeredProviders(plugin.id);
    final lines = [
      '事件：' + events.join(', '),
      'Hook：' + hooks.join(', '),
      'Provider：' + providers.join(', '),
      '',
      for (final entry in entries)
        '${entry.time.toLocal()} [${entry.level}] '
        '${entry.guest ? 'plugin' : 'host'}: ${entry.message}',
    ];
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(plugin.manifest.name + ' · 诊断'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Text(lines.join('\n')),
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
                  for (final point in PluginExtensionPoint.values)
                    ListTile(
                      title: Text(point.label),
                      subtitle: Text(service.selectedExtension(point) == null
                          ? '原生行为'
                          : service.selectedExtension(point)!.manifest.name +
                              (service.hasActiveExtension(point) ? '' : ' · 当前不可用，使用原生行为')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _busy ? null : () => _act(() => _selectExtension(point)),
                    ),
                  if (service.uiPlugins.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.extension_outlined),
                      title: const Text('插件工具'),
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(builder: (_) => PluginToolsPage(service: service)),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _act(_install),
                    icon: const Icon(Icons.add),
                    label: const Text('安装或更新本地插件'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _act(_remoteInstall),
                    icon: const Icon(Icons.link),
                    label: const Text('从链接安装或更新'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _act(_browseCatalog),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('打开第三方插件仓库'),
                  ),
                  const Text('支持 .sylphyplugin 包；远程安装仍需确认权限。'),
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
                          if (plugin.manifest.configuration.isNotEmpty)
                            ListTile(
                              title: const Text('插件配置'),
                              onTap: _busy ? null : () => _act(() => _configure(plugin)),
                            ),
                          if (plugin.previous != null)
                            ListTile(
                              title: const Text('回滚版本'),
                              subtitle: Text(plugin.previous!.manifest.version),
                              onTap: _busy ? null : () => _act(() => _rollback(plugin)),
                            ),
                          if (plugin.manifest.permissions.contains(endpointProbePermission)) ...[
                            ListTile(
                              title: const Text('添加端点授权'),
                              subtitle: const Text('授权指定音乐源使用凭据访问指定地址'),
                              onTap: _busy ? null : () => _act(
                                () => _addEndpoint(plugin),
                              ),
                            ),
                            ListTile(
                              title: const Text('查看和撤销端点授权'),
                              onTap: _busy ? null : () => _act(
                                () => _manageEndpoints(plugin),
                              ),
                            ),
                          ],
                          if (service.running(plugin.id)) ...[
                            for (final provider in plugin.manifest.sourceProviders.entries)
                              ListTile(
                                leading: const Icon(Icons.library_music_outlined),
                                title: Text('添加音源 · ' + provider.value),
                                subtitle: const Text('使用此插件的音乐库'),
                                onTap: _busy ? null : () => _act(() => _addProviderSource(plugin, provider.key, provider.value)),
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text('事件：' + service.registeredEvents(plugin.id).length.toString() +
                                  ' · Hook：' + service.registeredHooks(plugin.id).length.toString() +
                                  ' · Provider：' + service.registeredProviders(plugin.id).length.toString()),
                            ),
                            for (final command in plugin.manifest.commands.entries)
                              if (service.hasCommand(plugin.id, command.key))
                              ListTile(
                                title: Text(command.value),
                                trailing: const Icon(Icons.play_arrow),
                                onTap: _busy ? null : () => _act(
                                  () => _run(plugin, command.key),
                                ),
                              ),
                          ],
                          ListTile(
                            title: const Text('诊断与扩展注册'),
                            onTap: _busy ? null : () => _act(
                              () => _showDiagnostics(plugin),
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
