/// Declarative settings: a plugin defines fields, the user owns their values.
/// This deliberately does not offer encrypted secret storage.
class PluginConfigField {
  const PluginConfigField._(
    this.key, this.label, this.type, this.initial, this.options,
  );
  final String key, label, type;
  final Object initial;
  final Map<String, String> options;

  bool accepts(Object? value) => switch (type) {
    'boolean' => value is bool,
    'integer' => value is int && value >= -2147483648 && value <= 2147483647,
    'text' => value is String && value.length <= 2048,
    'select' => value is String && options.containsKey(value),
    _ => false,
  };

  static List<PluginConfigField> parseList(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List || raw.length > 24) {
      throw const FormatException('插件配置清单无效');
    }
    final result = <PluginConfigField>[];
    final seen = <String>{};
    for (final item in raw) {
      if (item is! Map) throw const FormatException('插件配置字段无效');
      final key = item['key'];
      final label = item['label'];
      final type = item['type'];
      final initial = item['default'];
      if (key is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,64}$').hasMatch(key) ||
          !seen.add(key) || label is! String || label.trim().isEmpty ||
          label.length > 100 || type is! String ||
          !['text', 'boolean', 'integer', 'select'].contains(type) ||
          initial == null) {
        throw const FormatException('插件配置字段无效');
      }
      final options = <String, String>{};
      if (type == 'select') {
        final entries = item['options'];
        if (entries is! Map || entries.isEmpty || entries.length > 24) {
          throw const FormatException('插件配置选项无效');
        }
        for (final entry in entries.entries) {
          final value = entry.key;
          final title = entry.value;
          if (value is! String || value.isEmpty || value.length > 128 ||
              title is! String || title.isEmpty || title.length > 100) {
            throw const FormatException('插件配置选项无效');
          }
          options[value] = title;
        }
      }
      final field = PluginConfigField._(
        key, label, type, initial, Map.unmodifiable(options),
      );
      if (!field.accepts(initial)) {
        throw const FormatException('插件配置默认值无效');
      }
      result.add(field);
    }
    return List.unmodifiable(result);
  }

  static Map<String, Object?> resolve(
    List<PluginConfigField> fields, Object? raw, {bool strict = false},
  ) {
    final values = raw is Map ? raw : const {};
    if (strict && (raw is! Map || values.length != fields.length)) {
      throw const FormatException('插件配置无效');
    }
    final result = <String, Object?>{};
    for (final field in fields) {
      final value = values[field.key];
      if (field.accepts(value)) {
        result[field.key] = value;
      } else if (strict) {
        throw const FormatException('插件配置值无效');
      } else {
        result[field.key] = field.initial;
      }
    }
    return result;
  }

  Map<String, Object?> toJson() => {
    'key': key, 'label': label, 'type': type, 'default': initial,
    if (type == 'select') 'options': options,
  };
}
