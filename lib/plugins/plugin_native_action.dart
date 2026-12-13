/// Native actions are declarative requests attached to real UI gestures.
enum PluginNativeActionKind {
  lanConnections('lan.connections','lan.connect'),
  importFile('files.pick','files.import'),
  saveFile('files.save','files.export'),
  selectPlaybackTarget('player.target.select','player.delegate'),
  releasePlaybackTarget('player.target.local','player.delegate');
  const PluginNativeActionKind(this.wire,this.permission);
  final String wire,permission;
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
       (const {PluginNativeActionKind.importFile,PluginNativeActionKind.selectPlaybackTarget,PluginNativeActionKind.releasePlaybackTarget}.contains(kind) && id!=null)){
      throw const FormatException('Invalid native action');
    }
    return PluginNativeAction(kind,id as String?);
  }
}
