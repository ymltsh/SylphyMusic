import 'plugin_native_action.dart';
import 'plugin_visual_binding.dart';

/// Instance-local ephemeral values, not guest storage or layout parameters.
Map<String,Object> parseVisualState(Object? raw) {
  if (raw == null) return const {};
  if (raw is! Map) throw const FormatException('视觉实例状态无效');
  final result = <String,Object>{};
  for (final entry in raw.entries) {
    final key = entry.key, value = entry.value;
    if (key is! String || !RegExp(r'^[A-Za-z_][A-Za-z0-9_]{0,63}$').hasMatch(key) ||
        (value is! bool && (value is! num || !value.isFinite))) {
      throw const FormatException('视觉实例状态无效');
    }
    result[key] = value is num ? value.toDouble() : value as bool;
  }
  return Map.unmodifiable(result);
}

class VisualRepeat {
  const VisualRepeat(this.count,this.limit,{this.source});
  final VisualExpression? count;
  final String? source;
  final int limit;
  factory VisualRepeat.parse(Object? raw,Map<String,bool> scope,
      Map<String,Map<String,String>> collections) {
    if (raw is! Map || raw.length != 2 || raw['limit'] is! int) {
      throw const FormatException('重复节点声明无效');
    }
    final limit=raw['limit'] as int;
    final source=raw['source'];
    if(source!=null){
      if(source is! String || !collections.containsKey(source) || limit<1 || limit>128){
        throw const FormatException('重复集合来源无效');
      }
      return VisualRepeat(null,limit,source:source);
    }
    final count=VisualExpression.parse(raw['count'],scope:scope);
    if (limit<1 || limit>128 || count.isBoolean) {
      throw const FormatException('重复节点数量无效');
    }
    return VisualRepeat(count,limit);
  }
  Map<String,Object> toJson()=>{if(source!=null)'source':source! else 'count':count!.toJson(),'limit':limit};
}

const visualGestureScope = {
  'gesture.x': false, 'gesture.y': false,
  'gesture.dx': false, 'gesture.dy': false,
  'gesture.velocityX': false, 'gesture.velocityY': false,
};

/// A playback command authorized by a gesture, to be consumed by one named
/// property transition. The expression is evaluated at the gesture, not later.
class VisualDeferredAction {
  const VisualDeferredAction(this.transition,this.action,this.value);
  final String transition;
  final PluginNativeAction action;
  final VisualExpression? value;
  factory VisualDeferredAction.parse(Object? raw,Map<String,bool> scope){
    if(raw is! Map || raw.keys.any((k)=>!const {'transition','nativeAction','value'}.contains(k)) ||
        raw['transition'] is! String ||
        !RegExp(r'^[A-Za-z_][A-Za-z0-9_]{0,63}
  const VisualTap(this.label, {this.key, this.value, this.nativeAction,
    this.condition, this.thenAction, this.otherwiseAction,this.deferred});
  final String label;
  final String? key;
  final VisualExpression? value, condition;
  final PluginNativeAction? nativeAction;
  final VisualTap? thenAction, otherwiseAction;
  final VisualDeferredAction? deferred;

  Iterable<VisualTap> get leaves sync* {
    if (condition == null) {
      yield this;
    } else {
      yield* thenAction!.leaves;
      if (otherwiseAction != null) yield* otherwiseAction!.leaves;
    }
  }

  bool get usesQueue => value?.usesQueue==true || condition?.usesQueue==true ||
      thenAction?.usesQueue==true || otherwiseAction?.usesQueue==true || deferred?.value?.usesQueue==true;

  int get cost => 1 + (value?.cost ?? 0) + (condition?.cost ?? 0) +
      (thenAction?.cost ?? 0) + (otherwiseAction?.cost ?? 0) +
      (deferred==null?0:1+(deferred!.value?.cost??0));

  VisualTap? resolve(Object? Function(String) lookup) {
    final test = condition;
    if (test == null) return this;
    final result = test.evaluate(lookup);
    if (result is! bool) return null;
    return (result ? thenAction : otherwiseAction)?.resolve(lookup);
  }

  factory VisualTap.parse(Object? raw, Map<String,bool> scope, {int depth = 0}) {
    if (depth > 16) throw const FormatException('视觉动作嵌套过深');
    if (raw is! Map || raw['label'] is! String ||
        (raw['label'] as String).trim().isEmpty || (raw['label'] as String).length>80) {
      throw const FormatException('视觉点击动作缺少有效名称');
    }
    final label=raw['label'] as String;
    final eventScope={...scope,...visualGestureScope};
    if (raw.containsKey('when')) {
      if (raw.keys.any((k) => !const {'label', 'when', 'then', 'otherwise'}.contains(k)) ||
          !raw.containsKey('then')) {
        throw const FormatException('视觉条件动作无效');
      }
      final condition = VisualExpression.parse(raw['when'], scope: eventScope);
      if (!condition.isBoolean) throw const FormatException('视觉条件动作需要布尔表达式');
      return VisualTap(label, condition: condition,
        thenAction: VisualTap.parse(raw['then'], scope, depth: depth + 1),
        otherwiseAction: raw['otherwise'] == null ? null :
            VisualTap.parse(raw['otherwise'], scope, depth: depth + 1));
    }
    if (raw.containsKey('nativeAction') &&
        (raw.length==2 || (raw.length==3 && raw.containsKey('value')))) {
      final deferred=raw.containsKey('value');
      final action=PluginNativeAction.parse(raw['nativeAction'],deferredValue:deferred);
      final expression=deferred?VisualExpression.parse(raw['value'],scope:eventScope):null;
      if(expression?.isBoolean==true)throw const FormatException('视觉动作数值无效');
      return VisualTap(label,nativeAction:action,value:expression);
    }
    final key=raw['set'];
    if (raw.keys.any((k)=>!const {'label','set','value','after'}.contains(k)) ||
        key is! String || !scope.containsKey('state.$key')) {
      throw const FormatException('视觉点击动作状态无效');
    }
    final expression=VisualExpression.parse(raw['value'],scope:eventScope);
    if (expression.isBoolean!=scope['state.$key']) {
      throw const FormatException('视觉点击动作类型不匹配');
    }
    return VisualTap(label,key:key,value:expression,
      deferred:raw.containsKey('after')?VisualDeferredAction.parse(raw['after'],eventScope):null);
  }
  Map<String,Object> toJson()=>{'label':label,
    if(condition!=null)...{'when':condition!.toJson(),'then':thenAction!.toJson(),
      if(otherwiseAction!=null)'otherwise':otherwiseAction!.toJson()},
    if(key!=null)...{'set':key!,'value':value!.toJson(),
      if(deferred!=null)'after':deferred!.toJson()},
    if(nativeAction!=null)'nativeAction':{'type':nativeAction!.kind.wire,
      if(nativeAction!.id!=null)'id':nativeAction!.id!,
      if(nativeAction!.value!=null)'value':nativeAction!.value!},
    if(nativeAction!=null && value!=null)'value':value!.toJson(),
  };
}

/// A reference into the foreground playback target, never a guest-owned
/// resource handle. Index selection and wrapping policy belong to the plugin.
class VisualMediaSource {
  const VisualMediaSource(this.index, this.relative);
  final VisualExpression index;
  final bool relative;

  factory VisualMediaSource.parse(Object? raw, Map<String,bool> scope) {
    if (raw is! Map || raw.length != 1 ||
        (!raw.containsKey('index') && !raw.containsKey('offset'))) {
      throw const FormatException('视觉媒体来源无效');
    }
    final relative = raw.containsKey('offset');
    final index = VisualExpression.parse(raw[relative ? 'offset' : 'index'],
        scope: scope);
    if (index.isBoolean) throw const FormatException('媒体索引需要数值');
    return VisualMediaSource(index, relative);
  }

  Map<String,Object> toJson()=>{relative ? 'offset' : 'index':index.toJson()};
}
).hasMatch(raw['transition'] as String)){
      throw const FormatException('延迟动作需要有效的过渡标识');
    }
    final dynamicValue=raw.containsKey('value');
    final action=PluginNativeAction.parse(raw['nativeAction'],deferredValue:dynamicValue);
    if(!action.kind.isPlaybackControl)throw const FormatException('仅播放控制支持延迟动作');
    final value=dynamicValue?VisualExpression.parse(raw['value'],scope:scope):null;
    if(value?.isBoolean==true)throw const FormatException('延迟动作数值无效');
    return VisualDeferredAction(raw['transition'] as String,action,value);
  }
  Map<String,Object> toJson()=>{'transition':transition,
    'nativeAction':{'type':action.kind.wire,if(action.value!=null)'value':action.value!},
    if(value!=null)'value':value!.toJson()};
}

class VisualTap {
  const VisualTap(this.label, {this.key, this.value, this.nativeAction,
    this.condition, this.thenAction, this.otherwiseAction});
  final String label;
  final String? key;
  final VisualExpression? value, condition;
  final PluginNativeAction? nativeAction;
  final VisualTap? thenAction, otherwiseAction;

  Iterable<VisualTap> get leaves sync* {
    if (condition == null) {
      yield this;
    } else {
      yield* thenAction!.leaves;
      if (otherwiseAction != null) yield* otherwiseAction!.leaves;
    }
  }

  bool get usesQueue => value?.usesQueue==true || condition?.usesQueue==true ||
      thenAction?.usesQueue==true || otherwiseAction?.usesQueue==true;

  int get cost => 1 + (value?.cost ?? 0) + (condition?.cost ?? 0) +
      (thenAction?.cost ?? 0) + (otherwiseAction?.cost ?? 0);

  VisualTap? resolve(Object? Function(String) lookup) {
    final test = condition;
    if (test == null) return this;
    final result = test.evaluate(lookup);
    if (result is! bool) return null;
    return (result ? thenAction : otherwiseAction)?.resolve(lookup);
  }

  factory VisualTap.parse(Object? raw, Map<String,bool> scope, {int depth = 0}) {
    if (depth > 16) throw const FormatException('视觉动作嵌套过深');
    if (raw is! Map || raw['label'] is! String ||
        (raw['label'] as String).trim().isEmpty || (raw['label'] as String).length>80) {
      throw const FormatException('视觉点击动作缺少有效名称');
    }
    final label=raw['label'] as String;
    final eventScope={...scope,...visualGestureScope};
    if (raw.containsKey('when')) {
      if (raw.keys.any((k) => !const {'label', 'when', 'then', 'otherwise'}.contains(k)) ||
          !raw.containsKey('then')) {
        throw const FormatException('视觉条件动作无效');
      }
      final condition = VisualExpression.parse(raw['when'], scope: eventScope);
      if (!condition.isBoolean) throw const FormatException('视觉条件动作需要布尔表达式');
      return VisualTap(label, condition: condition,
        thenAction: VisualTap.parse(raw['then'], scope, depth: depth + 1),
        otherwiseAction: raw['otherwise'] == null ? null :
            VisualTap.parse(raw['otherwise'], scope, depth: depth + 1));
    }
    if (raw.containsKey('nativeAction') &&
        (raw.length==2 || (raw.length==3 && raw.containsKey('value')))) {
      final deferred=raw.containsKey('value');
      final action=PluginNativeAction.parse(raw['nativeAction'],deferredValue:deferred);
      final expression=deferred?VisualExpression.parse(raw['value'],scope:eventScope):null;
      if(expression?.isBoolean==true)throw const FormatException('视觉动作数值无效');
      return VisualTap(label,nativeAction:action,value:expression);
    }
    final key=raw['set'];
    if (raw.length!=3 || key is! String || !scope.containsKey('state.$key')) {
      throw const FormatException('视觉点击动作状态无效');
    }
    final expression=VisualExpression.parse(raw['value'],scope:eventScope);
    if (expression.isBoolean!=scope['state.$key']) {
      throw const FormatException('视觉点击动作类型不匹配');
    }
    return VisualTap(label,key:key,value:expression);
  }
  Map<String,Object> toJson()=>{'label':label,
    if(condition!=null)...{'when':condition!.toJson(),'then':thenAction!.toJson(),
      if(otherwiseAction!=null)'otherwise':otherwiseAction!.toJson()},
    if(key!=null)...{'set':key!,'value':value!.toJson()},
    if(nativeAction!=null)'nativeAction':{'type':nativeAction!.kind.wire,
      if(nativeAction!.id!=null)'id':nativeAction!.id!,
      if(nativeAction!.value!=null)'value':nativeAction!.value!},
    if(nativeAction!=null && value!=null)'value':value!.toJson(),
  };
}

/// A reference into the foreground playback target, never a guest-owned
/// resource handle. Index selection and wrapping policy belong to the plugin.
class VisualMediaSource {
  const VisualMediaSource(this.index, this.relative);
  final VisualExpression index;
  final bool relative;

  factory VisualMediaSource.parse(Object? raw, Map<String,bool> scope) {
    if (raw is! Map || raw.length != 1 ||
        (!raw.containsKey('index') && !raw.containsKey('offset'))) {
      throw const FormatException('视觉媒体来源无效');
    }
    final relative = raw.containsKey('offset');
    final index = VisualExpression.parse(raw[relative ? 'offset' : 'index'],
        scope: scope);
    if (index.isBoolean) throw const FormatException('媒体索引需要数值');
    return VisualMediaSource(index, relative);
  }

  Map<String,Object> toJson()=>{relative ? 'offset' : 'index':index.toJson()};
}
