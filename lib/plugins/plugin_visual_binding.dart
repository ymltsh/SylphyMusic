/// Typed, pure expression tree. Compiled once from manifest JSON, evaluated
/// only for a native visual consumer. Never executes guest code.
import 'plugin_failures.dart';

const visualNumericSources = {
  'playback.progress', 'playback.positionMs', 'playback.durationMs',
  'playback.speed', 'playback.volume', 'layout.width', 'layout.height',
  'queue.index', 'queue.length',
  'interaction.x','interaction.y','interaction.dx','interaction.dy',
  'interaction.value','interaction.progress','interaction.volume',
};
const visualBooleanSources = {'playback.playing', 'playback.hasDuration','interaction.dragging'};
const visualTextSources = {
  'track.title', 'track.artist', 'track.album',
  'playback.positionText', 'playback.durationText',
};

class VisualExpression {
  const VisualExpression._(this.kind, this.value, this.args, this.isBoolean);
  final String kind;
  final Object value;
  final List<VisualExpression> args;
  final bool isBoolean;
  int get cost => 1 + args.fold<int>(0, (n, a) => n + a.cost);
  bool get usesPlayback => kind == 'bind' && ((value as String).startsWith('playback.') ||
      (value as String).startsWith('queue.') || value=='interaction.progress' || value=='interaction.volume') ||
      args.any((a) => a.usesPlayback);

  bool get usesQueue => kind=='bind' && (value as String).startsWith('queue.') ||
      args.any((a)=>a.usesQueue);

  /// Recognizes the legacy implicit rotation contract for manifest normalization.
  /// New explicit transitions can select any numeric bound property.
  bool get isDiscretePlaybackValue => !isBoolean && usesPlayback &&
      _onlyPlaybackBooleanInputs;
  bool get _onlyPlaybackBooleanInputs => kind == 'bind'
      ? const {'playback.playing', 'playback.hasDuration'}.contains(value)
      : args.every((arg) => arg._onlyPlaybackBooleanInputs);

  static Never _invalid() => throw const FormatException('视觉表达式类型或结构无效');

  factory VisualExpression.parse(Object? raw, {int depth = 0,
      Map<String,bool> scope = const {}}) {
    if (depth > 16) throw const FormatException('视觉表达式嵌套深度超过 16');
    if (raw is bool) return VisualExpression._('literal', raw, const [], true);
    if (raw is num && raw.isFinite) {
      return VisualExpression._('literal', raw.toDouble(), const [], false);
    }
    if (raw is! Map) _invalid();
    if (raw.length == 1 && raw['bind'] is String) {
      final name = raw['bind'] as String;
      if (!visualNumericSources.contains(name) && !visualBooleanSources.contains(name) &&
          !scope.containsKey(name)) {
        throw const FormatException('视觉表达式 bind 引用了未知或不在当前作用域的数据');
      }
      return VisualExpression._('bind', name, const [], scope[name] ?? visualBooleanSources.contains(name));
    }
    if (raw.length != 2 || raw['op'] is! String || raw['args'] is! List) _invalid();
    final op = raw['op'] as String;
    final input = raw['args'] as List;
    final arity = switch (op) {
      'abs' || 'neg' || 'not' => 1,
      'clamp' || 'lerp' || 'if' => 3,
      'add' || 'sub' || 'mul' || 'div' || 'mod' || 'min' || 'max' ||
      'lt' || 'lte' || 'gt' || 'gte' || 'eq' || 'and' || 'or' => 2,
      _ => -1,
    };
    if (arity < 0) throw const FormatException('视觉表达式 op 不受支持');
    if (input.length != arity) throw FormatException('视觉表达式 $op 需要 $arity 个参数');
    final args = input.map((a) => VisualExpression.parse(a, depth: depth + 1, scope: scope)).toList();
    final bool boolean;
    if (op == 'if') {
      if (!args[0].isBoolean || args[1].isBoolean != args[2].isBoolean) _invalid();
      boolean = args[1].isBoolean;
    } else if (op == 'and' || op == 'or' || op == 'not') {
      if (args.any((a) => !a.isBoolean)) _invalid();
      boolean = true;
    } else if (op == 'eq') {
      if (args[0].isBoolean != args[1].isBoolean) _invalid();
      boolean = true;
    } else {
      if (args.any((a) => a.isBoolean)) _invalid();
      boolean = const {'lt','lte','gt','gte'}.contains(op);
    }
    return VisualExpression._('op', op, List.unmodifiable(args), boolean);
  }

  Object toJson() => switch (kind) {
    'literal' => value,
    'bind' => {'bind': value},
    _ => {'op': value, 'args': args.map((a) => a.toJson()).toList()},
  };

  /// Missing data, zero divisors and nonfinite results propagate as null.
  /// Conditional and boolean operators short-circuit.
  Object? evaluate(Object? Function(String) lookup) {
    if (kind == 'literal') return value;
    if (kind == 'bind') {
      final v = lookup(value as String);
      if (isBoolean) return v is bool ? v : null;
      return v is num && v.isFinite ? v.toDouble() : null;
    }
    final a = args[0].evaluate(lookup);
    if (a == null) return null;
    if (value == 'if') return args[a == true ? 1 : 2].evaluate(lookup);
    if (value == 'not') return a != true;
    if (value == 'and' && a == false) return false;
    if (value == 'or' && a == true) return true;
    if (value == 'abs') return (a as double).abs();
    if (value == 'neg') return -(a as double);
    final b = args[1].evaluate(lookup);
    if (b == null) return null;
    if (value == 'eq') return a == b;
    if (value == 'and' || value == 'or') return b;
    final x = a as double, y = b as double;
    if (value == 'lt') return x < y;
    if (value == 'lte') return x <= y;
    if (value == 'gt') return x > y;
    if (value == 'gte') return x >= y;
    double? result;
    switch (value) {
      case 'add': result = x + y;
      case 'sub': result = x - y;
      case 'mul': result = x * y;
      case 'div': result = y == 0 ? null : x / y;
      case 'mod': result = y == 0 ? null : x % y;
      case 'min': result = x < y ? x : y;
      case 'max': result = x > y ? x : y;
      case 'clamp':
      case 'lerp':
        final z = args[2].evaluate(lookup) as double?;
        if (z == null) return null;
        result = value == 'clamp'
            ? (y <= z ? x.clamp(y, z).toDouble() : null)
            : x + (y - x) * z;
    }
    return result != null && result.isFinite ? result : null;
  }
}

const visualBoundRanges = <String,(double,double)>{
  'opacity': (0,1), 'rotation': (-36000,36000),
  'scaleX': (.01,4), 'scaleY': (.01,4),
  'translateX': (-4,4), 'translateY': (-4,4),
  'progress': (0,1),
};

Map<String,VisualExpression> parseVisualBindings(Object? raw, String kind,
    {Map<String,bool> scope = const {}}) {
  if (raw == null) return const {};
  if (raw is! Map || raw.keys.any((key) => key is! String)) {
    throw const FormatException('视觉属性绑定无效');
  }
  final result = <String,VisualExpression>{};
  for (final entry in raw.entries) {
    final key = entry.key as String;
    if ((key != 'visible' && !visualBoundRanges.containsKey(key)) ||
        (key == 'progress' && kind != 'ring')) {
      throw const FormatException('不支持的视觉绑定属性');
    }
    final expression = pluginFormatAt('bindings.$key', () =>
        VisualExpression.parse(entry.value, scope: scope));
    if (expression.isBoolean != (key == 'visible')) {
      throw const FormatException('视觉属性绑定类型不匹配');
    }
    result[key] = expression;
  }
  return Map.unmodifiable(result);
}
