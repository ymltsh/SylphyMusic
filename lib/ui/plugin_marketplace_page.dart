import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'design_system/iconography.dart';

import '../plugins/plugin_distribution.dart';
import '../plugins/plugin_host.dart';
import '../plugins/plugin_marketplace.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_store.dart';
import 'official_qq_group.dart';
import 'plugin_package_export.dart';
import 'design_system/miuix_adaptive.dart';

class PluginMarketplacePage extends StatefulWidget {
  const PluginMarketplacePage({super.key, required this.service, required this.approve});
  final PluginService service;
  final Future<void> Function(DownloadedPlugin, String) approve;
  @override
  State<PluginMarketplacePage> createState() => _PluginMarketplacePageState();
}

class _PluginMarketplacePageState extends State<PluginMarketplacePage> {
  PluginService get service => widget.service;
  List<String> _repositories = [];
  String _source = officialMarketplaceUrl;
  MarketplaceSnapshot? _snapshot;
  bool _busy = true;
  bool _failed = false;
  String _failureMessage = '';
  bool _updatesOnly = false;
  String _query = '';
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final repositories = await service.marketplaceRepositories();
      if (!mounted) return;
      setState(() => _repositories = repositories);
      await _refresh();
    } catch (_) {
      if (mounted) setState(() { _failed = true; _busy = false; _failureMessage = '无法读取本地仓库设置，请重试。'; });
    }
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    final source = _source;
    setState(() { _busy = true; _failed = false; _failureMessage = ''; _snapshot = null; });
    try {
      final cached = await service.marketplaceCache(source);
      if (!mounted || generation != _generation) return;
      setState(() => _snapshot = cached);
      final snapshot = await service.refreshMarketplace(source);
      if (!mounted || generation != _generation) return;
      setState(() => _snapshot = snapshot);
    } catch (error) {
      if (mounted && generation == _generation) setState(() {
        _failed = true;
        _failureMessage = _distributionError(error, official: source == officialMarketplaceUrl);
      });
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _manageRepositories() async {
    final result = await showModalBottomSheet<({String action, String? source})>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                '仓库管理',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final source in [officialMarketplaceUrl, ..._repositories])
              ListTile(
                leading: SylphyIcon(
                  source == _source
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: source == _source
                      ? Theme.of(ctx).colorScheme.primary
                      : null,
                ),
                title: Text(
                  source == officialMarketplaceUrl
                      ? 'SylphyMusic 社区仓库'
                      : source == _source && _snapshot != null
                      ? _snapshot!.catalog.name
                      : Uri.parse(source).host,
                ),
                subtitle: source == officialMarketplaceUrl
                    ? null
                    : Text(
                        source,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                onTap: () => Navigator.pop(ctx, (action: 'select', source: source)),
                trailing: source == officialMarketplaceUrl
                    ? null
                    : IconButton(
                        tooltip: '移除仓库',
                        icon: const SylphyIcon(Icons.remove_circle_outline),
                        onPressed: () => Navigator.pop(
                          ctx,
                          (action: 'remove', source: source),
                        ),
                      ),
              ),
            const Divider(),
            ListTile(
              leading: const SylphyIcon(Icons.add_link),
              title: const Text('添加仓库'),
              onTap: () => Navigator.pop(ctx, (action: 'add', source: null)),
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted || !service.enabled || _busy) return;
    switch (result.action) {
      case 'add':
        await _addRepository();
      case 'remove':
        await _removeRepository(result.source!);
      case 'select':
        final source = result.source!;
        if (source != _source) {
          setState(() {
            _source = source;
            _snapshot = null;
          });
          await _refresh();
        }
    }
  }

  Future<void> _addRepository() async {
    var value = '';
    final raw = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('添加第三方仓库'),
      content: TextField(autofocus: true, autocorrect: false,
        keyboardType: TextInputType.url, onChanged: (text) => value = text,
        decoration: const InputDecoration(labelText: '仓库地址（HTTPS）')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
        FilledButton(onPressed: () => Navigator.pop(ctx, value), child: const Text('添加')),
      ],
    ));
    if (raw == null || !mounted || !service.enabled) return;
    try {
      final url = marketplaceRepositoryUrl(raw);
      final next = parseMarketplaceRepositoriesFromList([..._repositories, url]);
      await service.saveMarketplaceRepositories(next);
      if (!mounted) return;
      setState(() { _repositories = next; _source = url; _snapshot = null; });
      await _refresh();
    } catch (_) {
      if (mounted) _message('无法添加仓库，请检查地址（最多添加 8 个）。');
    }
  }

  List<String> parseMarketplaceRepositoriesFromList(List<String> values) {
    final unique = values.where((v) => v != officialMarketplaceUrl).toSet().toList();
    if (unique.length > 8) throw const FormatException('仓库数量超限');
    return unique;
  }

  Future<void> _removeRepository(String source) async {
    final next = _repositories.where((v) => v != source).toList();
    try {
      await service.saveMarketplaceRepositories(next);
      if (!mounted) return;
      final selected = source == _source;
      setState(() {
        _repositories = next;
        if (selected) {
          _source = officialMarketplaceUrl;
          _snapshot = null;
        }
      });
      if (selected) await _refresh();
    } catch (_) {
      if (mounted) _message('无法移除仓库。');
    }
  }

  String _distributionError(Object error, {required bool official}) {
    final network = official ? '请检查网络或 API 设置中的 GitHub 加速地址。' : '请检查网络或仓库地址。';
    if (error is TimeoutException) return '连接超时。$network';
    if (error is HandshakeException) return 'HTTPS 安全连接失败。$network';
    if (error is SocketException || error is HttpException) return '网络连接失败。$network';
    if (error is FormatException) return '仓库内容无法读取，请检查仓库地址。';
    if (error is PluginException) {
      if (error.code.startsWith('http_')) return '服务器暂时无法访问。$network';
      return switch (error.code) {
        'catalog_key_invalid' || 'catalog_signature_invalid' => '仓库校验失败，请联系维护者。',
        'download_too_large' => '文件超过大小限制。',
        'package_digest_mismatch' => '插件文件校验失败，请刷新仓库后重试。',
        'release_manifest_mismatch' || 'incompatible_release' => '插件信息有误或版本不兼容。',
        'cancelled' => '操作已取消。',
        _ => '下载失败。$network',
      };
    }
    return '操作失败，请重试。';
  }

  void _message(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _submitPlugin() async {
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('投稿插件'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('欢迎在官方 QQ 群投稿，请附上插件文件、功能介绍和版本。'),
            SizedBox(height: 12),
            SelectableText('群号：${OfficialQqGroup.number}'),
            SizedBox(height: 8),
            Text('投稿前请删除个人账号和密码等信息。'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'copy'), child: const Text('复制群号')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'join'), child: const Text('加入 QQ 群')),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'join') {
      await OfficialQqGroup.join(context);
    } else if (action == 'copy') {
      await OfficialQqGroup.copy(context);
    }
  }

  Future<void> _details(PluginRelease release, String status) async {
    final source = _source;
    final canExport = !_busy && !_failed && _snapshot?.cached == false &&
        release.apiVersion == pluginApiVersion;
    final canInstall = canExport && (status == '获取' || status == '更新');
    final accepted = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: Text(release.name),
      content: SingleChildScrollView(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
        children: [
          Text('版本：${release.version}'),
          if (release.author.isNotEmpty) Text('作者：${release.author}'),
          Text(release.description),
          if (!canExport && status == '不兼容') const Text('此插件暂不支持当前应用版本。'),
          if (_failed) const Text('请刷新仓库后获取插件。'),
        ],
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
        if (canExport && !Platform.isLinux)
          TextButton(onPressed: () => Navigator.pop(ctx, 'share'), child: const Text('分享')),
        if (canExport)
          TextButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('保存')),
        if (canInstall) FilledButton(onPressed: () => Navigator.pop(ctx, 'install'), child: Text(status)),
      ],
    ));
    if (accepted == null || !mounted || !service.enabled || source != _source || _busy) return;
    setState(() => _busy = true);
    try {
      final remote = await service.fetchPackage(release.url.toString(),
        release: release, accelerateGithub: source == officialMarketplaceUrl);
      if (!mounted || !service.enabled) return;
      switch (accepted) {
        case 'share':
          await PluginPackageExport.share(context, remote.package);
        case 'save':
          await PluginPackageExport.save(context, remote.package);
        case 'install':
          await widget.approve(remote, source);
      }
    } catch (error) {
      if (mounted) _message(_distributionError(error, official: source == officialMarketplaceUrl));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final snapshot = _snapshot;
      final releases = snapshot == null ? <PluginRelease>[] : marketplaceLatest(snapshot.catalog);
      final rows = releases.where((r) {
        final installed = service.installed.where((p) => p.id == r.id).firstOrNull;
        final status = marketplaceStatus(r, installed, _source);
        return (!_updatesOnly || status == '更新') &&
          '${r.name} ${r.id} ${r.author} ${r.description}'.toLowerCase().contains(_query.toLowerCase());
      }).toList();
      return Scaffold(
        appBar: AppBar(title: const Text('插件仓库'), actions: [
          IconButton(tooltip: '投稿插件', onPressed: !service.enabled ? null : _submitPlugin, icon: const SylphyIcon(Icons.groups_outlined)),
          IconButton(tooltip: '刷新 / 检查更新', onPressed: _busy || !service.enabled ? null : _refresh, icon: const SylphyIcon(Icons.refresh)),
          IconButton(tooltip: '仓库管理', onPressed: _busy || !service.enabled ? null : _manageRepositories, icon: const SylphyIcon(Icons.add_link)),
        ]),
        body: !service.enabled ? const Center(child: Text('插件系统已关闭')) : SafeArea(
          child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              TextField(onChanged: (v) => setState(() => _query = v),
                decoration: SylphyMiuixStyle.searchDecoration(context, hintText: '搜索插件')),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: const Text('全部'),
                  selected: !_updatesOnly,
                  onSelected: (_) => setState(() => _updatesOnly = false),
                ),
                ChoiceChip(
                  label: const Text('可更新'),
                  selected: _updatesOnly,
                  onSelected: (_) => setState(() => _updatesOnly = true),
                ),
              ]),
              if (_busy) const LinearProgressIndicator(),
              if (_failed) ListTile(title: const Text('无法刷新仓库'), subtitle: Text(_failureMessage), trailing: IconButton(tooltip: '重试', onPressed: _busy ? null : _refresh, icon: const SylphyIcon(Icons.refresh))),
              if (!_busy && !_failed && rows.isEmpty) const ListTile(title: Text('没有符合条件的插件')),
              for (final r in rows) Builder(builder: (context) {
                final installed = service.installed.where((p) => p.id == r.id).firstOrNull;
                final status = marketplaceStatus(r, installed, _source);
                return Card(child: ListTile(
                  leading: const SylphyIcon(Icons.extension_outlined),
                  title: Text(r.name),
                  subtitle: Text('${r.version}${r.author.isEmpty ? '' : ' · ${r.author}'}\n${r.description}', maxLines: 3, overflow: TextOverflow.ellipsis),
                  trailing: Text(status),
                  onTap: _busy ? null : () => _details(r, status),
                ));
              }),
            ]),
          )),
        ),
      );
    },
  );
}
