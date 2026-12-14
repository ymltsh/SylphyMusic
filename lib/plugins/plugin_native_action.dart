/// Native actions are declarative requests attached to real UI gestures.
enum PluginNativeActionKind {
  importFile('files.pick','files.import'),
  saveFile('files.save','files.export'),
  selectPlaybackTarget('player.target.select','player.delegate'),
  releasePlaybackTarget('player.target.local','player.delegate'),
  play('player.play','player.control'),
  pause('player.pause','player.control'),
  toggle('player.toggle','player.control'),
  next('player.next','player.control'),
  previous('player.previous','player.control');
  const PluginNativeActionKind(this.wire,this.permission);
  final String wire,permission;
  bool get isPlaybackControl=>permission=='player.control';
}
class PluginNativeAction {
  const PluginNativeAction(this.kind,this.id);
  final PluginNativeActionKind kind;
  final String? id;
  static PluginNativeAction parse(Object? raw){
    if(raw is! Map || raw.keys.any((key)=>key!='type'&&key!='id')){
      throw const FormatException('Invalid native action');
    }
    final kind=PluginNativeActionKind.values.where((k)=>k.wire==raw['type']).firstOrNull;
    final id=raw['id'];
    if(kind==null || (id!=null && (id is! String || !RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id))) ||
       (kind!=PluginNativeActionKind.saveFile && id!=null)){
      throw const FormatException('Invalid native action');
    }
    return PluginNativeAction(kind,id as String?);
  }
}
