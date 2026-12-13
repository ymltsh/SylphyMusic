import 'dart:async';
import 'package:uuid/uuid.dart';
import 'plugin_host.dart';
import 'plugin_runtime.dart';

final _pluginId = RegExp(r'^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$');
final _serviceId = RegExp(r'^[A-Za-z0-9_.-]{1,64}$');

/// A provider chooses public or restricted exports. The platform only checks
/// declaration, grants, and the policy explicitly chosen by the provider.
Map<String, Set<String>> parseServiceExports(Object? raw, Set<String> permissions) {
  if (raw == null) return const {};
  if (raw is! Map ||
      (raw.isNotEmpty && !permissions.contains('services.provide'))) {
    throw const FormatException('插件服务声明无效');
  }
  final result = <String, Set<String>>{};
  for (final entry in raw.entries) {
    final name = entry.key, callers = entry.value;
    if (name is! String || !_serviceId.hasMatch(name) ||
        callers is! List || callers.isEmpty ||
        callers.any((c) => c is! String || c.length > 96 || (c!='*' && !_pluginId.hasMatch(c))) ||
        callers.toSet().length != callers.length) {
      throw const FormatException('插件服务声明无效');
    }
    result[name] = Set.unmodifiable(callers.cast<String>());
  }
  return Map.unmodifiable(result);
}

class PluginServiceEndpoint {
  const PluginServiceEndpoint(this.session,this.exports);
  final PluginSession session;
  final Map<String,Set<String>> exports;
  bool allows(String service,String caller){
    final policy=exports[service];
    return policy!=null && (policy.contains('*') || policy.contains(caller));
  }
}

typedef ServiceLookup = PluginServiceEndpoint? Function(String pluginId);
typedef ServiceDispatch = Future<Object?> Function(PluginSession target,String name,
    JsonObject payload,bool Function() stillValid);
typedef ServiceReply = void Function(PluginSession caller,JsonObject result);

class _Request {
  _Request(this.caller,this.target);
  final PluginSession caller,target;
  final id=const Uuid().v4();
  bool pending=true;
  Timer? timer;
  void Function()? callerRevoke,targetRevoke;
}

/// Asynchronous tickets, not nested RPC: a guest handler never waits for
/// another guest handler while holding its own serialized dispatch queue.
class PluginServices {
  PluginServices(this.lookup,this.dispatch,this.reply,{this.deadline=const Duration(seconds:15),
    this.maxPending=32,this.codec=const PluginWireCodec()});
  final ServiceLookup lookup;
  final ServiceDispatch dispatch;
  final ServiceReply reply;
  final Duration deadline;
  final _requests=<String,_Request>{};
  final int maxPending;
  final PluginWireCodec codec;

  void register(PluginHost host) {
    host.register('services.list',(call,args) async {
      call.checkActive();
      final id=_id(args['pluginId']);
      final endpoint=lookup(id);
      if (endpoint==null || !endpoint.session.active || id==call.session.id) return [];
      return [for(final e in endpoint.exports.entries)
        if(endpoint.allows(e.key,call.session.id)) e.key];
    },permission:'services.call');
    host.register('services.request',(call,args) async {
      call.checkActive();
      final id=_id(args['pluginId']), name=args['service'];
      if(id==call.session.id || name is! String || !_serviceId.hasMatch(name)) {
        throw const PluginException('invalid_argument');
      }
      final endpoint=lookup(id);
      if(endpoint==null || !endpoint.session.active ||
          !endpoint.allows(name,call.session.id)) {
        throw const PluginException('service_unavailable');
      }
      final payload=codec.decode(codec.encode(args['payload']));
      if(_requests.length>=maxPending) {
        throw const PluginException('busy');
      }
      final request=_Request(call.session,endpoint.session);
      _requests[request.id]=request;
      request.callerRevoke=call.session.onRevoke(()=>_finish(request,'cancelled',notify:false));
      request.targetRevoke=endpoint.session.onRevoke(()=>_finish(request,'unavailable'));
      request.timer=Timer(deadline,()=>_finish(request,'timeout'));
      unawaited(_run(request,name,payload));
      return {'id':request.id};
    },permission:'services.call');
    host.register('services.cancel',(call,args) async {
      call.checkActive();
      final request=_requests[args['id']];
      if(request==null || !request.pending || !identical(request.caller,call.session)) {
        throw const PluginException('service_unavailable');
      }
      _finish(request,'cancelled');
      return true;
    },permission:'services.call');
  }

  String _id(Object? id) {
    if(id is! String || id.length>96 || !_pluginId.hasMatch(id)) {
      throw const PluginException('invalid_argument');
    }
    return id;
  }

  Future<void> _run(_Request request,String name,Object? payload) async {
    bool valid()=>request.pending && request.caller.active && request.target.active &&
        identical(lookup(request.target.id)?.session,request.target);
    try {
      final value=await dispatch(request.target,'service.$name',
        {'caller':request.caller.id,'payload':payload},valid);
      if(valid()) {
        // Charge the same wire envelope as the actual result event.
        final result=codec.decode(codec.encode(value));
        codec.encode({'kind':'event','name':'services.result','payload':{'id':request.id,'status':'ok','value':result}});
        _finish(request,'ok',value:result);
      } else if(request.pending) {
        _finish(request,'unavailable');
      }
    } catch (_) {
      _finish(request,'failed');
    } finally {
      request.timer?.cancel();
      request.callerRevoke?.call();
      request.targetRevoke?.call();
      // Keep quota charged until queued or executing work actually settles.
      _requests.remove(request.id);
    }
  }

  void _finish(_Request request,String status,{Object? value,bool notify=true}) {
    if(!request.pending)return;
    request.pending=false;
    request.timer?.cancel();
    if(notify && request.caller.active) {
      try {reply(request.caller,{'id':request.id,'status':status,if(status=='ok')'value':value});}
      catch (_) { /* Best-effort targeted result. */ }
    }
  }
}
