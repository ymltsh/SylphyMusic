import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'plugin_configuration.dart';
import 'plugin_failures.dart';
import 'plugin_package_archive.dart';
export 'plugin_package_archive.dart' show pluginPackageLimit;
import 'plugin_network_scope.dart';
import 'plugin_services.dart';
import 'plugin_ui.dart';
import 'plugin_extension_points.dart';
import 'plugin_player_components.dart';
import 'plugin_player_styles.dart';
import 'plugin_source_adapter.dart';
import 'plugin_source_ui.dart';

const pluginApiVersion = '0.2.0';
const pluginScriptLimit = 1024 * 1024;
const supportedPluginPermissions = {
  'host.root',
  'sources.read',
  'storage.readwrite',
  'files.import',
  'files.export',
  'network.access',
  'network.websocket',
  'network.download',
  'network.tcp',
  'network.listen',
  'network.udp',
  'sources.endpoint.probe',
  'sources.endpoint.route',
  'sources.provide',
  'sources.configure',
  'library.read',
  'library.sort',
  'history.read',
  'listening.read',
  'player.read',
  'player.components',
  'player.styles',
  'ui.contribute',
  'ui.prompt',
  'services.call',
  'services.provide',
  'recommendations.order',
  'recommendations.provide',
  'search.provide',
  'artwork.provide',
  'lyrics.write',
  'player.control',
  'player.delegate',
  'playlists.read',
  'playlists.write',
  'playlists.edit',
  'playlists.delete',
  'favorites.read',
  'favorites.write',
  'lyrics.read',
  'lyrics.provide',
  'lyrics.transform',
  'artwork.read',
  'media.read',
  'tasks.schedule',
};

// Only existing records may contain retired permissions. Never grant them.
const retiredPluginPermissions = {'lan.discover', 'lan.connect', 'lan.advertise'};

String _field(Object? value, int max) {
  if (value is! String || value.trim().isEmpty || value.length > max ||
      value.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
    throw const FormatException('插件清单字段无效');
  }
  return value;
}

class PluginManifest {
  PluginManifest._({
    required this.id,
    required this.name,
    required this.version,
    required this.permissions,
    required this.commands,
    required this.configuration,
    required this.ui,
    required this.playerComponents,
    required this.playerStyles,
    required this.playerTargetPicker,
    required this.sourceProviders,
    required this.sourceEditor,
    required this.sourceConfiguration,
    required this.serviceExports,
  });

  final String id, name, version;
  final Set<String> permissions;
  final Map<String,Set<String>> serviceExports;
  final Map<String, String> commands;
  final List<PluginConfigField> configuration;
  final PluginUiContributions ui;
  final Map<String, PluginPlayerComponent> playerComponents;
  final Map<String, PluginPlayerStyle> playerStyles;
  final bool playerTargetPicker;
  final Map<String, String> sourceProviders;
  final PluginSourceEditor? sourceEditor;
  final Map<String, List<PluginConfigField>> sourceConfiguration;

  bool get requiresRetiredCapabilities => permissions.any(retiredPluginPermissions.contains);

  factory PluginManifest.parse(Object? raw, {bool installedRecord = false}) {
    if (raw is! Map || raw['apiVersion'] != pluginApiVersion) {
      throw const FormatException('插件 API 版本不兼容');
    }
    final id = _field(raw['id'], 96);
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$').hasMatch(id)) {
      throw const FormatException('插件 ID 无效');
    }
    final version = _field(raw['version'], 40);
    if (!RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$').hasMatch(version)) {
      throw const FormatException('插件版本无效');
    }
    final requested = raw['permissions'];
    if (requested is! List ||
        requested.any((item) => item is! String ||
            (!supportedPluginPermissions.contains(item) &&
              !(installedRecord && retiredPluginPermissions.contains(item))))) {
      throw const FormatException('插件请求了当前版本不支持的权限');
    }
    final playerTargetPicker = raw['playerTargetPicker'] ?? true;
    if (playerTargetPicker is! bool ||
        (!playerTargetPicker && !requested.contains('player.delegate'))) {
      throw const FormatException('播放目标入口声明无效');
    }
    final commands = <String, String>{};
    final entries = raw['commands'] ?? const <String, Object?>{};
    if (entries is! Map) {
      throw const FormatException('插件命令清单无效');
    }
    for (final item in entries.entries) {
      final key = _field(item.key, 96);
      if (!RegExp(r'^[a-zA-Z0-9_.-]+$').hasMatch(key)) {
        throw const FormatException('插件命令 ID 无效');
      }
      commands[key] = _field(item.value, 80);
    }
    final providers = parseSourceProviders(raw['sourceProviders'], requested.cast<String>().toSet());
    final ui = PluginUiContributions.parse(raw['ui'], commands);
    if (ui.hasNativeActions &&
        !requested.contains('ui.contribute')) {
      throw const FormatException('宿主菜单贡献需要 ui.contribute 权限');
    }
    if (ui.trackActions.isNotEmpty && !requested.contains('library.read')) {
      throw const FormatException('歌曲菜单贡献需要 library.read 权限');
    }
    if (ui.playlistActions.isNotEmpty && !requested.contains('playlists.read')) {
      throw const FormatException('歌单菜单贡献需要 playlists.read 权限');
    }
    return PluginManifest._(
      id: id,
      name: _field(raw['name'], 80),
      version: version,
      permissions: Set.unmodifiable(requested.cast<String>()),
      commands: Map.unmodifiable(commands),
      configuration: PluginConfigField.parseList(raw['configuration']),
      ui: ui,
      playerTargetPicker: playerTargetPicker,
      playerComponents: pluginFormatAt('playerComponents', () =>
          parsePlayerComponents(raw['playerComponents'], requested.cast<String>().toSet())),
      playerStyles: pluginFormatAt('playerStyles', () =>
          parsePlayerStyles(raw['playerStyles'], requested.cast<String>().toSet())),
      sourceProviders: providers,
      sourceEditor: PluginSourceEditor.parse(raw['sourceEditor'], requested.cast<String>().toSet()),
      sourceConfiguration: parseSourceConfiguration(raw['sourceConfiguration'], providers),
      serviceExports: parseServiceExports(raw['services'],requested.cast<String>().toSet()),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'version': version,
    'apiVersion': pluginApiVersion,
    'permissions': permissions.toList(),
    'commands': commands,
    if(serviceExports.isNotEmpty) 'services': {for(final e in serviceExports.entries)e.key:e.value.toList()},
    if (!ui.isEmpty) 'ui': ui.toJson(),
    if (sourceProviders.isNotEmpty) 'sourceProviders': sourceProviders,
    if (sourceEditor != null) 'sourceEditor': sourceEditor!.toJson(),
    if (sourceConfiguration.isNotEmpty) 'sourceConfiguration': {
      for (final item in sourceConfiguration.entries)
        item.key: item.value.map((field) => field.toJson()).toList(),
    },
    if (!playerTargetPicker) 'playerTargetPicker': false,
    if (playerComponents.isNotEmpty) 'playerComponents': {
      for (final item in playerComponents.entries) item.key: item.value.toJson(),
    },
    if (playerStyles.isNotEmpty) 'playerStyles': {
      for (final item in playerStyles.entries) item.key: item.value.toJson(),
    },
    if (configuration.isNotEmpty)
      'configuration': configuration.map((field) => field.toJson()).toList(),
  };
}

class PluginPackage {
  PluginPackage._(this.manifest, this.script, this.digest, this._bytes, this._assets);
  final PluginManifest manifest;
  final String script, digest;
  final Uint8List _bytes;
  final Map<String, Uint8List> _assets;

  /// The digest identifies the entire approved package, including assets.
  Uint8List exportBytes() => Uint8List.fromList(_bytes);
  String get packageDigest => digest;
  Uint8List? asset(String path) {
    final bytes = _assets[path];
    return bytes == null ? null : Uint8List.fromList(bytes);
  }
  bool hasAsset(String path) => _assets.containsKey(path);

  /// Package parsing, integrity checking and text decoding run off the UI isolate.
  static Future<PluginPackage> read(String path) => compute(_readPackage, path);

  static Future<PluginPackage> fromBytes(Uint8List bytes) =>
      compute(_parsePackage, bytes);
}

Future<Uint8List> _boundedRead(File file, int limit) async {
  final buffer = BytesBuilder(copy: false);
  await for (final bytes in file.openRead()) {
    if (buffer.length + bytes.length > limit) {
      throw const FormatException('插件文件过大');
    }
    buffer.add(bytes);
  }
  return buffer.takeBytes();
}

Future<PluginPackage> _readPackage(String path) async =>
    _parsePackage(await _boundedRead(File(path), pluginPackageLimit));

PluginPackage _parsePackage(Uint8List input) {
  if (input.length > pluginPackageLimit) {
    throw const FormatException('插件文件过大');
  }
  final bytes = Uint8List.fromList(input);
  final entries = pluginFormatAt('ZIP 安装包', () => readPluginArchive(bytes));
  final manifestBytes = entries.remove('manifest.json')!;
  final scriptBytes = entries.remove('main.js')!;
  if (manifestBytes.length > pluginScriptLimit ||
      scriptBytes.isEmpty || scriptBytes.length > pluginScriptLimit) {
    throw const FormatException('插件清单或脚本无效');
  }
  final manifest = pluginFormatAt('manifest.json', () =>
      PluginManifest.parse(decodePluginJson(manifestBytes, 'JSON')));
  final styles = <PluginPlayerStyle>[
    ...manifest.playerStyles.values,
    for (final component in manifest.playerComponents.values)
      if (component.visual != null) component.visual!,
  ];
  for (final style in styles) {
    for (final layer in style.layers.expand((node) => node.descendants)) {
      if (layer.asset != null && !entries.containsKey(layer.asset)) {
        throw const FormatException('视觉样式引用了不存在的包内资源');
      }
    }
  }
  final script = pluginFormatAt('main.js', () => utf8.decode(scriptBytes));
  if (script.trim().isEmpty) throw const FormatException('插件脚本无效');
  return PluginPackage._(manifest, script, sha256.convert(bytes).toString(),
      bytes, Map.unmodifiable(entries));
}

class InstalledPlugin {
  InstalledPlugin({
    required this.manifest,
    required this.digest,
    required this.enabled,
    Map<String, Object?> values = const {},
    this.previous,
    this.catalogSource,
    Set<String> selectedExtensions = const {},
    Set<String>? grantedPermissions,
    Set<String>? networkOrigins,
  }) : networkOrigins = networkOrigins == null ? null : Set.unmodifiable(networkOrigins), values = Map.unmodifiable(values),
       grantedPermissions = Set.unmodifiable(
         (grantedPermissions ?? manifest.permissions)
             .intersection(manifest.permissions).difference({'host.root'}),
       ),
       selectedExtensions = Set.unmodifiable(selectedExtensions);
  final PluginManifest manifest;
  final String digest;
  final bool enabled;
  final Map<String, Object?> values;
  final InstalledPlugin? previous;
  final String? catalogSource;
  final Set<String> selectedExtensions;
  /// User approvals, independent of package declarations.
  final Set<String> grantedPermissions;
  /// Null = broad grant; empty = deny all destinations.
  final Set<String>? networkOrigins;
  String get id => manifest.id;

  factory InstalledPlugin.parse(Object? raw, {bool allowPrevious = true}) {
    if (raw is! Map || raw['digest'] is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(raw['digest'] as String) ||
        raw['enabled'] is! bool) {
      throw const FormatException('插件安装记录无效');
    }
    final manifest = PluginManifest.parse(raw['manifest'], installedRecord: true);
    final grants = raw.containsKey('grantedPermissions')
        ? raw['grantedPermissions'] : manifest.permissions.toList();
    if (grants is! List ||
        grants.any((item) => item is! String || !manifest.permissions.contains(item))) {
      throw const FormatException('插件授权记录无效');
    }
    final source = raw['catalogSource'];
    if (source != null && (source is! String || source.length > 8192 || source.isEmpty)) {
      throw const FormatException('插件来源记录无效');
    }
    final previousRaw = raw['previous'];
    if (!allowPrevious && previousRaw != null) {
      throw const FormatException('插件版本记录无效');
    }
    final previous = previousRaw == null ? null :
        InstalledPlugin.parse(previousRaw, allowPrevious: false);
    if (previous != null && (previous.id != manifest.id || previous.enabled)) {
      throw const FormatException('插件版本记录无效');
    }
    return InstalledPlugin(
      manifest: manifest,
      digest: raw['digest'] as String,
      enabled: !manifest.requiresRetiredCapabilities && (raw['enabled'] as bool),
      values: PluginConfigField.resolve(manifest.configuration, raw['values']),
      previous: previous,
      catalogSource: source as String?,
      selectedExtensions: parseSelectedExtensions(raw['selectedExtensions'], manifest.permissions),
      grantedPermissions: grants.cast<String>().toSet(),
      networkOrigins: PluginNetworkScope.parse(raw['networkOrigins']),
    );
  }

  InstalledPlugin withEnabled(bool value) => InstalledPlugin(
    manifest: manifest,
    digest: digest,
    enabled: value,
    values: values,
    previous: previous,
    catalogSource: catalogSource,
    selectedExtensions: selectedExtensions,
    grantedPermissions: grantedPermissions,
    networkOrigins: networkOrigins,
  );

  InstalledPlugin withValues(Map<String, Object?> value) => InstalledPlugin(
    manifest: manifest, digest: digest, enabled: enabled,
    values: value, previous: previous, catalogSource: catalogSource,
    selectedExtensions: selectedExtensions,
    grantedPermissions: grantedPermissions,
    networkOrigins: networkOrigins,
  );

  InstalledPlugin withExtensions(Set<String> value) => InstalledPlugin(
    manifest: manifest, digest: digest, enabled: enabled,
    values: values, previous: previous, catalogSource: catalogSource, selectedExtensions: value,
    grantedPermissions: grantedPermissions,
    networkOrigins: networkOrigins,
  );

  InstalledPlugin withGrantedPermissions(Set<String> value, {Set<String>? origins, bool replaceOrigins = false}) => InstalledPlugin(
    manifest: manifest, digest: digest, enabled: enabled,
    values: values, previous: previous, catalogSource: catalogSource,
    selectedExtensions: selectedExtensions,
    grantedPermissions: value,
    networkOrigins: replaceOrigins ? origins : networkOrigins,
  );

  InstalledPlugin snapshot() => InstalledPlugin(
    manifest: manifest, digest: digest, enabled: false, values: values, catalogSource: catalogSource,
    grantedPermissions: grantedPermissions,
    networkOrigins: networkOrigins,
  );

  Map<String, Object?> toJson() => {
    'manifest': manifest.toJson(),
    'digest': digest,
    'enabled': enabled,
    'grantedPermissions': grantedPermissions.toList()..sort(),
    if (networkOrigins != null) 'networkOrigins': networkOrigins!.toList()..sort(),
    'values': values,
    if (selectedExtensions.isNotEmpty) 'selectedExtensions': selectedExtensions.toList(),
    if (previous != null) 'previous': previous!.toJson(),
    if (catalogSource != null) 'catalogSource': catalogSource,
  };
}

/// Registry stores metadata; the immutable approved package lives in the
/// private app directory. Assets are read by package-relative name, never extracted.
class PluginStore {
  PluginStore(this.root);
  final Directory root;

  final _assetReads = <String, Future<PluginPackage>>{};

  File _package(InstalledPlugin plugin) =>
      File(p.join(root.path, plugin.id, plugin.digest + '.sylphyplugin'));

  List<InstalledPlugin> decode(String? value) {
    if (value == null) return [];
    final raw = jsonDecode(value);
    if (raw is! List) {
      throw const FormatException('插件安装记录无效');
    }
    final records = raw.map(InstalledPlugin.parse).toList();
    if (records.map((item) => item.id).toSet().length != records.length) {
      throw const FormatException('插件安装记录重复');
    }
    return records;
  }

  String encode(List<InstalledPlugin> records) {
    // The registry contains normalized manifests and one rollback record.
    // The package's own resource budgets bound each entry independently;
    // do not make unrelated installed plugins share a tiny aggregate cap.
    return jsonEncode(records.map((item) => item.toJson()).toList());
  }

  Future<void> write(InstalledPlugin record, PluginPackage package) async {
    final file = _package(record);
    if (package.digest != record.digest || package.manifest.id != record.id) {
      throw const FormatException('插件内容校验失败');
    }
    await file.parent.create(recursive: true);
    if (await file.exists()) {
      await _verifiedPackage(record);
      return;
    }
    final temporary = File(file.path + '.tmp');
    try {
      await temporary.writeAsBytes(package.exportBytes(), flush: true);
      await temporary.rename(file.path);
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
  }

  Future<PluginPackage> _verifiedPackage(InstalledPlugin plugin) async {
    final package = await PluginPackage.read(_package(plugin).path);
    if (package.digest != plugin.digest ||
        jsonEncode(package.manifest.toJson()) != jsonEncode(plugin.manifest.toJson())) {
      throw const FormatException('插件内容已改变，请重新安装');
    }
    return package;
  }

  Future<String> verifiedSource(InstalledPlugin plugin) async =>
      (await _verifiedPackage(plugin)).script;

  Future<Uint8List?> verifiedAsset(InstalledPlugin plugin, String path) async {
    if (!isPluginAssetPath(path)) return null;
    final key = _package(plugin).path;
    final pending = _assetReads.putIfAbsent(key, () => _verifiedPackage(plugin));
    try {
      final package = await pending;
      // Validate the requested registry declaration even when sharing a read.
      if (jsonEncode(package.manifest.toJson()) != jsonEncode(plugin.manifest.toJson())) {
        throw const FormatException('插件内容已改变，请重新安装');
      }
      return package.asset(path);
    } finally {
      if (identical(_assetReads[key], pending)) _assetReads.remove(key);
    }
  }

  Future<void> remove(InstalledPlugin plugin) async {
    final file = _package(plugin);
    if (await file.exists()) await file.delete();
  }
}
