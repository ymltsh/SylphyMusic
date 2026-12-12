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
import 'plugin_marketplace_page.dart';
import 'plugin_package_export.dart';
import 'plugin_source_forms.dart';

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
      if (value &&
          !await _confirm(
            '启用插件系统',
            const Text('开启后，已启用的插件将运行。请只使用信任的插件。'),
            '启用',
          ))
        return;
      if (!mounted) return;
      await service.setGlobalEnabled(value);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法保存插件开关，请检查设置。')));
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('插件操作失败，请检查文件、版本或运行状态。')));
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
        ) ??
        false;
  }

  String _permissionLabel(String id) => switch (id) {
    'sources.read' => '读取音乐源名称、类型、启用状态及远程地址',
    'sources.endpoint.route' => '在逐地址授权后切换原生音乐源的读取连接',
    'sources.provide' => '提供独立的音乐源、曲库及媒体地址',
    'sources.configure' => '在音乐源编辑页提供独立配置与操作',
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

  Future<void> _approvePackage(
    PluginPackage package, {
    DownloadedPlugin? remote,
    String? catalogSource,
  }) async {
    if (!mounted || !service.enabled) return;
    final manifest = package.manifest;
    final existing = service.installed
        .where((item) => item.id == manifest.id)
        .firstOrNull;
    if (existing != null && existing.catalogSource != catalogSource) {
      await _confirm('插件来源不同', const Text('不能直接覆盖其他来源的同 ID 插件。请先备份需要的数据，再卸载旧插件。'), '知道了');
      return;
    }
    final approved = await _confirm(
      existing == null ? '安装并授权插件' : '替换并重新授权插件',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(manifest.name),
          Text('ID：' + manifest.id),
          Text('版本：' + manifest.version),
          if (manifest.sourceEditor != null)
            Text('扩展音乐源编辑页：' + manifest.sourceEditor!.kinds.join('、')),
          if (manifest.sourceProviders.isNotEmpty)
            Text('音源提供者：' + manifest.sourceProviders.values.join('、')),
          if (manifest.playerComponents.isNotEmpty) ...[
            Text(
              '播放页组件：' +
                  manifest.playerComponents.values
                      .map((item) => item.label)
                      .join('、'),
            ),
            const Text('启用后，引用相同插件 ID 和组件 ID 的布局可调用此版本。'),
          ],
          if (remote != null) ...[
            const Text('下载来源：'),
            SelectableText(remote.origin.toString()),
            SelectableText('包 SHA-256：' + remote.packageDigest),
            Text(
              remote.catalogVerified
                  ? '与所选仓库索引摘要一致（不代表发布者认证）'
                  : '直接下载，未通过仓库摘要比对',
            ),
          ],
          if (!manifest.ui.isEmpty)
            Text(
              '工具入口：' +
                  [
                    ...manifest.ui.pages.values,
                    for (final id in manifest.ui.shortcuts)
                      manifest.commands[id]!,
                  ].join('、'),
            ),
          if (catalogSource != null) SelectableText('商店来源：$catalogSource'),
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
          const Text(pluginInstallWarning),
          PluginPackageExportActions(package: package),
          const Text('安装后仍需手动启用。'),
          const SizedBox(height: 8),
          if (remote == null) SelectableText('包 SHA-256：' + package.packageDigest),
          SelectableText('脚本 SHA-256：' + package.digest),
        ],
      ),
      existing == null ? '授权并安装' : '授权并替换',
    );
    if (approved && mounted && service.enabled) {
      if (existing == null) {
        await service.install(package, catalogSource: catalogSource);
      } else {
        await service.replace(existing, package, catalogSource: catalogSource);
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
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, value.trim()),
            child: const Text('获取'),
          ),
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
    final url = await _urlDialog('打开插件仓库');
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
                    enabled:
                        release.apiVersion == pluginApiVersion &&
                        !service.installed.any(
                          (p) =>
                              p.id == release.id &&
                              p.manifest.version == release.version,
                        ),
                    trailing: const Icon(Icons.download_outlined),
                    onTap: () => Navigator.pop(dialogContext, release),
                  ),
              ],
            ),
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
    if (release == null || !mounted || !service.enabled) return;
    final remote = await service.fetchPackage(
      release.url.toString(),
      release: release,
    );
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
            child: const Text('应用默认'),
          ),
          for (final item in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, item.id),
              child: Text(
                item.manifest.name +
                    (identical(item, selected) ? ' · 当前选择' : ''),
              ),
            ),
          if (candidates.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('没有可选插件。')),
        ],
      ),
    );
    if (result == null || !mounted || !service.enabled) return;
    final candidate = candidates.where((item) => item.id == result).firstOrNull;
    if (result.isNotEmpty && candidate == null) return;
    await service.selectExtension(point, candidate);
  }

  Future<void> _addProviderSource(
    InstalledPlugin plugin,
    String id,
    String label,
  ) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PluginProviderConnectionPage(
          service: service,
          plugin: plugin,
          providerId: id,
          label: label,
        ),
      ),
    );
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
    final weakIdentity =
        source.kind == SourceKind.webdav || source.kind == SourceKind.subsonic;
    final routing = plugin.manifest.permissions.contains(
      endpointRoutePermission,
    );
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
          const Text(
            '允许此插件请求应用使用该音乐源当前及后续更新的凭据访问上述地址。请确认它属于你信任的服务。插件不会获得密码或令牌内容。',
          ),
          if (routing)
            const Text('允许插件将该来源的后续索引、播放、下载、封面与歌词读取临时指向此地址。写操作仍使用原地址。'),
          if (weakIdentity) const Text('此协议无法证明服务器稳定身份。你必须确认两个地址对应同一账号及音乐目录。'),
          if (uri.scheme == 'http') const Text('此地址使用明文 HTTP，网络中间方可能读取认证信息。'),
        ],
      ),
      '确认授权',
    );
    if (approved && mounted && service.enabled) {
      await service.grantEndpoint(
        plugin.id,
        source,
        uri,
        allowRouting: routing,
      );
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
            const Padding(padding: EdgeInsets.all(16), child: Text('尚无授权地址。')),
          for (final grant in grants)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, grant),
              child: Text(
                grant.endpoint.toString() +
                    (grant.allowRouting ? ' · 可路由' : ' · 仅探测') +
                    '\n点击撤销',
              ),
            ),
        ],
      ),
    );
    if (choice == null || !mounted || !service.enabled) return;
    if (await _confirm(
          '撤销端点授权',
          SelectableText(choice.endpoint.toString()),
          '撤销',
        ) &&
        mounted &&
        service.enabled) {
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
          child: SingleChildScrollView(child: Text(lines.join('\n'))),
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
            child: SelectableText(
              output.length > 8192
                  ? output.substring(0, 8192) + '\n…（显示已截断）'
                  : output,
            ),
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

  Future<void> _showDetails(InstalledPlugin plugin) async {
    final manifest = plugin.manifest;
    final failure = service.failure(plugin.id);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(manifest.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectableText(manifest.id),
              Text('版本：${manifest.version}'),
              if (failure != null) Text(failure),
              const SizedBox(height: 12),
              Text('权限', style: Theme.of(ctx).textTheme.titleSmall),
              if (manifest.permissions.isEmpty) const Text('无额外权限'),
              for (final permission in manifest.permissions)
                Text('• ${_permissionLabel(permission)}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseInstall() async {
    final action = await showModalBottomSheet<Future<void> Function()>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ListTile(
              leading: const Icon(Icons.file_open_outlined),
              title: const Text('安装本地插件'),
              onTap: () => Navigator.pop(ctx, _install),
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('从链接安装'),
              onTap: () => Navigator.pop(ctx, _remoteInstall),
            ),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('打开插件仓库'),
              onTap: () => Navigator.pop(ctx, _browseCatalog),
            ),
          ],
        ),
      ),
    );
    if (action != null && mounted && service.enabled && !_switchBusy) {
      await _act(action);
    }
  }

  Widget _pluginCard(InstalledPlugin plugin) {
    final manifest = plugin.manifest;
    final running = service.running(plugin.id);
    final failure = service.failure(plugin.id);
    final disabled = _busy || _switchBusy;
    final status = failure != null
        ? '运行异常'
        : running
        ? '运行中'
        : plugin.enabled
        ? '未运行'
        : '已停用';
    PopupMenuEntry<Future<void> Function()> item(
      String label,
      Future<void> Function() action,
    ) => PopupMenuItem(value: action, child: Text(label));

    return Card(
      key: ValueKey(plugin.id),
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(manifest.name),
            subtitle: Text('${manifest.version} · $status'),
            value: plugin.enabled,
            onChanged: disabled
                ? null
                : (value) =>
                      _act(() => service.setPluginEnabled(plugin.id, value)),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 4, bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (manifest.configuration.isNotEmpty)
                  IconButton(
                    tooltip: '插件设置',
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: disabled
                        ? null
                        : () => _act(() => _configure(plugin)),
                  ),
                PopupMenuButton<Future<void> Function()>(
                  tooltip: '插件操作',
                  enabled: !disabled,
                  onSelected: (action) {
                    if (mounted && service.enabled && !_switchBusy)
                      _act(action);
                  },
                  itemBuilder: (_) => [
                    item('详情与权限', () => _showDetails(plugin)),
                    if (manifest.permissions.contains(
                      endpointProbePermission,
                    )) ...[
                      item('授权连接地址', () => _addEndpoint(plugin)),
                      item('管理地址授权', () => _manageEndpoints(plugin)),
                    ],
                    if (running) ...[
                      for (final provider in manifest.sourceProviders.entries)
                        item(
                          '添加音源 · ${provider.value}',
                          () => _addProviderSource(
                            plugin,
                            provider.key,
                            provider.value,
                          ),
                        ),
                      for (final command in manifest.commands.entries)
                        if (service.hasCommand(plugin.id, command.key))
                          item(command.value, () => _run(plugin, command.key)),
                    ],
                    item('诊断', () => _showDiagnostics(plugin)),
                    if (plugin.previous != null)
                      item(
                        '回滚到 ${plugin.previous!.manifest.version}',
                        () => _rollback(plugin),
                      ),
                  ],
                ),
                IconButton(
                  tooltip: '卸载插件',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: disabled
                      ? null
                      : () => _act(() async {
                          if (await _confirm(
                                '卸载插件',
                                Text('卸载 ${manifest.name}？'),
                                '卸载',
                              ) &&
                              mounted &&
                              service.enabled) {
                            await service.uninstall(plugin.id);
                          }
                        }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final enabled = service.enabled;
      final disabled = _busy || _switchBusy;
      final installed = service.installed;
      return Scaffold(
        appBar: AppBar(title: const Text('插件管理')),
        floatingActionButton: enabled && !disabled
            ? FloatingActionButton(
                tooltip: '添加插件',
                onPressed: _chooseInstall,
                child: const Icon(Icons.add),
              )
            : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    sliver: SliverList.list(
                      children: [
                        SwitchListTile(
                          title: const Text('启用插件系统'),
                          value: enabled,
                          onChanged:
                              _switchBusy ||
                                  !service.ready ||
                                  (_busy && !enabled)
                              ? null
                              : _toggleGlobal,
                        ),
                        if (service.notice case final notice?)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(notice),
                          ),
                        if (!service.ready || disabled)
                          const LinearProgressIndicator(),
                        if (enabled) ...[
                          ListTile(
                            leading: const Icon(Icons.storefront_outlined),
                            title: const Text('插件仓库'),
                            subtitle: const Text('发现插件与检查更新'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: disabled ? null : () => Navigator.of(context).push<void>(
                              MaterialPageRoute(builder: (_) => PluginMarketplacePage(
                                service: service,
                                approve: (remote, source) => _approvePackage(remote.package,
                                  remote: remote, catalogSource: source),
                              )),
                            ),
                          ),
                          for (final point in PluginExtensionPoint.values)
                            _extensionTile(point, disabled: disabled),
                          if (service.uiPlugins.isNotEmpty)
                            ListTile(
                              leading: const Icon(Icons.extension_outlined),
                              title: const Text('插件工具'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: disabled
                                  ? null
                                  : () => Navigator.of(context).push<void>(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PluginToolsPage(service: service),
                                      ),
                                    ),
                            ),
                          const Divider(),
                          if (installed.isEmpty)
                            const ListTile(title: Text('尚未安装插件')),
                        ],
                      ],
                    ),
                  ),
                  if (enabled)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                      sliver: SliverList.builder(
                        itemCount: installed.length,
                        itemBuilder: (context, index) =>
                            _pluginCard(installed[index]),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _extensionTile(PluginExtensionPoint point, {required bool disabled}) {
    final selected = service.selectedExtension(point);
    final unavailable = selected != null && !service.hasActiveExtension(point);
    return ListTile(
      title: Text(point.label),
      subtitle: Text(
        selected == null
            ? '应用默认'
            : unavailable
            ? '${selected.manifest.name}（不可用，使用默认）'
            : selected.manifest.name,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: disabled ? null : () => _act(() => _selectExtension(point)),
    );
  }
}
