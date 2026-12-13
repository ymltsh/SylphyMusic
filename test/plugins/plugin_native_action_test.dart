import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_ui_tree.dart';
import '../../lib/plugins/plugin_native_action.dart';
void main(){
  test('native actions are explicit and mutually exclusive with guest actions',(){
    final node=PluginUiNode.parse({'type':'iconButton','label':'Connect','icon':'cast','nativeAction':{'type':'lan.connections'}});
    expect(node.nativeAction!.kind.permission,'lan.connect');
    for(final native in [{'type':'permissions.grant'},{'type':'files.pick','id':'anything'},{'type':'files.save','path':'/etc/passwd'}]){
      expect(()=>PluginUiNode.parse({'type':'button','label':'Open','nativeAction':native}),throwsFormatException);
    }
    expect(()=>PluginUiNode.parse({'type':'button','label':'Open','action':'run','nativeAction':{'type':'files.pick'}}),throwsFormatException);
  });
}
