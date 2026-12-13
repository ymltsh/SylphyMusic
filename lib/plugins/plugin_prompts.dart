import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'plugin_configuration.dart';
import 'plugin_host.dart';

typedef PromptResult = void Function(PluginSession owner, JsonObject result);

class PluginPrompt {
  PluginPrompt(this.owner,this.title,this.message,this.fields);
  final PluginSession owner;
  final id = const Uuid().v4();
  final String title, message;
  final List<PluginConfigField> fields;
  Timer? timer;
  void Function()? unregister;
}

/// User-opened requests; never interrupt a screen with a guest-driven popup.
/// A request returns immediately and its result is a separate targeted event.
class PluginPrompts extends ChangeNotifier {
  PluginPrompts(this.onResult,{this.lifetime=const Duration(minutes:5)});
  final PromptResult onResult;
  final Duration lifetime;
  final _pending = <String,PluginPrompt>{};
  bool _disposed = false;
  List<PluginPrompt> get pending => List.unmodifiable(_pending.values);

  void register(PluginHost host) {
    host.register('ui.prompt', (call,args) async {
      call.checkActive();
      return {'id':create(call.session,args).id};
    },permission:'ui.prompt');
    host.register('ui.prompt.cancel',(call,args) async {
      call.checkActive();
      final prompt=_pending[args['id']];
      if(prompt==null || !identical(prompt.owner,call.session)) {
        throw const PluginException('prompt_unavailable');
      }
      _finish(prompt,'cancelled');
      return true;
    },permission:'ui.prompt');
  }

  PluginPrompt create(PluginSession owner,JsonObject args) {
    if (_disposed || !owner.active) throw const PluginException('cancelled');
    if (!owner.permissions.contains('ui.prompt')) throw const PluginException('permission_denied');
    if (_pending.length>=16 || _pending.values.any((p)=>identical(p.owner,owner))) {
      throw const PluginException('busy');
    }
    final title=args['title'], message=args['message'] ?? '';
    if (title is! String || title.trim().isEmpty || title.length>80 ||
        message is! String || message.length>2048) {
      throw const PluginException('invalid_argument');
    }
    List<PluginConfigField> fields;
    try { fields=PluginConfigField.parseList(args['fields']); }
    on FormatException { throw const PluginException('invalid_argument'); }
    if(fields.length>8) throw const PluginException('invalid_argument');
    final prompt=PluginPrompt(owner,title,message,fields);
    _pending[prompt.id]=prompt;
    prompt.unregister=owner.onRevoke(()=>_remove(prompt));
    prompt.timer=Timer(lifetime,()=>_finish(prompt,'expired'));
    notifyListeners();
    return prompt;
  }

  /// Only trusted UI can submit a decision; the displayed request identity
  /// must still match. Stale dialogs cannot answer a replacement request.
  bool respond(PluginPrompt prompt,{required bool accepted,JsonObject? values}) {
    if (_disposed || !prompt.owner.active || !identical(_pending[prompt.id],prompt)) return false;
    final checked=accepted
      ? PluginConfigField.resolve(prompt.fields,values??{},strict:true) : null;
    _finish(prompt,accepted?'accepted':'dismissed',checked);
    return true;
  }

  void _finish(PluginPrompt prompt,String status,[JsonObject? values]) {
    if(!identical(_pending[prompt.id],prompt))return;
    _remove(prompt);
    if(prompt.owner.active)onResult(prompt.owner,{'id':prompt.id,'status':status,if(values!=null)'values':values});
  }

  void _remove(PluginPrompt prompt) {
    if(!identical(_pending[prompt.id],prompt))return;
    _pending.remove(prompt.id);
    prompt.timer?.cancel();
    prompt.unregister?.call();
    if(!_disposed)notifyListeners();
  }

  @override
  void dispose() {
    _disposed=true;
    for(final prompt in pending){_remove(prompt);}
    super.dispose();
  }
}
