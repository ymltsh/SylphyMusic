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

const visualGestureScope = {'gesture.x':false,'gesture.y':false};

class VisualTap {
  const VisualTap(this.label,{this.key,this.value,this.nativeAction});
  final String label;
  final String? key;
  final VisualExpression? value;
  final PluginNativeAction? nativeAction;
  factory VisualTap.parse(Object? raw,Map<String,bool> scope) {
    if (raw is! Map || raw['label'] is! String ||
        (raw['label'] as String).trim().isEmpty || (raw['label'] as String).length>80) {
      throw const FormatException('视觉点击动作缺少有效名称');
    }
    final label=raw['label'] as String;
    final eventScope={...scope,...visualGestureScope};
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
    if(key!=null)...{'set':key!,'value':value!.toJson()},
    if(nativeAction!=null)'nativeAction':{'type':nativeAction!.kind.wire,
      if(nativeAction!.id!=null)'id':nativeAction!.id!,
      if(nativeAction!.value!=null)'value':nativeAction!.value!},
    if(nativeAction!=null && value!=null)'value':value!.toJson(),
  };
}
