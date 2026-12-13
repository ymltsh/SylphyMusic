import 'plugin_native_action.dart';

/// Small, bounded native layout protocol. Values are data, not widget code.
const pluginUiIcons = {
  'cast','devices','speaker','headphones','music','queue','play','pause',
  'next','previous','shuffle','repeat','heart','star','search','settings',
  'equalizer','volume','refresh','download','upload','folder','file','add',
  'remove','check','close','info','more','link','chat','sparkles','chart','extension',
};

class PluginUiNode {
  const PluginUiNode._(this.type,this.props,this.children);
  final String type;
  final Map<String,Object?> props;
  final List<PluginUiNode> children;
  String? get action => props['action'] as String?;
  String? get page => props['page'] as String?;
  PluginNativeAction? get nativeAction=>props['nativeAction'] as PluginNativeAction?;
  String? get field => props['field'] as String?;

  bool acceptsValue(Object? value) => switch(type) {
    'switch' => value is bool,
    'slider' => value is num && value.isFinite && value>=0 && value<=1,
    _ => value == null,
  };

  Iterable<PluginUiNode> get descendants sync* {
    yield this;
    for(final child in children) { yield* child.descendants; }
  }

  static PluginUiNode parse(Object? raw) {
    var nodes=0, textSize=0, images=0;
    Never invalid()=>throw const FormatException('Invalid plugin layout');
    String text(Object? v,int limit,{bool empty=false}) {
      if(v is! String || v.length>limit || (!empty && v.trim().isEmpty) ||
          v.contains(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]'))) invalid();
      textSize+=v.length;
      if(textSize>8192)invalid();
      return v;
    }
    String id(Object? v) {
      if(v is! String || !RegExp(r'^[A-Za-z0-9_.-]{1,96}$').hasMatch(v))invalid();
      return v;
    }
    double number(Object? v,double min,double max) {
      if(v is! num || !v.isFinite || v<min || v>max)invalid();
      return v.toDouble();
    }
    String choice(Object? v,Set<String> choices) {
      if(v is! String || !choices.contains(v))invalid();
      return v;
    }
    bool flag(Object? v) {if(v is! bool)invalid();return v;}
    PluginUiNode read(Object? value,int depth) {
      if(++nodes>64 || depth>8 || value is! Map)invalid();
      final type=value['type'];
      if(type is! String)invalid();
      if(type=='image' && ++images>4)invalid();
      final allowed = switch(type) {
        'row'||'column'||'wrap' => {'children','gap','align'},
        'grid' => {'children','gap','columns'},
        'stack' => {'children','height'},
        'box'||'card' => {'children','padding','radius','tone','width','height'},
        'image' => {'resource','label','width','height','fit'},
        'text' => {'text','size','weight','tone','align'},
        'icon' => {'icon','size','tone'},
        'button' => {'label','action','page','presentation','enabled','nativeAction'},
        'iconButton' => {'label','icon','action','page','presentation','enabled','selected','nativeAction'},
        'switch'||'slider' => {'label','action','value','enabled'},
        'progress' => {'value','label'},
        'field' => {'field'},
        'divider' => <String>{},
        'spacer' => {'size'},
        _ => invalid(),
      };
      final keys={...allowed,'flex','anchor'};
      if(value.keys.any((k)=>k!='type' && !keys.contains(k)))invalid();
      final props=<String,Object?>{};
      final children=<PluginUiNode>[];
      for(final key in keys) {
        if(!value.containsKey(key))continue;
        final v=value[key];
        switch(key) {
          case 'children':
            if(v is! List || v.isEmpty || v.length>16)invalid();
            for(final child in v){children.add(read(child,depth+1));}
          case 'text': props[key]=text(v,2048,empty:true);
          case 'label': props[key]=text(v,100);
          case 'action'||'page'||'field': props[key]=id(v);
          case 'resource':
            if(v is! String || !RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(v))invalid();
            props[key]=v;
          case 'flex'||'columns':
            if(v is! int || v<1 || v>(key=='columns'?4:12))invalid();
            props[key]=v;
          case 'anchor': props[key]=choice(v,{'topStart','topCenter','topEnd','centerStart','center','centerEnd','bottomStart','bottomCenter','bottomEnd'});
          case 'fit': props[key]=choice(v,{'contain','cover'});
          case 'width'||'height': props[key]=number(v,16,640);
          case 'icon': props[key]=choice(v,pluginUiIcons);
          case 'nativeAction': props[key]=PluginNativeAction.parse(v);
          case 'presentation': props[key]=choice(v,{'sheet','dialog','page'});
          case 'align': props[key]=choice(v,type=='column'?{'start','center','end','stretch'}:{'start','center','end'});
          case 'tone': props[key]=choice(v,{'default','muted','accent','error'});
          case 'weight': props[key]=choice(v,{'normal','medium','bold'});
          case 'gap'||'padding': props[key]=number(v,0,32);
          case 'radius': props[key]=number(v,0,32);
          case 'size': props[key]=number(v,type=='spacer'?0:10,48);
          case 'enabled'||'selected': props[key]=flag(v);
          case 'value': props[key]=type=='switch'?flag(v):number(v,0,1);
        }
      }
      if(const {'row','column','wrap','box','card','grid','stack'}.contains(type) && children.isEmpty)invalid();
      if(type=='stack' && !props.containsKey('height'))invalid();
      if(type=='image' && (!props.containsKey('resource') || !props.containsKey('width') || !props.containsKey('height')))invalid();
      if(const {'box','card'}.contains(type) && children.length!=1)invalid();
      if(type=='text' && !props.containsKey('text'))invalid();
      if(const {'icon','iconButton'}.contains(type) && !props.containsKey('icon'))invalid();
      if(const {'button','iconButton','switch','slider'}.contains(type) && !props.containsKey('label'))invalid();
      if(const {'button','iconButton'}.contains(type) &&
          ['action','page','nativeAction'].where(props.containsKey).length!=1)invalid();
      if(props.containsKey('presentation') && !props.containsKey('page'))invalid();
      if(const {'switch','slider'}.contains(type) && !props.containsKey('action'))invalid();
      if(const {'switch','slider','progress'}.contains(type) && !props.containsKey('value'))invalid();
      if(type=='field' && !props.containsKey('field'))invalid();
      return PluginUiNode._(type,Map.unmodifiable(props),List.unmodifiable(children));
    }
    return read(raw,1);
  }
}
