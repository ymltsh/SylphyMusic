/// Low-frequency, typed component snapshots. No resource handles, executable
/// values or arbitrary object traversal enter native expression evaluation.
class VisualDataSchema {
  const VisualDataSchema(this.fields,this.collections);
  final Map<String,String> fields;
  final Map<String,Map<String,String>> collections;
  bool get isEmpty=>fields.isEmpty && collections.isEmpty;
  static const empty=VisualDataSchema({}, {});
  static Never invalid()=>throw const FormatException('视觉数据契约或结果无效');
  static bool name(Object? key)=>key is String &&
      RegExp(r'^[A-Za-z_][A-Za-z0-9_]{0,63}$').hasMatch(key);
  static Map<String,String> _fields(Object? raw){
    if(raw is! Map || raw.length>64)invalid();
    final fields=<String,String>{};
    for(final e in raw.entries){
      if(!name(e.key)||!const {'number','boolean','string'}.contains(e.value))invalid();
      fields[e.key as String]=e.value as String;
    }
    return Map.unmodifiable(fields);
  }
  factory VisualDataSchema.parse(Object? raw){
    if(raw==null)return empty;
    if(raw is! Map || raw.keys.any((k)=>k!='fields'&&k!='collections'))invalid();
    final fields=_fields(raw['fields']??const {});
    final input=raw['collections']??const {};
    if(input is! Map || input.length>16)invalid();
    final collections=<String,Map<String,String>>{};
    for(final e in input.entries){
      if(!name(e.key)||fields.containsKey(e.key))invalid();
      final row=_fields(e.value);
      if(row.isEmpty)invalid();
      collections['data.${e.key}']=row;
    }
    return VisualDataSchema(fields,Map.unmodifiable(collections));
  }
  Map<String,Object> toJson()=>{'fields':fields,'collections':{
    for(final e in collections.entries)e.key.substring(5):e.value}};
  Map<String,bool> get numericScope=>{for(final e in fields.entries)
    if(e.value!='string')'data.${e.key}':e.value=='boolean'};
  Set<String> get textScope=>{for(final e in fields.entries)
    if(e.value=='string')'data.${e.key}'};

  Map<String,Object> snapshot(Object? raw){
    if(raw is! Map)invalid();
    var cost=0;
    Map<String,Object> row(Map input,Map<String,String> schema){
      final out=<String,Object>{};
      for(final e in input.entries){
        final type=schema[e.key],value=e.value;
        if(type==null)invalid();
        if(value==null)continue;
        if(type=='number' && value is num && value.isFinite){
          out[e.key as String]=value.toDouble();cost+=8;
        }else if(type=='boolean' && value is bool){
          out[e.key as String]=value;cost++;
        }else if(type=='string' && value is String && value.length<=4096){
          out[e.key as String]=value;cost+=value.length*2;
        }else{invalid();}
        if(cost>256*1024)invalid();
      }
      return Map.unmodifiable(out);
    }
    final result=<String,Object>{};
    final scalars=<String,Object?>{};
    for(final e in raw.entries){
      if(!name(e.key))invalid();
      final key=e.key as String, full='data.$key',value=e.value;
      final schema=collections[full];
      if(schema==null){scalars[key]=value;continue;}
      if(value is! List || value.length>128)invalid();
      final rows=<Map<String,Object>>[];
      for(final item in value){
        if(item is! Map)invalid();
        rows.add(row(item,schema));
      }
      result[full]=List<Map<String,Object>>.unmodifiable(rows);
    }
    for(final e in row(scalars,fields).entries){result['data.${e.key}']=e.value;}
    return Map.unmodifiable(result);
  }
}
