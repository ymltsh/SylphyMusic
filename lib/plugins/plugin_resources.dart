import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:synchronized/synchronized.dart';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:uuid/uuid.dart';
import 'plugin_host.dart';

/// Bounded, host-managed binary buffers. All access is through session-owned
/// opaque IDs. Fixed pages avoid allocating a list node per small append.
class _Resource {
  _Resource(this.owner, this.name, this.mimeType, this.kind, this.visible);
  final PluginSession owner;
  final String id = const Uuid().v4();
  final String name, mimeType, kind;
  final pages = <Uint8List>[];
  RandomAccessFile? file;
  StreamIterator<List<int>>? stream;
  void Function()? stopStream;
  List<int>? currentChunk;
  int chunkOffset=0;
  int? totalBytes;
  bool reading=false;
  final fileLock=Lock();
  bool visible, sealed = false;
  int length = 0;
  void Function()? unregister,onFileClosed;
  JsonObject describe() => {'id':id,'name':name,'mimeType':mimeType,
    'kind':kind,'bytes':length,'sealed':sealed,
    if(totalBytes!=null)'totalBytes':totalBytes};
}

class PluginResources {
  static const chunkLimit = 64 * 1024;
  static const resourceLimit = 8 * 1024 * 1024;
  static const sessionLimit = 16 * 1024 * 1024;
  static const globalLimit = 32 * 1024 * 1024;
  static const _sessionCount = 8, _globalCount = 64;
  final _items = <String,_Resource>{};
  // Count descriptors being closed until the operating system releases them.
  final _closingFiles=<Future<void>>{};
  int _allocated = 0;

  void register(PluginHost host) {
    host.register('resource.create', (call,args) async {
      call.checkActive();
      return _create(call.session, _name(args['name']), _mime(args['mimeType']),
        'buffer', true).describe();
    });
    host.register('resource.list', (call,args) async {
      call.checkActive();
      return list(call.session);
    });
    host.register('resource.read', (call,args) async {
      final item = _owned(call.session,args['id']);
      if(item.stream!=null)throw const PluginException('resource_sequential');
      final offset = _integer(args['offset'] ?? 0,0,item.length);
      final limit = _integer(args['limit'] ?? chunkLimit,1,chunkLimit);
      final bytes = await _readBytes(item,offset,limit,checkActive:call.checkActive);
      call.checkActive();
      final end = offset + bytes.length;
      return {'base64':base64Encode(bytes),'bytes':bytes.length,'offset':offset,
        'nextOffset':end < item.length ? end : null};
    });
    host.register('resource.readNext',_readNext,timeout:const Duration(seconds:15));
    host.register('resource.append', (call,args) async {
      final item = _owned(call.session,args['id']);
      if (item.sealed || item.kind != 'buffer') throw const PluginException('resource_readonly');
      final raw = args['base64'];
      if (raw is! String || raw.length > ((chunkLimit+2)~/3)*4) {
        throw const PluginException('invalid_argument');
      }
      Uint8List data;
      try { data = base64Decode(raw); } catch (_) { throw const PluginException('invalid_argument'); }
      if (data.length > chunkLimit) throw const PluginException('resource_limit');
      _append(item,data);
      return item.describe();
    });
    host.register('resource.seal', (call,args) async {
      final item = _owned(call.session,args['id']);
      if(item.stream!=null)throw const PluginException('resource_sequential');
      item.sealed = true;
      return item.describe();
    });
    host.register('resource.close', (call,args) async {
      _remove(_owned(call.session,args['id']));
      return true;
    });
  }

  static String _name(Object? raw) {
    if (raw is! String || raw.trim().isEmpty || raw.length > 128 ||
        raw == '.' || raw == '..' || raw.contains(RegExp(r'[\x00-\x1f\x7f/\\:]'))) {
      throw const PluginException('invalid_argument');
    }
    return raw;
  }

  static String? safeMimeType(String? raw) {
    try { return _mime(raw); } on PluginException { return null; }
  }

  static String _mime(Object? raw) {
    if (raw == null) return 'application/octet-stream';
    if (raw is! String || raw.length > 128 ||
        !RegExp(r'^[A-Za-z0-9!#$&^_.+-]+/[A-Za-z0-9!#$&^_.+-]+$').hasMatch(raw)) {
      throw const PluginException('invalid_argument');
    }
    return raw;
  }

  int _integer(Object? raw,int min,int max) {
    if (raw is! int || raw < min || raw > max) throw const PluginException('invalid_argument');
    return raw;
  }

  _Resource _create(PluginSession owner,String name,String mime,String kind,bool visible) {
    if (!owner.active) throw const PluginException('cancelled');
    if (_items.length + _closingFiles.length >= _globalCount ||
        _items.values.where((r)=>identical(r.owner,owner)).length >= _sessionCount) {
      throw const PluginException('resource_limit');
    }
    final item = _Resource(owner,name,mime,kind,visible);
    _items[item.id] = item;
    item.unregister = owner.onRevoke(()=>_remove(item));
    return item;
  }

  _Resource _owned(PluginSession owner,Object? id) {
    final item = _items[id];
    if (!owner.active || item == null || !item.visible || !identical(item.owner,owner)) {
      throw const PluginException('resource_unavailable');
    }
    return item;
  }

  void _append(_Resource item,List<int> data) {
    if (!item.owner.active || !identical(_items[item.id],item)) throw const PluginException('cancelled');
    if (data.length > resourceLimit-item.length) throw const PluginException('resource_limit');
    final required = (item.length+data.length+chunkLimit-1)~/chunkLimit;
    final extra = (required-item.pages.length)*chunkLimit;
    final ownerBytes = _items.values.where((r)=>identical(r.owner,item.owner))
        .fold<int>(0,(sum,r)=>sum+r.pages.length*chunkLimit);
    if (_allocated+extra > globalLimit || ownerBytes+extra > sessionLimit) {
      throw const PluginException('resource_limit');
    }
    while (item.pages.length < required) {
      item.pages.add(Uint8List(chunkLimit));
      _allocated += chunkLimit;
    }
    var offset = 0;
    while (offset < data.length) {
      final within = item.length % chunkLimit;
      final count = math.min(chunkLimit-within,data.length-offset);
      item.pages[item.length~/chunkLimit].setRange(within,within+count,data,offset);
      item.length += count;
      offset += count;
    }
  }

  Uint8List _read(_Resource item,int offset,int limit) {
    final result = Uint8List(math.min(limit,item.length-offset));
    var cursor = 0;
    while (cursor < result.length) {
      final within = offset%chunkLimit;
      final count = math.min(chunkLimit-within,result.length-cursor);
      result.setRange(cursor,cursor+count,item.pages[offset~/chunkLimit],within);
      cursor += count;
      offset += count;
    }
    return result;
  }

  Future<Uint8List> _readBytes(_Resource item,int offset,int limit,{void Function()? checkActive}) async {
    if(item.file==null)return _read(item,offset,limit);
    return item.fileLock.synchronized(()async{
      checkActive?.call();
      if(!identical(_items[item.id],item)||!item.owner.active)throw const PluginException('resource_unavailable');
      final file=item.file!;
      final count=math.min(limit,item.length-offset);
      if(count==0)return Uint8List(0);
      await file.setPosition(offset);
      final bytes=await file.read(count);
      checkActive?.call();
      if(!identical(_items[item.id],item)||!item.owner.active)throw const PluginException('resource_unavailable');
      if(bytes.length!=count)throw const PluginException('resource_changed');
      return bytes;
    });
  }

  /// Trusted file producer (system picker or verified media cache). No guest
  /// path, no whole-file allocation. Optional lease release follows close.
  Future<JsonObject> openUserFile(PluginSession owner,File source,{required String name,String? mimeType,String kind='file',void Function()? checkActive,void Function()? onFileClosed})async{
    final item=_create(owner,_name(name),_mime(mimeType),kind,false);
    RandomAccessFile? opened;
    try{
      opened=await source.open(mode:FileMode.read);
      final length=await opened.length();
      checkActive?.call();
      if(!identical(_items[item.id],item)||!owner.active)throw const PluginException('cancelled');
      item.file=opened;opened=null;item.onFileClosed=onFileClosed;
      item.length=length;item.sealed=true;item.visible=true;
      return item.describe();
    }catch(_){_remove(item);rethrow;}
    finally{await opened?.close();}
  }

  /// Transfer a transport response to the same resource ownership table.
  /// No background pump: StreamIterator pauses between chunks.
  JsonObject openStream(PluginSession owner,Stream<List<int>> input,{
    required String name,String? mimeType,int? totalBytes,required void Function() stop,
  }){
    final item=_create(owner,_name(name),_mime(mimeType),'stream',true);
    item.stream=StreamIterator(input);
    item.stopStream=stop;
    item.totalBytes=totalBytes;
    return item.describe();
  }

  Future<Object?> _readNext(PluginCall call,JsonObject args)async{
    final item=_owned(call.session,args['id']);
    final stream=item.stream;
    if(stream==null)throw const PluginException('resource_not_sequential');
    final limit=_integer(args['limit']??chunkLimit,1,chunkLimit);
    if(item.reading)throw const PluginException('busy');
    item.reading=true;
    final unregister=call.onCancel(()=>_remove(item));
    try{
      while(item.currentChunk==null || item.chunkOffset>=item.currentChunk!.length){
        item.currentChunk=null;item.chunkOffset=0;
        final hasNext=await stream.moveNext();
        call.checkActive();
        if(!identical(_items[item.id],item))throw const PluginException('resource_unavailable');
        if(!hasNext){
          _remove(item);
          return {'base64':'','bytes':0,'done':true};
        }
        item.currentChunk=stream.current;
      }
      final chunk=item.currentChunk!;
      final count=math.min(limit,chunk.length-item.chunkOffset);
      final bytes=chunk.sublist(item.chunkOffset,item.chunkOffset+count);
      item.chunkOffset+=count;item.length+=count;
      if(item.chunkOffset==chunk.length){item.currentChunk=null;item.chunkOffset=0;}
      return {'base64':base64Encode(bytes),'bytes':count,'done':false};
    }catch(_){_remove(item);rethrow;}
    finally{unregister();item.reading=false;}
  }

  void _remove(_Resource item) {
    if (!identical(_items[item.id],item)) return;
    _items.remove(item.id);
    item.unregister?.call();
    _allocated -= item.pages.length*chunkLimit;
    item.pages.clear();
    final stream=item.stream;
    if(stream!=null){
      item.stream=null;item.currentChunk=null;
      try{item.stopStream?.call();}catch(_){}
      item.stopStream=null;
      late final Future<void> closing;
      closing=stream.cancel().then<void>((_) {},onError:(Object _,StackTrace __){}).whenComplete(()=>_closingFiles.remove(closing));
      _closingFiles.add(closing);
    }
    final file=item.file;
    if(file!=null){
      late final Future<void> closing;
      closing=item.fileLock.synchronized(()async{
        try{await file.close();}catch(_){}
        item.file=null;
        try{item.onFileClosed?.call();}finally{item.onFileClosed=null;}
      }).whenComplete(()=>_closingFiles.remove(closing));
      _closingFiles.add(closing);
    }
    item.length = 0;
  }

  List<JsonObject> list(PluginSession owner) => [
    for (final item in _items.values)
      if (owner.active && identical(item.owner,owner) && item.visible) item.describe(),
  ];

  /// Trusted producer: data is invisible until the entire bounded input has
  /// arrived. On cancellation or overflow there is no partial handle.
  Future<JsonObject> ingest(PluginSession owner,Stream<List<int>> input,{
    required String name,String? mimeType,required String kind,
    void Function()? checkActive,
  }) async {
    final item = _create(owner,_name(name),_mime(mimeType),kind,false);
    final iterator = StreamIterator<List<int>>(input);
    final unregister = owner.onRevoke(() { unawaited(iterator.cancel().catchError((Object _) {})); });
    try {
      while (await iterator.moveNext()) {
        checkActive?.call();
        _append(item,iterator.current);
      }
      checkActive?.call();
      if (!owner.active || !identical(_items[item.id],item)) throw const PluginException('cancelled');
      item.sealed = true;
      item.visible = true;
      return item.describe();
    } catch (_) { _remove(item); rethrow; }
    finally { unregister(); await iterator.cancel(); }
  }

  /// Trusted explicit export only; bounded snapshot never exposes a path.
  Future<Uint8List> export(PluginSession owner,String id,{int maxBytes=resourceLimit}) async {
    final item = _owned(owner,id);
    if (!item.sealed) throw const PluginException('resource_not_sealed');
    if(item.length>maxBytes)throw const PluginException('resource_limit');
    return _readBytes(item,0,item.length);
  }

  /// Sealed resources can be consumed by trusted sinks without a whole-file
  /// allocation. The guest never receives a destination path or file object.
  ({int length,Stream<List<int>> bytes}) readSealed(PluginSession owner,String id,{required void Function() checkActive}){
    final item=_owned(owner,id);
    if(!item.sealed || item.stream!=null)throw const PluginException('resource_not_sealed');
    final length=item.length;
    Stream<List<int>> chunks()async*{
      for(var offset=0;offset<length;){
        checkActive();
        if(!identical(_items[id],item)||!owner.active)throw const PluginException('resource_unavailable');
        final bytes=await _readBytes(item,offset,chunkLimit,checkActive:checkActive);
        if(bytes.isEmpty)throw const PluginException('resource_changed');
        offset+=bytes.length;
        yield bytes;
      }
      checkActive();
      if(!identical(_items[id],item)||!owner.active)throw const PluginException('resource_unavailable');
    }
    return (length:length,bytes:chunks());
  }

  Future<void> copyTo(PluginSession owner,String id,File destination,{required void Function() checkActive})async{
    final source=readSealed(owner,id,checkActive:checkActive);
    final temporary=File('${destination.parent.path}${Platform.pathSeparator}.sylphy-${const Uuid().v4()}.part');
    RandomAccessFile? output;
    try{
      final writer=await temporary.open(mode:FileMode.write);
      output=writer;
      await for(final chunk in source.bytes){
        checkActive();
        await writer.writeFrom(chunk);
      }
      await writer.flush();
      await writer.close();output=null;
      checkActive();
      // Same-directory staging avoids truncating a selected input file or
      // replacing the previous destination before all bytes are written.
      await temporary.rename(destination.path);
    }finally{
      await output?.close();
      if(await temporary.exists())await temporary.delete();
    }
  }

  /// Drain descriptor disposal before the application shuts down.
  Future<void> drain()async{
    while(_closingFiles.isNotEmpty){await Future.wait(_closingFiles.toList());}
  }

  void close(PluginSession owner,String id) => _remove(_owned(owner,id));
}
