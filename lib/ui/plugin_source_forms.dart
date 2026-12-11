import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../plugins/plugin_configuration.dart';
import '../plugins/plugin_endpoints.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_store.dart';

/// Reusable bounded host-owned fields. Values are non-secret.
class _SourceFields extends StatelessWidget {
  const _SourceFields({
    required this.fields,
    required this.values,
    required this.busy,
    required this.changed,
  });
  final List<PluginConfigField> fields;
  final Map<String, Object?> values;
  final bool busy;
  final VoidCallback changed;

  Widget _field(PluginConfigField field) {
    final current = values[field.key];
    if (field.type == 'boolean') {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(field.label),
        value: current as bool,
        onChanged: busy
            ? null
            : (v) {
                values[field.key] = v;
                changed();
              },
      );
    }
    if (field.type == 'select') {
      return DropdownButtonFormField<String>(
        initialValue: current as String,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (final entry in field.options.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: busy
            ? null
            : (v) {
                if (v != null) {
                  values[field.key] = v;
                  changed();
                }
              },
      );
    }
    final integer = field.type == 'integer';
    return TextFormField(
      initialValue: current.toString(),
      enabled: !busy,
      decoration: InputDecoration(labelText: field.label, counterText: ''),
      maxLength: integer ? 11 : 2048,
      keyboardType: integer
          ? const TextInputType.numberWithOptions(signed: true)
          : TextInputType.text,
      validator: (v) =>
          field.accepts(integer ? int.tryParse(v ?? '') : v) ? null : '无效值',
      onChanged: (_) => changed(),
      onSaved: (v) => values[field.key] = integer ? int.tryParse(v ?? '') : v,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final field in fields)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _field(field),
        ),
    ],
  );
}

class PluginSourceOptions extends StatelessWidget {
  const PluginSourceOptions({
    super.key,
    required this.service,
    required this.onAdded,
  });
  final PluginService service;
  final VoidCallback onAdded;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final options = service.sourceProviderOptions;
      if (options.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text('第三方音乐源', style: Theme.of(context).textTheme.titleMedium),
          for (final option in options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.extension_outlined),
              title: Text(option.label),
              subtitle: Text(option.plugin.manifest.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final added = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => PluginProviderConnectionPage(
                      service: service,
                      plugin: option.plugin,
                      providerId: option.id,
                      label: option.label,
                    ),
                  ),
                );
                if (added == true && context.mounted) onAdded();
              },
            ),
        ],
      );
    },
  );
}

class PluginProviderConnectionPage extends StatefulWidget {
  const PluginProviderConnectionPage({
    super.key,
    required this.service,
    required this.plugin,
    required this.providerId,
    required this.label,
    this.source,
  });
  final PluginService service;
  final InstalledPlugin plugin;
  final String providerId, label;
  final SourceProfile? source;
  @override
  State<PluginProviderConnectionPage> createState() => _ProviderState();
}

class _ProviderState extends State<PluginProviderConnectionPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final Object? _session;
  Map<String, Object?>? _values;
  bool _busy = false, _error = false;
  List<PluginConfigField> get _fields =>
      widget.plugin.manifest.sourceConfiguration[widget.providerId] ?? const [];
  bool get _active =>
      _session != null &&
      identical(widget.service.uiSession(widget.plugin.id), _session) &&
      widget.service.sourceProviderOptions.any(
        (o) => identical(o.plugin, widget.plugin) && o.id == widget.providerId,
      );
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.source?.name ?? widget.label);
    _session = widget.service.uiSession(widget.plugin.id);
    _load();
  }

  Future<void> _load() async {
    try {
      final source = widget.source;
      final values = source == null
          ? PluginConfigField.resolve(_fields, null)
          : await widget.service.loadProviderConfig(
              widget.plugin,
              widget.providerId,
              source,
            );
      if (mounted) setState(() => _values = values);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _save() async {
    if (_busy || !_active || !(_form.currentState?.validate() ?? false)) return;
    _form.currentState!.save();
    setState(() => _busy = true);
    try {
      final source = widget.source;
      if (source == null) {
        await widget.service.addPluginSource(
          widget.plugin,
          widget.providerId,
          _name.text,
          configuration: Map.of(_values!),
        );
      } else {
        await widget.service.editPluginSource(
          widget.plugin,
          widget.providerId,
          source,
          _name.text,
          Map.of(_values!),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('连接或身份验证失败，请检查配置。已有音源不会被替换。')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.service,
    builder: (context, _) {
      final values = _values;
      return Scaffold(
        appBar: AppBar(title: Text(widget.source == null ? '添加音乐源' : '编辑音乐源')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: !_active || _error
                  ? const Center(child: Text('音源提供者不可用，请返回。'))
                  : values == null
                  ? const Center(child: CircularProgressIndicator())
                  : Form(
                      key: _form,
                      canPop: !_busy,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.extension_outlined),
                            title: Text(widget.label),
                            subtitle: Text(widget.plugin.manifest.name),
                          ),
                          const Text('更换账号或曲库请新建音源。普通字段勿填密码或令牌。'),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _name,
                            enabled: !_busy,
                            decoration: const InputDecoration(labelText: '名称'),
                            maxLength: 80,
                            validator: (v) =>
                                v == null || v.trim().isEmpty ? '请填写名称' : null,
                          ),
                          _SourceFields(
                            fields: _fields,
                            values: values,
                            busy: _busy,
                            changed: () => setState(() {}),
                          ),
                          if (_busy) const LinearProgressIndicator(),
                          FilledButton(
                            onPressed: _busy ? null : _save,
                            child: Text(
                              widget.source == null ? '连接并同步' : '验证并保存',
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      );
    },
  );
}

class PluginSourceEditors extends StatelessWidget {
  const PluginSourceEditors({
    super.key,
    required this.service,
    required this.source,
    required this.disabled,
  });
  final PluginService service;
  final SourceProfile source;
  final bool disabled;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: service,
    builder: (context, _) {
      final plugins = service.sourceEditors(source);
      if (plugins.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('插件扩展', style: Theme.of(context).textTheme.titleMedium),
          for (final plugin in plugins)
            if (service.uiSession(plugin.id) case final Object session)
              _SourceEditorCard(
                key: ObjectKey(plugin),
                service: service,
                source: source,
                plugin: plugin,
                session: session,
                disabled: disabled,
              ),
        ],
      );
    },
  );
}

class _SourceEditorCard extends StatefulWidget {
  const _SourceEditorCard({
    super.key,
    required this.service,
    required this.source,
    required this.plugin,
    required this.session,
    required this.disabled,
  });
  final PluginService service;
  final SourceProfile source;
  final InstalledPlugin plugin;
  final Object session;
  final bool disabled;
  @override
  State<_SourceEditorCard> createState() => _EditorState();
}

class _EditorState extends State<_SourceEditorCard> {
  final _form = GlobalKey<FormState>();
  Map<String, Object?>? _values;
  List<EndpointGrant> _grants = [];
  bool _busy = false, _saved = false, _error = false;
  String? _message;
  final _endpoint = TextEditingController();
  Timer? _routeTimer;
  bool get _compact => widget.plugin.manifest.sourceEditor!.preferredEndpoint;
  List<EndpointGrant> get _routingGrants =>
      _grants.where((g) => g.allowRouting).toList();
  void _syncEndpoint() {
    final grants = _routingGrants;
    _endpoint.text = grants.length == 1 ? grants.single.endpoint.toString() : '';
  }
  bool get _active =>
      identical(widget.service.uiSession(widget.plugin.id), widget.session);
  bool get _routing =>
      widget.plugin.manifest.permissions.contains(endpointRoutePermission) &&
      widget.plugin.manifest.permissions.contains(endpointProbePermission);
  @override
  void initState() {
    super.initState();
    _load();
    if (_compact) {
      _routeTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (mounted && _active) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _routeTimer?.cancel();
    _endpoint.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final values = await widget.service.loadSourceEditor(
        widget.plugin,
        widget.source,
        widget.session,
      );
      final grants = _routing
          ? await widget.service.endpointGrants(widget.plugin.id)
          : <EndpointGrant>[];
      if (mounted && _active)
        setState(() {
          _saved = values != null;
          _values =
              values ??
              PluginConfigField.resolve(
                widget.plugin.manifest.sourceEditor!.fields,
                null,
              );
          _grants = grants
              .where((g) => g.sourceId == widget.source.id)
              .toList();
          _error = false;
          if (_compact) _syncEndpoint();
        });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _work(Future<void> Function() action) async {
    if (_busy || widget.disabled || !_active) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _message = '操作失败，请检查插件设置和授权。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _work(() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    _form.currentState!.save();
    await widget.service.saveSourceEditor(
      widget.plugin,
      widget.source,
      widget.session,
      Map.of(_values!),
    );
    if (mounted)
      setState(() {
        _saved = true;
        _message = '插件设置已保存。';
      });
  });
  Future<void> _action(String id) => _work(() async {
    final result = await widget.service.runSourceEditorAction(
      widget.plugin,
      widget.source,
      widget.session,
      id,
    );
    if (mounted) setState(() => _message = result ?? '操作完成。');
  });
  Future<void> _grant([String? entered]) => _work(() async {
    var address = '';
    final raw = entered ?? await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('授权连接地址'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (v) => address = v,
          decoration: const InputDecoration(labelText: '完整 HTTP / HTTPS 地址'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, address),
            child: const Text('下一步'),
          ),
        ],
      ),
    );
    if (raw == null || !mounted || !_active) return;
    final uri = parsePluginEndpoint(raw);
    if (_compact && uri.toString().replaceFirst(RegExp(r'/+$'), '') ==
        widget.source.url.replaceFirst(RegExp(r'/+$'), '')) {
      if (mounted) setState(() => _message = '主地址不能与原地址相同。');
      return;
    }
    final weak =
        widget.source.kind == SourceKind.webdav ||
        widget.source.kind == SourceKind.subsonic;
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('允许使用凭据及临时读取路由？'),
        content: SingleChildScrollView(
          child: Text(
            '插件：' +
                widget.plugin.manifest.name +
                '\n音源：' +
                widget.source.name +
                '\n原地址：' +
                widget.source.url +
                '\n授权地址：' +
                uri.toString() +
                '\n允许应用使用该音源当前及后续凭据连接此地址。插件不会获得原生密码或令牌。请确认属于同一音乐库和账号。' +
                (weak ? '\n此协议不能独立证明稳定服务器身份。' : '') +
                (uri.scheme == 'http' ? '\n明文 HTTP 可能泄露认证信息。' : ''),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认授权'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted || !_active) return;
    await widget.service.grantEndpoint(
      widget.plugin.id,
      widget.source,
      uri,
      allowRouting: true,
      replaceRouting: _compact,
    );
    final grants = await widget.service.endpointGrants(widget.plugin.id);
    if (mounted)
      setState(() {
        _grants = grants.where((g) => g.sourceId == widget.source.id).toList();
        if (_compact) {
          _syncEndpoint();
          _message = null;
        }
      });
  });
  Future<void> _revoke(EndpointGrant grant) => _work(() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('撤销此地址授权？'),
        content: Text(grant.endpoint.toString()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('撤销'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || !_active) return;
    await widget.service.revokeEndpoint(widget.plugin.id, grant);
    final grants = await widget.service.endpointGrants(widget.plugin.id);
    if (mounted)
      setState(() {
        _grants = grants.where((g) => g.sourceId == widget.source.id).toList();
        if (_compact) {
          _syncEndpoint();
          _message = null;
        }
      });
  });
  Future<void> _saveEndpoint() async {
    if (_busy || widget.disabled || !_active || !widget.source.enabled ||
        _values == null || _error) return;
    final value = _endpoint.text.trim();
    final grants = _routingGrants;
    if (value.isNotEmpty) {
      if (grants.length == 1 && grants.single.endpoint.toString() == value) return;
      await _grant(value);
      return;
    }
    if (grants.isEmpty) return;
    await _work(() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('移除主地址？'),
          content: const Text('移除后将使用原音源地址。'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('移除')),
          ],
        ),
      );
      if (ok != true || !mounted || !_active) return;
      for (final grant in grants) {
        await widget.service.revokeEndpoint(widget.plugin.id, grant);
      }
      final remaining = await widget.service.endpointGrants(widget.plugin.id);
      if (mounted && _active) setState(() {
        _grants = remaining.where((g) => g.sourceId == widget.source.id).toList();
        _syncEndpoint();
        _message = null;
      });
    });
  }

  Widget _compactCard(BuildContext context, bool busy) {
    final route = widget.service.sourceEditorRoute(widget.plugin, widget.source);
    final other = widget.service.sourceEditorOtherRoute(widget.plugin, widget.source);
    final status = !widget.source.enabled ? '已停用'
        : other ? '其他插件' : route != null ? '主地址' : '备用地址';
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.plugin.manifest.name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          if (_error) const Text('无法加载配置，请重新打开。')
          else if (_values == null) const LinearProgressIndicator()
          else ...[
            TextField(
              controller: _endpoint,
              enabled: !busy && widget.source.enabled,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _saveEndpoint(),
              decoration: InputDecoration(
                labelText: '主地址',
                hintText: 'http://192.168.1.10:8096',
                helperText: _routingGrants.length > 1 ? '请重新设置一个主地址' : '原音源地址自动作为备用',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: '保存主地址',
                  onPressed: busy || !widget.source.enabled ? null : _saveEndpoint,
                  icon: const Icon(Icons.check),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Text('当前使用'),
              const Spacer(),
              Text(status, style: TextStyle(color: route != null && widget.source.enabled
                  ? Theme.of(context).colorScheme.primary : null)),
            ]),
          ],
          if (_busy) const LinearProgressIndicator(),
          if (_message != null) Text(_message!),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final values = _values;
    final busy = _busy || widget.disabled || !_active;
    if (_compact) return _compactCard(context, busy);
    final editor = widget.plugin.manifest.sourceEditor!;
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.extension_outlined),
              title: Text(widget.plugin.manifest.name),
            ),
            if (_error)
              const Text('无法加载插件配置，请重新打开。')
            else if (values == null)
              const LinearProgressIndicator()
            else
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SourceFields(
                      fields: editor.fields,
                      values: values,
                      busy: busy,
                      changed: () => setState(() => _saved = false),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton.tonal(
                          onPressed: busy ? null : _save,
                          child: const Text('保存插件设置'),
                        ),
                        for (final entry in editor.actions.entries)
                          OutlinedButton(
                            onPressed: busy || !_saved
                                ? null
                                : () => _action(entry.key),
                            child: Text(entry.value),
                          ),
                        if (_routing)
                          TextButton(
                            onPressed: busy || !widget.source.enabled
                                ? null
                                : _grant,
                            child: const Text('授权地址'),
                          ),
                      ],
                    ),
                    if (!_saved && editor.actions.isNotEmpty)
                      Text(
                        '保存后可运行插件操作',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            if (_routing) ...[
              if (values == null)
                TextButton(
                  onPressed: busy || !widget.source.enabled ? null : _grant,
                  child: const Text('授权地址'),
                ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  '切换地址：${widget.service.sourceEditorRoute(widget.plugin, widget.source) ?? '未切换'}',
                ),
                trailing: IconButton(
                  tooltip: '刷新连接状态',
                  onPressed: busy ? null : () => setState(() {}),
                  icon: const Icon(Icons.refresh),
                ),
              ),
              for (final grant in _grants)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(grant.endpoint.toString()),
                  subtitle: Text(grant.allowRouting ? '已授权切换' : '仅探测'),
                  trailing: IconButton(
                    tooltip: '撤销授权',
                    onPressed: busy ? null : () => _revoke(grant),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_message != null) SelectableText(_message!),
          ],
        ),
      ),
    );
  }
}
