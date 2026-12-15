import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';
import 'design_system/iconography.dart';
import 'design_system/glass_surface.dart';
import '../core/appearance.dart';

import '../core/models.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_endpoints.dart';
import '../plugins/plugin_store.dart';
import '../plugins/plugin_failures.dart';
import '../plugins/plugin_network_scope.dart';
import '../plugins/plugin_marketplace.dart';
import '../plugins/plugin_extension_points.dart';
import 'plugin_configuration_dialog.dart';
import 'plugin_tools_page.dart';
import 'plugin_native_actions.dart';
import '../plugins/plugin_native_action.dart';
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
  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(pluginFailureMessage(error)),
          duration: const Duration(seconds: 7),
        ));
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
    'sources.read' => '读取音乐源信息及服务器地址',
    'sources.endpoint.route' => '切换音乐源连接地址',
    'sources.provide' => '添加新的音乐源类型',
    'sources.configure' => '在音乐源编辑页添加设置和操作',
    'sources.endpoint.probe' => '使用音乐源的登录信息检测已授权的服务器',
    'library.read' => '读取曲库和歌曲信息',
    'history.read' => '读取最近播放记录',
    'listening.read' => '读取收听统计',
    'player.components' => '在播放页显示内容',
    'player.styles' => '提供可手动选择的播放页视觉样式',
    'ui.contribute' => '在应用菜单添加操作',
    'ui.prompt' => '请求你确认操作或填写信息',
    'services.call' => '使用其他插件提供的功能',
    'host.root' => '申请高级扩展，需在插件管理中单独授权',
    'services.provide' => '允许指定插件使用此插件的功能',
    'recommendations.provide' => '提供推荐候选歌曲',
    'search.provide' => '提供歌曲搜索结果',
    'artwork.provide' => '补充缺失的封面',
    'media.read' => '读取已缓存的歌曲音频',
    'lyrics.write' => '保存和替换手动歌词',
    'recommendations.order' => '读取推荐歌曲和专辑并调整顺序',
    'library.sort' => '读取曲库名称并提供排序键',
    'player.read' => '读取播放状态和播放队列',
    'player.control' => '控制播放、音量、进度和队列',
    'player.delegate' => '作为可选的播放设备控制音乐',
    'playlists.read' => '读取歌单和收藏',
    'playlists.write' => '创建本地歌单',
    'playlists.edit' => '修改本地歌单及其中的歌曲',
    'playlists.delete' => '删除本地歌单',
    'favorites.read' => '读取本地收藏',
    'favorites.write' => '添加或取消本地收藏',
    'lyrics.provide' => '为歌曲提供歌词',
    'lyrics.transform' => '调整歌词显示内容',
    'lyrics.read' => '读取歌曲歌词',
    'artwork.read' => '读取已缓存的专辑封面',
    'tasks.schedule' => '应用运行时定时执行任务',
    'storage.readwrite' => '保存和读取插件自己的数据',
    'files.import' => '读取你选择的文件',
    'files.export' => '保存插件生成的文件',
    'network.access' => '访问网络（含局域网），可发送插件获得的数据',
    'network.websocket' => '与指定网站保持连接',
    'network.download' => '从指定网站下载数据',
    'network.tcp' => '连接网络设备和服务，可发送及接收数据',
    'network.listen' => '接收其他设备的网络连接',
    'network.udp' => '发送和接收网络数据包（含广播和组播）',
    'lan.discover' || 'lan.connect' || 'lan.advertise' => '已移除的局域网能力（请更新插件）',
    _ => id,
  };

  Future<void> _install() async {
    final result = await FilePicker.pickFiles(type: FileType.any);
    if (result.isEmpty) return;
    if (result.length != 1) {
      throw const FormatException('请一次选择一个插件包');
    }
    final path = result.single.path;
    if (!mounted) return;
    if (path == null) throw const FormatException('无法读取所选插件文件');
    final package = await PluginPackage.read(path);
    await _approvePackage(package);
  }

  Future<void> _approvePackage(
    PluginPackage package, {
    String? catalogSource,
  }) async {
    if (!mounted || !service.enabled) return;
    final manifest = package.manifest;
    final existing = service.installed
        .where((item) => item.id == manifest.id)
        .firstOrNull;
    if (existing != null && existing.catalogSource != catalogSource) {
      await _confirm('插件来源不同', const Text('已安装其他来源的同一插件。如需更换来源，请先备份并卸载旧插件。'), '知道了');
      return;
    }
    if (existing != null && existing.manifest.version == manifest.version) {
      throw const FormatException('已安装相同版本，请选择不同版本的插件');
    }
    final available = manifest.permissions.difference({'host.root'});
    final grants = existing == null
        ? <String>{...available}
        : existing.grantedPermissions.intersection(available);
    var enable = existing?.enabled ?? true;
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? '安装插件' : '更新插件'),
          content: SingleChildScrollView(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(manifest.name, style: Theme.of(ctx).textTheme.titleMedium),
              Text(existing == null
                  ? '版本：${manifest.version}'
                  : '${existing.manifest.version} → ${manifest.version}'),
              if (catalogSource != null)
                Text(catalogSource == officialMarketplaceUrl ? '社区插件仓库' : '第三方插件仓库'),
              const SizedBox(height: 12),
              if (available.isEmpty) const Text('无额外权限'),
              for (final permission in available)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_permissionLabel(permission)),
                  subtitle: existing != null &&
                          !existing.manifest.permissions.contains(permission)
                      ? const Text('新增权限')
                      : null,
                  value: grants.contains(permission),
                  onChanged: (value) => setDialogState(() {
                    if (value == true) { grants.add(permission); }
                    else { grants.remove(permission); }
                  }),
                ),
              if (manifest.permissions.contains('host.root'))
                const Text('高级扩展需要在启用后单独授权。'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(existing == null ? '安装后启用' : '更新后启用'),
                value: enable,
                onChanged: (value) => setDialogState(() => enable = value),
              ),
              const Text(pluginInstallWarning),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(existing == null ? '授权并安装' : '授权并更新'),
            ),
          ],
        ),
      ),
    );
    if (approved != true || !mounted || !service.enabled) return;
    if (existing == null) {
      await service.install(package, catalogSource: catalogSource, grants: grants, enable: enable);
    } else {
      await service.replace(existing, package, catalogSource: catalogSource, grants: grants, enable: enable);
    }
    if (mounted && service.enabled) {
      final failure = service.failure(manifest.id);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(failure == null
            ? (enable ? '插件已安装并启用' : '插件已保存')
            : '插件已安装，但启用失败：$failure'),
        duration: Duration(seconds: failure == null ? 3 : 7),
      ));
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
    await _approvePackage(remote.package);
  }

  Future<void> _browseCatalog() async {
    if (!mounted || !service.enabled) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PluginMarketplacePage(
          service: service,
          approve: (remote, source) => _approvePackage(
            remote.package,
            catalogSource: source,
          ),
        ),
      ),
    );
  }

  Future<void> _selectExtension(PluginExtensionPoint point) =>
      _choosePluginExtension(context, service, point);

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
          const Text('恢复旧版本后需要重新启用。插件数据不变，已取消的权限不会恢复。'),
          for (final permission in previous.manifest.permissions)
            Text('• ' + _permissionLabel(permission)),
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
    final routing = plugin.grantedPermissions.contains(
      endpointRoutePermission,
    );
    final approved = await _confirm(
      routing ? '允许切换服务器地址？' : '允许检测服务器连接？',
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
            '应用将使用此音乐源的登录信息连接新地址。请确认两个地址属于同一音乐库和账号。',
          ),
          if (routing)
            const Text('插件可将播放、同步和下载切换到新地址。'),
          if (uri.scheme == 'http') const Text('HTTP 连接未加密，请确认网络可信。'),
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
        title: const Text('已授权的服务器'),
        children: [
          if (grants.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('尚无授权地址。')),
          for (final grant in grants)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, grant),
              child: Text(
                grant.endpoint.toString() +
                    (grant.allowRouting ? ' · 可切换' : ' · 仅探测') +
                    '\n点击撤销',
              ),
            ),
        ],
      ),
    );
    if (choice == null || !mounted || !service.enabled) return;
    if (await _confirm(
          '撤销地址授权',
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
    final grants = {...plugin.grantedPermissions};
    var limited = plugin.networkOrigins != null;
    var originText = (plugin.networkOrigins?.toList() ?? const <String>[]).join('\n');
    String? scopeError;
    Set<String>? approvedOrigins;
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setDialogState) => AlertDialog(
        title: Text(manifest.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('版本：${manifest.version}'),
              if (failure != null) SelectableText(failure),
              const SizedBox(height: 12),
              Text('权限', style: Theme.of(ctx).textTheme.titleSmall),
              const Text('更改权限后，插件将重新启动。'),
              if (manifest.permissions.isEmpty) const Text('无额外权限'),
              for (final permission in manifest.permissions.where((p) => p != 'host.root'))
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_permissionLabel(permission)),
                  value: grants.contains(permission),
                  onChanged: (value) => setDialogState(() {
                    if (value == true) { grants.add(permission); }
                    else { grants.remove(permission); }
                  }),
                ),
              if (manifest.permissions.contains('network.access') || manifest.permissions.contains('network.websocket') || manifest.permissions.contains('network.download') || manifest.permissions.contains('network.tcp') || manifest.permissions.contains('network.udp')) ...[
                const Divider(),
                SwitchListTile(contentPadding: EdgeInsets.zero,
                  title: const Text('仅允许指定地址'),
                  subtitle: const Text('关闭后，普通网络请求可以访问任意网站；持续连接和下载仍需要指定地址。'),
                  value: limited,
                  onChanged: (value) => setDialogState(() { limited = value; scopeError = null; })),
                if (limited) TextFormField(
                  initialValue: originText, maxLines: 5, maxLength: 8192,
                  decoration: InputDecoration(labelText: '允许的地址（每行一个）',
                    hintText: 'https://api.example.com', errorText: scopeError,
                    helperText: '例如 https://example.com 或 tcp://192.168.1.5:8080。留空则禁止主动连接和发送。'),
                  onChanged: (value) { originText = value; if (scopeError != null) setDialogState(() => scopeError = null); },
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              try {
                approvedOrigins = limited ? PluginNetworkScope.parse(originText.split('\n')
                    .map((line) => line.trim()).where((line) => line.isNotEmpty).toList()) : null;
                Navigator.pop(ctx, true);
              } on FormatException catch (error) {
                setDialogState(() => scopeError = error.message.toString());
              }
            },
            child: const Text('保存'),
          ),
        ],
      )),
    );
    if (approved == true && mounted && service.enabled) {
      await service.setGrantedPermissions(plugin, grants,
        networkOrigins: approvedOrigins, replaceNetworkOrigins: manifest.permissions.contains('network.access') || manifest.permissions.contains('network.websocket') || manifest.permissions.contains('network.download') || manifest.permissions.contains('network.tcp') || manifest.permissions.contains('network.udp'));
    }
  }

  Future<void> _nativeAction(InstalledPlugin plugin,PluginNativeActionKind kind)async{
    final session=service.uiSession(plugin.id);
    if(session!=null)await PluginNativeActions.run(context,service,plugin.id,session,PluginNativeAction(kind,null));
  }
  Future<void> _importResource(InstalledPlugin plugin)=>_nativeAction(plugin,PluginNativeActionKind.importFile);
  Future<void> _exportResource(InstalledPlugin plugin)=>_nativeAction(plugin,PluginNativeActionKind.saveFile);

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
              leading: const SylphyIcon(Icons.file_open_outlined),
              title: const Text('安装本地插件'),
              onTap: () => Navigator.pop(ctx, _install),
            ),
            ListTile(
              leading: const SylphyIcon(Icons.link),
              title: const Text('从链接安装'),
              onTap: () => Navigator.pop(ctx, _remoteInstall),
            ),
            ListTile(
              leading: const SylphyIcon(Icons.storefront_outlined),
              title: const Text('打开插件仓库'),
              onTap: () => Navigator.pop(ctx, _browseCatalog),
            ),
          ],
        ),
      ),
    );
    if (action != null && mounted && service.enabled && !_busy) {
      await _act(action);
    }
  }

  Widget _pluginCard(InstalledPlugin plugin) {
    final manifest = plugin.manifest;
    final running = service.running(plugin.id);
    final failure = service.failure(plugin.id);
    final disabled = _busy;
    // Only selection-based extensions that are actually registered and
    // available need this prompt. Other running plugins have no such step.
    final unselected = running && failure == null
        ? PluginExtensionPoint.values.where((point) =>
            service.extensionCandidates(point).any((candidate) => candidate.id == plugin.id) &&
            service.selectedExtension(point)?.id != plugin.id).toList()
        : const <PluginExtensionPoint>[];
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
            title: Text(
              manifest.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: _pluginSubtitle(plugin, '${manifest.version} · $status'),
            value: plugin.enabled,
            onChanged: disabled
                ? null
                : (value) =>
                      _act(() => service.setPluginEnabled(plugin.id, value)),
          ),
          if (manifest.permissions.contains('host.root'))
            SwitchListTile(
              title: const Text('允许高级扩展'),
              subtitle: Text(!service.rootAccess.enabled
                  ? '请先在插件设置中开启高级模式'
                  : !running ? '启用插件后可授权' : '重启应用后保留，停用或更新插件后需重新授权'),
              value: service.rootAccess.granted(plugin.id),
              onChanged: disabled || !running || !service.rootAccess.enabled
                  ? null
                  : (value) => _act(() async {
                      final identity = service.uiSession(plugin.id);
                      if (identity == null) return;
                      if (value && !await _confirm(
                        '允许 ${manifest.name} 使用高级扩展？',
                        const Text('插件可读取曲库和搜索历史、控制播放和队列、修改本地歌单与收藏、布局和偏好，并改变内部操作和结果。仅授权可信插件。撤销不会还原已发生的更改。'),
                        '允许',
                      )) return;
                      if (mounted) await service.setRootGrant(plugin, identity, value);
                    }),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 4, bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (unselected.isNotEmpty)
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: disabled ? null : () => _act(() async {
                          if (unselected.length == 1) {
                            await _selectExtension(unselected.single);
                          } else {
                            final point = await showDialog<PluginExtensionPoint>(
                              context: context,
                              builder: (dialogContext) => SimpleDialog(
                                title: const Text('选择要使用的功能'),
                                children: [
                                  for (final point in unselected)
                                    SimpleDialogOption(
                                      onPressed: () => Navigator.pop(dialogContext, point),
                                      child: Text(point.label),
                                    ),
                                ],
                              ),
                            );
                            if (mounted && point != null && service.enabled) {
                              await _selectExtension(point);
                            }
                          }
                        }),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        ),
                        child: Text(
                          PluginExtensionPoint.values.any((point) =>
                              service.selectedExtension(point)?.id == plugin.id &&
                              service.hasActiveExtension(point))
                              ? '部分功能未选用'
                              : '已开启，但未选用',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                if (manifest.configuration.isNotEmpty)
                  IconButton(
                    tooltip: '插件设置',
                    icon: const SylphyIcon(Icons.settings_outlined),
                    onPressed: disabled
                        ? null
                        : () => _act(() => _configure(plugin)),
                  ),
                SylphyPopupMenuButton<Future<void> Function()>(
                  tooltip: '插件操作',
                  icon: const SylphyIcon(Icons.more_horiz_rounded),
                  enabled: !disabled,
                  onSelected: (action) {
                    if (mounted && service.enabled && !_busy)
                      _act(action);
                  },
                  itemBuilder: (_) => [
                    item('详情与权限', () => _showDetails(plugin)),
                    if (running && plugin.grantedPermissions.contains('files.import'))
                      item('导入文件', () => _importResource(plugin)),
                    if (running && plugin.grantedPermissions.contains('files.export'))
                      item('保存文件', () => _exportResource(plugin)),
                    if (plugin.grantedPermissions.contains(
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
                TextButton.icon(
                  icon: const SylphyIcon(Icons.delete_outline),
                  label: const Text('卸载'),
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

  Future<void> _openSettings() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => _PluginPreferencesPage(service: service),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final enabled = service.enabled;
      final disabled = _busy;
      final installed = service.installed;
      return Scaffold(
        appBar: AppBar(
          title: const Text('插件管理'),
          actions: [
            IconButton(
              tooltip: '插件仓库',
              icon: const SylphyIcon(Icons.storefront_outlined),
              onPressed: enabled && !disabled ? _browseCatalog : null,
            ),
            if (service.hasTools)
              IconButton(
                tooltip: '插件工具',
                icon: const SylphyIcon(Icons.extension_outlined),
                onPressed: disabled
                    ? null
                    : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => PluginToolsPage(service: service),
                          ),
                        ),
              ),
            IconButton(
              tooltip: '插件设置',
              icon: const SylphyIcon(Icons.settings_outlined),
              onPressed: disabled ? null : _openSettings,
            ),
          ],
        ),
        floatingActionButton: enabled && !disabled
            ? _PluginAddFab(onPressed: _chooseInstall)
            : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: CustomScrollView(
                slivers: [
                  if (service.notice != null || !service.ready || disabled)
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          if (service.notice case final notice?)
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(notice),
                            ),
                          if (!service.ready || disabled)
                            const LinearProgressIndicator(),
                        ],
                      ),
                    ),
                  if (service.hasOutdatedPlugins)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('旧版插件已停用',
                                  style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 8),
                                const Text('插件协议已升级，旧版插件不再运行。请安装兼容的新版本，并重新授权、启用。旧版配置不迁移。'),
                                if (service.outdatedPluginNames.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  for (final name in service.outdatedPluginNames)
                                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                                TextButton(
                                  onPressed: disabled ? null : _browseCatalog,
                                  child: const Text('前往插件仓库'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (service.ready && (!enabled || installed.isEmpty))
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SylphyIcon(
                              Icons.extension_outlined,
                              size: 48,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(enabled ? '尚未安装插件' : '插件系统已关闭'),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: disabled
                                  ? null
                                  : enabled ? _browseCatalog : _openSettings,
                              child: Text(enabled ? '浏览插件仓库' : '打开插件设置'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (enabled && installed.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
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

  Widget _pluginSubtitle(InstalledPlugin plugin, String base) {
    const point = PluginExtensionPoint.librarySortKey;
    if (service.selectedExtension(point)?.id != plugin.id ||
        !service.hasActiveExtension(point)) {
      return Text(base);
    }
    return ValueListenableBuilder<PluginLibrarySortProgress>(
      valueListenable: service.librarySortStatus,
      builder: (_, progress, _) => _sortProgressDetails(
        progress, prefix: base,
      ),
    );
  }

}

String _sortProgressLabel(PluginLibrarySortProgress progress) {
  final total = progress.total;
  final count = total == null ? '' : ' · ${progress.completed}/$total 项名称';
  return switch (progress.status) {
    PluginLibrarySortStatus.preparing => total == null
        ? '正在统计名称，暂用默认排序'
        : '正在处理$count，暂用默认排序',
    PluginLibrarySortStatus.ready => '已生效$count',
    PluginLibrarySortStatus.failed => '处理失败$count，点击重新选择',
    PluginLibrarySortStatus.idle => '暂未生效',
  };
}

Widget _sortProgressDetails(
  PluginLibrarySortProgress progress, {
  String? prefix,
  bool showBar = true,
}) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    if (prefix != null) Text(prefix),
    Text(_sortProgressLabel(progress)),
    if (showBar && progress.status == PluginLibrarySortStatus.preparing)
      Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: LinearProgressIndicator(value: progress.fraction),
      ),
  ],
);


Future<void> _choosePluginExtension(
  BuildContext context, PluginService service, PluginExtensionPoint point,
) async {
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
    if (result == null || !context.mounted || !service.enabled) return;
    final candidate = service.extensionCandidates(point)
        .where((item) => item.id == result).firstOrNull;
    if (result.isNotEmpty && candidate == null) return;
    await service.selectExtension(point, candidate);
  }



/// Plugin system preferences own their route and busy state independently
/// from the installed-plugin list.
class _PluginPreferencesPage extends StatefulWidget {
  const _PluginPreferencesPage({required this.service});
  final PluginService service;

  @override
  State<_PluginPreferencesPage> createState() => _PluginPreferencesPageState();
}

class _RootEnableDialog extends StatefulWidget {
  const _RootEnableDialog();

  @override
  State<_RootEnableDialog> createState() => _RootEnableDialogState();
}

class _RootEnableDialogState extends State<_RootEnableDialog> {
  int _remaining = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _remaining = (5 - timer.tick).clamp(0, 5).toInt());
        if (_remaining == 0) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('开启高级模式（Plugin Root）？'),
    content: const Text('获授权的插件可以读取曲库和搜索历史、修改歌单和偏好、改变应用内部操作。仅授权你信任的插件。\n\n高级模式和插件授权将在重启后保留。关闭高级模式会撤销全部高级授权，但无法还原已发生的更改。'),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: _remaining == 0 ? () => Navigator.pop(context, true) : null,
        child: Text(_remaining == 0 ? '确认开启' : '确认开启（$_remaining 秒）'),
      ),
    ],
  );
}

class _PluginPreferencesPageState extends State<_PluginPreferencesPage> {
  PluginService get service => widget.service;
  bool _busy = false;

  Future<bool> _confirmEnable() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('启用插件系统'),
          content: const Text('开启后，已启用的插件将运行。请只使用信任的插件。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('启用'),
            ),
          ],
        ),
      ) ?? false;

  Future<void> _toggleRoot(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (value) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => const _RootEnableDialog(),
        );
        if (!mounted || confirmed != true) return;
      }
      await service.setRootMode(value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法保存高级模式设置，请重试。')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleGlobal(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (value &&
          !await _confirmEnable())
        return;
      if (!mounted) return;
      await service.setGlobalEnabled(value);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法保存插件开关，请检查设置。')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectExtension(PluginExtensionPoint point) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _choosePluginExtension(context, service, point);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('操作失败，请重试。')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final enabled = service.enabled;
      final disabled = _busy || !service.ready;
      return Scaffold(
        appBar: AppBar(title: const Text('插件设置')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (service.notice case final notice?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(notice),
                    ),
                  if (disabled) const LinearProgressIndicator(),
                  Card(
                    child: SwitchListTile(
                      title: const Text('启用插件系统'),
                      value: enabled,
                      onChanged: disabled ? null : _toggleGlobal,
                    ),
                  ),
                  if (enabled) ...[
                    Card(
                      child: SwitchListTile(
                        title: const Text('高级模式（Plugin Root）'),
                        subtitle: const Text('需单独授权插件。重启应用后保留开关和授权，关闭将撤销全部高级授权。'),
                        value: service.rootAccess.enabled,
                        onChanged: disabled ? null : _toggleRoot,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Column(
                        children: [
                          for (final point in PluginExtensionPoint.values)
                            _extensionTile(point, disabled: disabled),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _extensionTile(PluginExtensionPoint point, {required bool disabled}) {
    if (point == PluginExtensionPoint.librarySortKey) {
      return ValueListenableBuilder<PluginLibrarySortProgress>(
        valueListenable: service.librarySortStatus,
        builder: (_, progress, _) => _extensionTileContent(
          point, disabled: disabled, sortProgress: progress,
        ),
      );
    }
    return _extensionTileContent(point, disabled: disabled);
  }

  Widget _extensionTileContent(
    PluginExtensionPoint point, {
    required bool disabled,
    PluginLibrarySortProgress? sortProgress,
  }) {
    final selected = service.selectedExtension(point);
    final unavailable = selected != null && !service.hasActiveExtension(point);
    return ListTile(
      title: Text(point.label),
      subtitle: selected == null
          ? const Text('应用默认')
          : unavailable
          ? Text('${selected.manifest.name}（不可用，使用默认）')
          : sortProgress != null
          ? _sortProgressDetails(sortProgress, prefix: selected.manifest.name)
          : Text(selected.manifest.name),
      trailing: const SylphyIcon(Icons.chevron_right),
      onTap: disabled ? null : () => _selectExtension(point),
    );
  }
}

/// Keep the FAB's single circular silhouette regardless of icon family.
/// Glass uses the shared route-local renderer, not a new backdrop capture.
class _PluginAddFab extends StatelessWidget {
  const _PluginAddFab({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final glass = SylphyIconScope.materialOf(context) !=
        UiSurfaceMaterial.standard && !MediaQuery.highContrastOf(context);
    final icon = SylphyIconScope.of(context) == UiIconFamily.pui
        ? Icon(Icons.add_rounded, size: 28, color: colors.onPrimaryContainer)
        : SylphyIcon(Icons.add_rounded, size: 28, color: colors.onPrimaryContainer);
    return FloatingActionButton(
      tooltip: '添加插件',
      shape: const CircleBorder(),
      backgroundColor: glass ? Colors.transparent : colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      elevation: glass ? 0 : 2,
      focusElevation: glass ? 0 : 3,
      hoverElevation: glass ? 0 : 3,
      highlightElevation: glass ? 0 : 1,
      onPressed: onPressed,
      child: glass
          ? SylphyGlassSurface(
              enabled: true,
              radius: 28,
              color: colors.primaryContainer,
              child: SizedBox.expand(child: Center(child: icon)),
            )
          : icon,
    );
  }
}
