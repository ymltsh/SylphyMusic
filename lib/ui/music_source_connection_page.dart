import 'package:flutter/material.dart';

import '../core/models.dart';
import '../services/sources.dart' show WebDavDirectory;
import 'music_source_ui.dart';
import '../plugins/plugin_service.dart';
import 'plugin_source_forms.dart';
import 'webdav_folder_picker.dart';
import 'design_system/adaptive_collapsing_chrome.dart';

/// The form collects data; the shell remains responsible for authentication.
class MusicSourceConnectionDraft {
  const MusicSourceConnectionDraft({
    required this.kind,
    required this.name,
    required this.url,
    required this.username,
    required this.password,
    this.keepLogin = false,
    this.webdavBasePath = '',
    this.webdavMaxDepth = -1,
  });

  final SourceKind kind;
  final String name;
  final String url;
  final String username;
  final String password;
  final bool keepLogin;
  final String webdavBasePath;
  final int webdavMaxDepth;
}

class MusicSourceConnectionPage extends StatefulWidget {
  const MusicSourceConnectionPage({
    super.key,
    this.initialKind = SourceKind.emby,
    this.source,
    this.browseWebDavDirectories,
    this.onSave,
    this.plugins,
  });

  final SourceKind initialKind;
  final PluginService? plugins;
  final SourceProfile? source;
  final Future<void> Function(MusicSourceConnectionDraft draft)? onSave;
  final Future<List<WebDavDirectory>> Function(
    String url,
    String username,
    String password,
    String path,
    String? sourceId,
  )?
  browseWebDavDirectories;

  @override
  State<MusicSourceConnectionPage> createState() =>
      _MusicSourceConnectionPageState();
}

class _MusicSourceConnectionPageState extends State<MusicSourceConnectionPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _host;
  late final TextEditingController _port;
  late final TextEditingController _user;
  late final TextEditingController _password;
  late final TextEditingController _webdavDepth;
  late String _webdavBasePath;
  late SourceKind _kind;
  bool _obscurePassword = true;
  bool _saving = false;
  bool _reauthenticate = false;

  bool get _sameEndpoint =>
      _editing &&
      _validHost(_host.text) == null &&
      _validPort(_port.text) == null &&
      _connectionUrl() == widget.source!.url;
  bool get _keepLogin => _sameEndpoint && !_reauthenticate;

  void _endpointEdited(String _) {
    if (!_editing) return;
    // A credential typed for one destination never follows an edited URL.
    setState(() => _password.clear());
  }

  bool get _editing => widget.source != null;

  @override
  void initState() {
    super.initState();
    final source = widget.source;
    _kind = source?.kind ?? widget.initialKind;
    _name = TextEditingController(text: source?.name ?? '');
    _host = TextEditingController(text: source?.url ?? '');
    _port = TextEditingController();
    _user = TextEditingController(text: source?.username ?? '');
    _password = TextEditingController();
    _webdavBasePath = source?.webdavBasePath ?? '';
    _webdavDepth = TextEditingController(
      text: '${source?.webdavMaxDepth ?? -1}',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _host.dispose();
    _port.dispose();
    _user.dispose();
    _password.dispose();
    _webdavDepth.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? '请填写此项' : null;

  String? _validHost(String? value) {
    final text = value?.trim() ?? '';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return '请输入 http:// 或 https:// 开头的服务器地址';
    }
    return null;
  }

  String? _validPort(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final port = int.tryParse(value.trim());
    return port != null && port >= 1 && port <= 65535 ? null : '端口必须为 1–65535';
  }

  String _connectionUrl() {
    final uri = Uri.parse(_host.text.trim());
    final overridePort = int.tryParse(_port.text.trim());
    return overridePort == null
        ? _host.text.trim()
        : uri.replace(port: overridePort).toString();
  }

  Future<void> _chooseWebDavDirectory() async {
    if (_validHost(_host.text) != null || _validPort(_port.text) != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('请先填写正确的服务器地址和端口')));
      return;
    }
    final browse = widget.browseWebDavDirectories;
    if (browse == null) return;
    final url = _connectionUrl();
    final username = _user.text.trim();
    final password = _password.text;
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => WebDavFolderPicker(
        initialPath: _webdavBasePath,
        load: (path) => browse(
          url,
          username,
          password,
          path,
          _keepLogin ? widget.source!.id : null,
        ),
      ),
    );
    if (mounted && selected != null) {
      setState(() => _webdavBasePath = selected);
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final url = _connectionUrl();
    if (_kind == SourceKind.fnMusic &&
        !Uri.parse(url).path
            .replaceAll(RegExp(r'/+$'), '')
            .endsWith('/music')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('飞牛音乐地址需要以 /music 结尾')));
      return;
    }
    final draft = MusicSourceConnectionDraft(
      kind: _kind,
      name: _name.text.trim(),
      url: url,
      username: _user.text.trim(),
      password: _keepLogin ? '' : _password.text,
      keepLogin: _keepLogin,
      webdavBasePath: _kind == SourceKind.webdav ? _webdavBasePath : '',
      webdavMaxDepth: _kind == SourceKind.webdav
          ? int.parse(_webdavDepth.text.trim())
          : -1,
    );
    final save = widget.onSave;
    if (save == null) {
      Navigator.of(context).pop(draft);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await save(draft);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: sylphyGradientAppBar(title: Text(_editing ? '编辑音乐源' : '添加音乐源')),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: _form,
              canPop: !_saving,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Text('连接类型', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  if (_editing)
                    Card.filled(
                      child: ListTile(
                        leading: MusicSourceIcon(
                          kind: _kind,
                          source: widget.source,
                        ),
                        title: Text(sourceOptionFor(_kind).title),
                        subtitle: const Text('连接类型不可修改'),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: musicSourceOptions
                          .where((option) => option.kind != SourceKind.local)
                          .map(
                            (option) => ChoiceChip(
                              selected: _kind == option.kind,
                              showCheckmark: false,
                              avatar: MusicSourceIcon(
                                kind: option.kind,
                                size: 24,
                              ),
                              label: Text(option.title),
                              onSelected: (_) =>
                                  setState(() => _kind = option.kind),
                            ),
                          )
                          .toList(),
                    ),
                  if (!_editing && widget.plugins != null)
                    PluginSourceOptions(
                      service: widget.plugins!,
                      onAdded: () {
                        if (mounted) Navigator.of(context).pop();
                      },
                    ),
                  const SizedBox(height: 22),
                  Text('服务器信息', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('source-name'),
                    enabled: !_saving,
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: '名称',
                      prefixIcon: Icon(Icons.drive_file_rename_outline),
                      hintText: '例如：我的音乐库',
                    ),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('source-host'),
                    enabled: !_saving,
                    controller: _host,
                    onChanged: _endpointEdited,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: '服务器地址',
                      prefixIcon: const Icon(Icons.dns_outlined),
                      hintText: _kind == SourceKind.fnMusic
                          ? 'https://nas.example.com:5001/music'
                          : 'https://music.example.com/path',
                      helperText: _kind == SourceKind.fnMusic
                          ? '地址须以 /music 结尾'
                          : '支持反向代理路径；建议 HTTPS',
                    ),
                    validator: _validHost,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('source-port'),
                    enabled: !_saving,
                    controller: _port,
                    onChanged: _endpointEdited,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: '端口（可选）',
                      prefixIcon: Icon(Icons.numbers),
                      hintText: '留空使用地址中的端口',
                    ),
                    validator: _validPort,
                  ),
                  const SizedBox(height: 22),
                  Text('账户验证', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('source-user'),
                    controller: _user,
                    readOnly: _editing,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: _kind == SourceKind.plex ? '账号备注（可选）' : '用户名',
                      prefixIcon: const Icon(Icons.person_outline),
                      helperText: _kind == SourceKind.plex
                          ? '仅作本机名称；登录使用令牌'
                          : _editing
                          ? '账号不可修改；换账号请新增来源'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_sameEndpoint)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_user_outlined),
                      title: Text(_keepLogin ? '沿用现有登录' : '重新登录'),
                      subtitle: Text(
                        _keepLogin
                            ? '保存设置无需重新输入凭据；登录失效时可重新登录。'
                            : '仅在验证成功后替换登录信息。',
                      ),
                      trailing: TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                _reauthenticate = !_reauthenticate;
                                _password.clear();
                              }),
                        child: Text(_keepLogin ? '重新登录' : '取消'),
                      ),
                    ),
                  if (!_keepLogin)
                    TextFormField(
                      key: const ValueKey('source-password'),
                      enabled: !_saving,
                      controller: _password,
                      obscureText: _obscurePassword,
                      onFieldSubmitted: (_) => _save(),
                      decoration: InputDecoration(
                        labelText: _kind == SourceKind.plex
                            ? '访问令牌（X-Plex-Token）'
                            : _editing
                            ? '密码（重新验证）'
                            : '密码',
                        helperText: _editing
                            ? !_sameEndpoint
                                  ? '地址已更改，请验证新地址；不会沿用已保存的凭据。'
                                  : _kind == SourceKind.emby
                                  ? '使用原账号登录；无密码账号可留空。'
                                  : null
                            : null,
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 18),
                  if (_kind == SourceKind.plex)
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.info_outline),
                      title: Text('Plex 基础连接'),
                      subtitle: Text(
                        '使用 Plex 访问令牌连接，建议 HTTPS。不支持 PIN 登录、转码或云歌单写入。',
                      ),
                    ),
                  if (_kind == SourceKind.fnMusic)
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.info_outline),
                      title: Text('飞牛音乐账号'),
                      subtitle: Text('使用飞牛「音乐」独立账号；不支持云歌单写入或 FN Connect 寻址。'),
                    ),
                  if (_kind == SourceKind.webdav) ...[
                    Text('扫描范围', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    ListTile(
                      key: const ValueKey('webdav-base-directory'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.folder_outlined),
                      title: const Text('基础目录'),
                      subtitle: Text(
                        _webdavBasePath.isEmpty
                            ? '/（服务器地址对应的目录）'
                            : '/${Uri.parse(_webdavBasePath).pathSegments.join('/')}',
                      ),
                      trailing: OutlinedButton(
                        onPressed: widget.browseWebDavDirectories == null
                            ? null
                            : _chooseWebDavDirectory,
                        child: const Text('选择目录'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('webdav-scan-depth'),
                      controller: _webdavDepth,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: '扫描子目录层级',
                        prefixIcon: Icon(Icons.account_tree_outlined),
                        helperText: '-1 不限；0 当前目录；1 含一级子目录，以此类推',
                      ),
                      validator: (value) {
                        final depth = int.tryParse(value?.trim() ?? '');
                        return depth == null || depth < -1
                            ? '请输入 -1 或非负整数'
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.info_outline),
                      title: Text('WebDAV 说明'),
                      subtitle: Text('支持同名歌词和文件夹封面；云歌单只读。'),
                    ),
                  ],
                  if (_editing &&
                      (_kind == SourceKind.webdav ||
                          _kind == SourceKind.subsonic))
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.shield_outlined),
                      subtitle: Text('此来源不支持更换服务器地址，请新增来源。'),
                    ),
                  if (_editing &&
                      widget.plugins != null &&
                      widget.source != null)
                    PluginSourceEditors(
                      service: widget.plugins!,
                      source: widget.source!,
                      disabled: _saving,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: Icon(_editing ? Icons.check : Icons.add_link),
                  label: Text(
                    _saving
                        ? (_keepLogin ? '正在保存…' : '正在验证…')
                        : _editing
                        ? (_keepLogin ? '保存' : '验证并保存')
                        : '连接并同步',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
