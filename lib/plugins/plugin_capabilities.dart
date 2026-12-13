import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:synchronized/synchronized.dart';

import '../data/app_db.dart';
import 'plugin_host.dart';
import 'plugin_network_scope.dart';
import 'plugin_resources.dart';
import 'plugin_runtime.dart';

/// Host capabilities are independent of music-source authentication and routing.
/// No sockets, timers or storage reads are created during registration.
class PluginCapabilities {
  PluginCapabilities(this._db);
  final AppDb _db;
  final _storageLock = Lock();
  static const _storageCodec = PluginWireCodec();
  static const _bodyLimit = 128 * 1024;

  void register(PluginHost host, {PluginResources? resources}) {
    if (resources != null) {
      host.register('network.requestResource', (call,args) => _request(call,args, resources:resources),
        permission:'network.download', timeout:const Duration(seconds:30));
      host.register('network.openStream',(call,args)=>_request(call,args,resources:resources,stream:true),
        permission:'network.download',timeout:const Duration(seconds:15));
    }
    host.register('storage.get', _get, permission: 'storage.readwrite');
    host.register('storage.set', _set, permission: 'storage.readwrite');
    host.register('storage.remove', _remove, permission: 'storage.readwrite');
    host.register('storage.keys', _keys, permission: 'storage.readwrite');
    host.register('storage.clear', _clear, permission: 'storage.readwrite');
    host.register(
      'network.request',
      _request,
      permission: 'network.access',
      timeout: const Duration(seconds: 10),
    );
  }

  String _namespace(String id) => 'plugins.data.v1.$id';
  String _prefix(String id)=>'plugins.data.v2.$id/';

  String _key(JsonObject arguments) {
    final key = arguments['key'];
    if (key is! String || key.isEmpty || key.length > 128 ||
        key.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const PluginException('invalid_argument');
    }
    return key;
  }

  Future<void> _migrate(PluginCall call)async{
    call.checkActive();
    final id=call.session.id;
    final raw=await _db.setting(_namespace(id));
    call.checkActive();
    if(raw==null)return;
    final decoded=_storageCodec.decode(raw);
    if(decoded is! Map)throw const PluginException('invalid_storage');
    final values=<String,String>{
      for(final entry in decoded.entries)
        _key({'key':entry.key}):_storageCodec.encode(entry.value),
    };
    await _db.migratePluginStorage(_namespace(id),_prefix(id),values,checkActive:call.checkActive);
    call.checkActive();
  }

  Future<Object?> _get(PluginCall call, JsonObject arguments) =>
      _storageLock.synchronized(() async {
        final key=_key(arguments);
        await _migrate(call);
        final raw=await _db.setting(_prefix(call.session.id)+key);
        call.checkActive();
        return raw==null?null:_storageCodec.decode(raw);
      });

  Future<Object?> _set(PluginCall call, JsonObject arguments) =>
      _storageLock.synchronized(() async {
        final key=_key(arguments);
        if(!arguments.containsKey('value'))throw const PluginException('invalid_argument');
        final encoded=_storageCodec.encode(arguments['value']);
        await _migrate(call);
        call.checkActive();
        await _db.setSetting(_prefix(call.session.id)+key,encoded);
        call.checkActive();
        return true;
      });

  Future<Object?> _remove(PluginCall call, JsonObject arguments) =>
      _storageLock.synchronized(() async {
        final key=_key(arguments);
        await _migrate(call);
        call.checkActive();
        await _db.removeSetting(_prefix(call.session.id)+key);
        call.checkActive();
        return true;
      });

  Future<Object?> _keys(PluginCall call, JsonObject arguments) =>
      _storageLock.synchronized(() async {
        final offset=arguments['offset']??0,limit=arguments['limit'];
        if(offset is! int || offset<0 || (limit!=null && (limit is! int || limit<1 || limit>1000))){
          throw const PluginException('invalid_argument');
        }
        await _migrate(call);
        final keys=await _db.pluginStorageKeys(_prefix(call.session.id),offset:offset,limit:(limit as int?)??(offset==0?_storageCodec.maxNodes:1000));
        call.checkActive();
        _storageCodec.encode(keys);
        return keys;
      });

  Future<Object?> _clear(PluginCall call, JsonObject arguments) =>
      _storageLock.synchronized(() async {
        call.checkActive();
        await _db.clearPluginStorage(_namespace(call.session.id),_prefix(call.session.id),checkActive:call.checkActive);
        call.checkActive();
        return true;
      });

  /// Trusted uninstall path, after the runtime and its calls have drained.
  Future<void> clearStorage(String id)=>_storageLock.synchronized(
    ()=>_db.clearPluginStorage(_namespace(id),_prefix(id)),
  );

  Future<Object?> _request(PluginCall call, JsonObject arguments, {PluginResources? resources,bool stream=false}) async {
    call.checkActive();
    final rawUrl = arguments['url'];
    final method = arguments['method'] ?? 'GET';
    final uri = rawUrl is String && rawUrl.length <= 8192
        ? Uri.tryParse(rawUrl) : null;
    if (uri == null || !['http', 'https'].contains(uri.scheme) ||
        !uri.hasAuthority || uri.host.isEmpty || uri.userInfo.isNotEmpty ||
        uri.hasFragment || method is! String ||
        !RegExp(r'^[A-Z]{1,16}$').hasMatch(method) ||
        method == 'CONNECT' || method == 'TRACE') {
      throw const PluginException('invalid_argument');
    }

    if ((resources != null && call.session.networkOrigins == null) ||
        !PluginNetworkScope.allows(call.session.networkOrigins, uri)) {
      throw const PluginException('permission_denied');
    }
    final rawHeaders = arguments['headers'] ?? const <String, Object?>{};
    if (rawHeaders is! Map || rawHeaders.length > 32) {
      throw const PluginException('invalid_argument');
    }
    final headers = <String, String>{};
    const blocked = {
      'host', 'content-length', 'transfer-encoding', 'connection',
      'upgrade', 'proxy-authorization', 'proxy-connection', 'te', 'trailer',
      'expect', 'accept-encoding', 'keep-alive',
    };
    for (final entry in rawHeaders.entries) {
      final name = entry.key;
      final value = entry.value;
      if (name is! String || name.length > 128 ||
          !RegExp(r"^[!#$%&'*+.^_\x60|~0-9A-Za-z-]+$").hasMatch(name) ||
          blocked.contains(name.toLowerCase()) ||
          value is! String || value.length > 4096 ||
          value.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
        throw const PluginException('invalid_argument');
      }
      headers[name] = value;
    }
    final responseType = arguments['responseType'] ?? 'text';
    if ((resources != null && arguments.containsKey('responseType')) ||
        (responseType != 'text' && responseType != 'base64')) {
      throw const PluginException('invalid_argument');
    }
    final textBody = arguments['body'];
    final encodedBody = arguments['bodyBase64'];
    final resourceBody=arguments['bodyResourceId'];
    if ([textBody,encodedBody,resourceBody].where((v)=>v!=null).length>1 ||
        (resourceBody!=null && (resources==null || resourceBody is! String))) {
      throw const PluginException('invalid_argument');
    }
    final sealedBody=resourceBody==null?null:resources!.readSealed(call.session,resourceBody as String,checkActive:call.checkActive);
    Uint8List? body;
    if (textBody != null) {
      if (textBody is! String || textBody.length > _bodyLimit) {
        throw const PluginException('invalid_argument');
      }
      body = Uint8List.fromList(utf8.encode(textBody));
    } else if (encodedBody != null) {
      if (encodedBody is! String || encodedBody.length > _bodyLimit * 2) {
        throw const PluginException('invalid_argument');
      }
      try { body = base64Decode(encodedBody); }
      catch (_) { throw const PluginException('invalid_argument'); }
    }
    if (body != null && body.length > _bodyLimit) {
      throw const PluginException('message_too_large');
    }

    // A new client per request: no source credentials, cookies, adapters or
    // shared pools. The explicit broad network permission includes LAN hosts.
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5)
      ..autoUncompress = false;
    var transferred=false;
    final unregister = call.onCancel(() => client.close(force: true));
    try {
      call.checkActive();
      final request = await client.openUrl(method, uri);
      call.checkActive();
      request.followRedirects = false;
      request.persistentConnection = false;
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      for (final entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      request.contentLength = sealedBody?.length ?? body?.length ?? 0;
      if(sealedBody!=null)await request.addStream(sealedBody.bytes);
      else if (body != null) request.add(body);
      call.checkActive();
      final response = await request.close();
      call.checkActive();
      final responseHeaders = <String, List<String>>{};
      var headerSize = 0;
      response.headers.forEach((name, values) {
        headerSize += name.length;
        for (final value in values) { headerSize += value.length; }
        if (headerSize > 16 * 1024 || responseHeaders.length >= 128) {
          throw const PluginException('response_too_large');
        }
        responseHeaders[name] = values.toList();
      });
      if (resources != null) {
        if(stream){
          final resource=resources.openStream(call.session,response,name:'response.bin',
            mimeType:PluginResources.safeMimeType(response.headers.contentType?.mimeType),
            totalBytes:response.contentLength<0?null:response.contentLength,
            stop:()=>client.close(force:true));
          transferred=true;
          return {'status':response.statusCode,'headers':responseHeaders,'resource':resource};
        }
        if (response.contentLength > PluginResources.resourceLimit) {
          throw const PluginException('response_too_large');
        }
        final mime = response.headers.contentType?.mimeType;
        final resource = await resources.ingest(call.session,response,
          name:'response.bin',mimeType:PluginResources.safeMimeType(mime),kind:'http',
          checkActive:call.checkActive);
        return {'status':response.statusCode,'headers':responseHeaders,'resource':resource};
      }
      final result = BytesBuilder(copy: false);
      await for (final chunk in response) {
        call.checkActive();
        if (result.length + chunk.length > _bodyLimit) {
          throw const PluginException('response_too_large');
        }
        result.add(chunk);
      }
      call.checkActive();
      final bytes = result.takeBytes();
      return {
        'status': response.statusCode,
        'headers': responseHeaders,
        if (responseType == 'text')
          'body': utf8.decode(bytes, allowMalformed: true)
        else
          'bodyBase64': base64Encode(bytes),
      };
    } on PluginException {
      rethrow;
    } catch (_) {
      call.checkActive();
      throw const PluginException('network_failed');
    } finally {
      unregister();
      if(!transferred)client.close(force: true);
    }
  }
}
