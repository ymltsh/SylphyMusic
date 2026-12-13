import 'dart:convert';
import 'dart:typed_data';

import '../core/models.dart';
import '../data/app_db.dart';
import '../services/artwork.dart';
import '../services/cache.dart';
import 'plugin_resources.dart';
import '../services/lyrics.dart';
import '../services/lyrics_store.dart';
import 'plugin_host.dart';

/// No file paths, URL credentials or unrestricted filesystem access.
class PluginMediaApi {
  PluginMediaApi({required this.db, required this.lyrics, required this.artwork,this.cache,this.resources});
  final CacheManager? cache;
  final PluginResources? resources;
  final AppDb db;
  final LyricsStore Function() lyrics;
  final ArtworkStore Function() artwork;

  void register(PluginHost host) {
    host.register('lyrics.get', _lyrics, permission: 'lyrics.read',
        timeout: const Duration(seconds: 20));
    host.register('artwork.cached', _artwork, permission: 'artwork.read');
    host.register('lyrics.set', _setLyrics, permission:'lyrics.write',timeout:const Duration(seconds:20));
    if(cache!=null && resources!=null)host.register('media.openCached',_openCached,permission:'media.read',timeout:const Duration(seconds:20));
  }

  Future<Track> _track(PluginCall call, JsonObject args) async {
    final raw = args['ref'];
    if (raw is! Map) throw const PluginException('invalid_argument');
    final sourceId = raw['sourceId'], id = raw['id'];
    if (sourceId is! String || sourceId.isEmpty || sourceId.length > 256 ||
        id is! String || id.isEmpty || id.length > 16384) {
      throw const PluginException('invalid_argument');
    }
    final track = await db.track(TrackRef(sourceId, id));
    final source = await db.source(sourceId);
    call.checkActive();
    if (track == null || source == null || !source.enabled) {
      throw const PluginException('track_unavailable');
    }
    return track;
  }

  Future<Object?> _lyrics(PluginCall call, JsonObject args) async {
    final track = await _track(call, args);
    final text = await lyrics().load(track);
    call.checkActive();
    if (text == null || text.trim().isEmpty) return null;
    // Leave sufficient headroom for JSON escaping in the wire envelope.
    if (utf8.encode(text).length > 96 * 1024) {
      throw const PluginException('asset_too_large');
    }
    return {'text': text, 'timed': parseLrc(text).isNotEmpty};
  }

  Future<Object?> _setLyrics(PluginCall call,JsonObject args) async {
    final text=args['text'];
    if(text is! String || text.trim().isEmpty || utf8.encode(text).length>1024*1024)throw const PluginException('invalid_argument');
    final track=await _track(call,args);
    await lyrics().saveManual(track,text,guard:()async=>!call.cancelled);
    call.checkActive();
    return true;
  }

  Future<Object?> _openCached(PluginCall call,JsonObject args)async{
    final track=await _track(call,args);
    final manager=cache!;
    final ref=track.ref;
    manager.lease(ref);
    var transferred=false;
    try{
      final cached=await manager.find(ref,touch:true);
      call.checkActive();
      if(cached==null)return null;
      if((await db.source(ref.sourceId))?.enabled!=true)throw const PluginException('track_unavailable');
      call.checkActive();
      final handle=await resources!.openUserFile(call.session,cached.file,name:'audio',kind:'media',
        checkActive:call.checkActive,onFileClosed:()=>manager.release(ref));
      transferred=true;
      return handle;
    }finally{
      if(!transferred)manager.release(ref);
    }
  }

  Future<Object?> _artwork(PluginCall call, JsonObject args) async {
    final track = await _track(call, args);
    final store = artwork();
    final key = store.key(track);
    final source = track.ref.sourceId;
    store.assets.retain(source, key);
    try {
      final asset = await store.assets.read(source, key);
      call.checkActive();
      if (asset == null) return null;
      const limit = 384 * 1024;
      if (await asset.file.length() > limit) {
        throw const PluginException('asset_too_large');
      }
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in asset.file.openRead()) {
        call.checkActive();
        if (buffer.length + chunk.length > limit) {
          throw const PluginException('asset_too_large');
        }
        buffer.add(chunk);
      }
      final bytes = buffer.takeBytes();
      call.checkActive();
      final mime = _imageType(bytes);
      if (mime == null) throw const PluginException('unsupported_asset');
      return {'base64': base64Encode(bytes), 'bytes': bytes.length, 'mimeType': mime};
    } finally {
      store.assets.release(source, key);
    }
  }

  String? _imageType(Uint8List bytes) {
    bool starts(List<int> signature, [int offset = 0]) =>
        bytes.length >= offset + signature.length &&
        List.generate(signature.length, (i) => bytes[offset+i] == signature[i]).every((v) => v);
    if (starts([255,216,255])) return 'image/jpeg';
    if (starts([137,80,78,71,13,10,26,10])) return 'image/png';
    if (starts([82,73,70,70]) && starts([87,69,66,80],8)) return 'image/webp';
    if (starts([71,73,70,56])) return 'image/gif';
    return null;
  }
}
