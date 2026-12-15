import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:dart_style/dart_style.dart';

const modules = {
  'PluginPlaybackTarget': 'plugins/plugin_playback_target',
  'LocalPlaylistActions': 'core/local_playlist_actions',
  'LibraryCatalog': 'data/library_catalog',
  'Appearance': 'core/appearance',
  'DesktopPreferences': 'core/desktop_preferences',
  'PlayerLayoutStore': 'core/player_layout_store',
  'SearchHistory': 'core/search_history',
  'RecommendationService': 'services/recommendation_service',
};
final enums = {'ThemeMode', 'PlaybackMode'};
final out = StringBuffer();
final signatures = StringBuffer();
final states = StringBuffer();
final enumTypes = <String, String>{'ThemeMode': "'system'|'light'|'dark'"};

String ts(String t) {
  if (t.endsWith('?')) return ts(t.substring(0, t.length - 1)) + ' | null';
  if (t.startsWith('List<'))
    return 'Array<' + ts(t.substring(5, t.length - 1)) + '>';
  if (t.startsWith('Map<String, '))
    return 'Record<string,' + ts(t.substring(12, t.length - 1)) + '>';
  return switch (t) {
    'int' || 'double' || 'Color' || 'Duration' => 'number',
    'void' => 'null',
    'bool' => 'boolean',
    'String' => 'string',
    'TrackRef' => 'SylphyTrackRef',
    'Track' => 'SylphyRootTrack',
    'PlaylistModel' => '{id:string; name:string; kind:"local"}',
    'CatalogQuery' => 'SylphyRootQuery',
    'CatalogPage' => 'SylphyRootPage',
    'LibraryViewPreferences' => 'SylphyRootView',
    'PlayerLayout' => 'Record<string,SylphyJson>',
    _ =>
      enumTypes[t] ?? (throw StateError('Missing TypeScript codec for ' + t)),
  };
}

final lib = Directory.fromUri(Platform.script.resolve('../../../lib/'));

String? codec(TypeAnnotation? type) {
  if (type is! NamedType) return null;
  final name = type.name2.lexeme;
  final args = type.typeArguments?.arguments;
  String? value;
  if (args != null) {
    if (name == 'List' && args.length == 1) {
      final item = codec(args.single);
      if (item != null) value = '$item.list';
    } else if (name == 'Map' &&
        args.length == 2 &&
        args.first.toSource() == 'String') {
      final item = codec(args.last);
      if (item != null) value = '$item.map';
    }
  } else {
    value = switch (name) {
      'int' => 'RootValue.integer',
      'String' => 'RootValue.string',
      'bool' => 'RootValue.boolean',
      'double' => 'RootValue.decimal',
      'Duration' => 'RootMusic.duration',
      'TrackRef' => 'RootMusic.ref',
      'CatalogQuery' => 'RootMusic.query',
      'Color' => 'RootValue.color',
      'LibraryViewPreferences' => 'RootValue.view',
      'PlayerLayout' => 'RootValue.layout',
      _ => enums.contains(name) ? 'RootValue.enumeration($name.values)' : null,
    };
  }
  if (value == null || type.question == null) return value;
  return '$value.nullable';
}

bool permitted(String cls, String name, String result) {
  if (name.startsWith('_') ||
      {'initialize', 'dispose', 'shutdown'}.contains(name))
    return false;
  return switch (cls) {
    'RecommendationService' => result != 'void',
    'Appearance' || 'DesktopPreferences' =>
      !name.toLowerCase().contains('background') &&
          !name.toLowerCase().contains('font'),
    'PlayerLayoutStore' => !name.endsWith('File'),
    _ => true,
  };
}

String constructor(ClassDeclaration cls) {
  final params = cls.members
      .whereType<ConstructorDeclaration>()
      .singleWhere((c) => c.name == null)
      .parameters
      .parameters;
  final parts = ['this._root'];
  final named = <String>[];
  for (final p in params) {
    final value = 'super.${p.name!.lexeme}';
    if (p.isNamed) {
      named.add(p.isRequiredNamed ? 'required $value' : value);
    } else {
      if (p.isOptional) throw UnsupportedError(p.toSource());
      parts.add(value);
    }
  }
  if (named.isNotEmpty) parts.add("{${named.join(',')}}");
  return parts.join(',');
}

const constraints = {
  'PluginPlaybackTarget.setSpeed.value': (0.5, 2),
  'PluginPlaybackTarget.setVolume.value': (0, 100),
  'LibraryCatalog.page.limit': (1, 250),
  'Appearance.update.visibility': (0.1, 0.4),
  'Appearance.update.lyricFont': (16, 56),
  'Appearance.update.miniLyricFont': (14, 32),
  'Appearance.update.desktopLyricFontSize': (12, 40),
};

void generate(String cls, ClassDeclaration node) {
  final overrides = StringBuffer();
  final props = <String, TypeAnnotation?>{};
  final setters = <String, String>{};
  final members = node.members.whereType<MethodDeclaration>().where(
    (m) => !m.isStatic,
  );
  for (final f in node.members.whereType<FieldDeclaration>().where(
    (f) => !f.isStatic,
  )) {
    for (final field in f.fields.variables) {
      props[field.name.lexeme] = f.fields.type;
    }
  }
  for (final m in members.where((m) => m.isGetter)) {
    props[m.name.lexeme] = m.returnType;
  }
  out.writeln(
    'class Root$cls extends $cls { final PluginRoot _root; Root$cls(${constructor(node)}) {',
  );
  methods:
  for (final m in members) {
    final name = m.name.lexeme;
    final rt = m.returnType;
    if (m.parameters == null ||
        m.typeParameters != null ||
        rt is! NamedType ||
        rt.name2.lexeme != 'Future' ||
        rt.question != null ||
        rt.typeArguments == null)
      continue;
    final result = rt.typeArguments!.arguments.single.toSource();
    if (!{
          'void',
          'int',
          'String',
          'bool',
          'Track?',
          'PlaylistModel',
          'CatalogPage',
        }.contains(result) ||
        !permitted(cls, name, result))
      continue;
    final id = '$cls.$name';
    final fields = <String>[];
    final spec = <String>[],
        values = <String>[],
        direct = <String>[],
        decoded = <String>[];
    final params = m.parameters!.parameters;
    var condition = "!_root.hooked('$id')";
    if (id == 'Appearance.saveLibraryView') condition = '!_root.active';
    for (final p in params) {
      final normal = p is DefaultFormalParameter ? p.parameter : p;
      if (normal is! SimpleFormalParameter || normal.name == null)
        continue methods;
      final key = normal.name!.lexeme;
      final type = normal.type;
      final c = codec(type);
      if (c == null || type == null) continue methods;
      final prefix = p.isNamed ? '$key:' : '';
      direct.add('$prefix$key');
      if (id == 'Appearance.update' && key == 'desktopLyricsEnabled') {
        condition += ' || $key != null';
        continue;
      }
      fields.add(key + (p.isOptional ? '?' : '') + ': ' + ts(type.toSource()));
      final options = <String>[];
      if (p.isOptional) {
        options.add('optional:true');
        if (p is DefaultFormalParameter && p.defaultValue != null) {
          if (p.defaultValue is! Literal) continue methods;
          options.add('fallback:${p.defaultValue!.toSource()}');
        }
      }
      final bounds = constraints['$id.$key'];
      if (bounds != null)
        options.add(
          'accept:(v)=>v==null || v is num && v>=${bounds.$1} && v<=${bounds.$2}',
        );
      spec.add("'$key':RootParameter($c,${options.join(',')})");
      values.add("'$key':$c.encode($key)");
      decoded.add("$prefix(a['$key'] as ${type.toSource()})");
      if (name.startsWith('set') && name.length > 3 && params.length == 1) {
        final prop = name[3].toLowerCase() + name.substring(4);
        if (props[prop]?.toSource() == type.toSource()) setters[prop] = name;
      }
    }
    signatures.writeln(
      "  '$id': {args: {${fields.join('; ')}}; result: ${ts(result)}};",
    );
    final call = "super.$name(${decoded.join(',')})";
    out.writeln(
      "_root.methods['$id']=RootMethod({${spec.join(',')}},'$result',(a) async {",
    );
    if (result == 'void') {
      out.writeln('await $call;return null;});');
    } else if (const {
      'Track?',
      'PlaylistModel',
      'CatalogPage',
    }.contains(result)) {
      out.writeln('return $call;});');
    } else {
      final guard = id == 'RecommendationService.dailyRefreshCount'
          ? ' && RecommendationService.allowedRefreshCounts.contains(v)'
          : '';
      out.writeln('return $call;},accept:(v)=> v is $result$guard);');
    }
    overrides.writeln(
      '@override Future<$result> $name${m.parameters!.toSource()} {',
    );
    overrides.writeln(
      "if($condition) return super.$name(${direct.join(',')});",
    );
    final original = result == 'void'
        ? "() async {await super.$name(${direct.join(',')}); return null;}"
        : "()=>super.$name(${direct.join(',')})";
    overrides.writeln(
      "return _root.intercept('$id',{${values.join(',')}},$original)",
    );
    overrides.writeln(
      result == 'void' ? '.then<void>((_){});}' : '.then((v)=>v as $result);}',
    );
  }
  if (cls == 'Appearance')
    setters['libraryViewPreferences'] = 'saveLibraryView';
  if (cls == 'PluginPlaybackTarget') {
    states.writeln(
      "  'PluginPlaybackTarget.playbackMode': " + ts('PlaybackMode') + ";",
    );
    out.writeln(
      "_root.bind('PluginPlaybackTarget.playbackMode',viewState,()=>snapshot.playbackMode,RootValue.enumeration(PlaybackMode.values),writer:'PluginPlaybackTarget.setPlaybackMode');",
    );
  }
  if (!const {
    'RecommendationService',
    'LibraryCatalog',
    'LocalPlaylistActions',
  }.contains(cls)) {
    for (final entry in props.entries) {
      final prop = entry.key;
      if (cls == 'PluginPlaybackTarget' &&
          const {
            'currentRef',
            'error',
            'selectedPluginId',
            'status',
            'targetLabel',
            'position',
            'queueEpoch',
            'targetEpoch',
            'showPicker',
          }.contains(prop))
        continue;
      if (prop.startsWith('_') ||
          prop == 'fontLabel' ||
          prop == 'fontFamily' ||
          prop.startsWith('download') ||
          prop == 'desktopLyricsEnabled')
        continue;
      final c = codec(entry.value);
      if (c == null) continue;
      final id = "'$cls.$prop'";
      states.writeln("  $id: " + ts(entry.value!.toSource()) + ";");
      final setter = setters[prop];
      out.writeln(
        "_root.bind($id, ${cls == 'PluginPlaybackTarget' ? 'viewState' : 'this'}, ()=>$prop, $c${setter == null ? '' : ", writer:'$cls.$setter'"});",
      );
    }
  }
  out.writeln('}\n$overrides\n}');
}

void main(List<String> args) {
  out.writeln(
    """// Generated by tool/plugins/root_generator/generate.dart. Do not edit.
import 'package:flutter/material.dart' show ThemeMode,Color;
import '../core/player_layout.dart';
import '../core/models.dart';
import 'plugin_root_music.dart';
import 'plugin_root.dart';
import 'plugin_root_value.dart';""",
  );
  final classes = <String, ClassDeclaration>{};
  for (final module in modules.entries) {
    final unit = parseString(
      content: File.fromUri(lib.uri.resolve('${module.value}.dart'))
          .readAsStringSync(),
    ).unit;
    for (final e in unit.declarations.whereType<EnumDeclaration>()) {
      enums.add(e.name.lexeme);
      enumTypes[e.name.lexeme] = e.constants
          .map((c) => "'" + c.name.lexeme + "'")
          .join('|');
    }
    classes[module.key] = unit.declarations
        .whereType<ClassDeclaration>()
        .singleWhere((c) => c.name.lexeme == module.key);
    out.writeln("import '../${module.value}.dart';");
  }
  final models = parseString(
    content: File.fromUri(lib.uri.resolve('core/models.dart'))
        .readAsStringSync(),
  ).unit;
  for (final e in models.declarations.whereType<EnumDeclaration>()) {
    enumTypes[e.name.lexeme] = e.constants
        .map((c) => "'" + c.name.lexeme + "'")
        .join('|');
  }
  classes.forEach(generate);
  final sdk = File.fromUri(lib.uri.resolve('../examples/plugins/sylphy.d.ts'));
  const marker = '// Generated Root index. Do not edit below this line.';
  final prior = sdk.readAsStringSync().replaceAll('\r\n', '\n');
  final next =
      prior.split(marker).first.trimRight() +
      '\n\n' +
      marker +
      '\ninterface SylphyRootMethods {\n' +
      signatures.toString() +
      '}\ninterface SylphyRootStates {\n' +
      states.toString() +
      '}\n';
  if (args.contains('--check')) {
    if (prior != next) throw StateError('Regenerate the TypeScript Root index');
  } else {
    sdk.writeAsStringSync(next);
  }
  final file = File.fromUri(
    lib.uri.resolve('plugins/plugin_root_generated.dart'),
  );
  final formatter = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  );
  final output = formatter.format(out.toString()).replaceAll('\r\n', '\n');
  if (args.contains('--check')) {
    if (file.readAsStringSync().replaceAll('\r\n', '\n') != output) {
      stderr.writeln(
        'Regenerate the Root adapters with dart run generate.dart',
      );
      exitCode = 1;
    }
  } else {
    file.writeAsStringSync(output);
  }
}
