import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import '../../lib/ui/plugin_ui_tree_view.dart';
import '../../lib/plugins/plugin_ui_tree.dart';
import '../../lib/plugins/plugin_native_action.dart';
void main(){
  testWidgets('native actions require an authorized explicit gesture',(tester)async{
    final node=PluginUiNode.parse({'type':'button','label':'Open','nativeAction':{'type':'files.pick'}});
    var hits=0;
    Widget view(bool allowed)=>MaterialApp(home:Scaffold(body:PluginUiTreeView(node:node,
      onAction:(_,__)=>fail('guest action'),onPage:(_,__)=>fail('page'),
      canNativeAction:(_)=>allowed,onNativeAction:(_)=>hits++)));
    await tester.pumpWidget(view(false));
    expect(hits,0);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
    await tester.pumpWidget(view(true));
    expect(hits,0);
    await tester.tap(find.text('Open'));await tester.pump();
    expect(hits,1);
    await tester.pumpWidget(view(false));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
  });
  test('native actions are explicit and mutually exclusive with guest actions',(){
    final node=PluginUiNode.parse({'type':'iconButton','label':'Connect','icon':'cast','nativeAction':{'type':'player.target.select'}});
    expect(node.nativeAction!.kind.permission,'player.delegate');
    for(final native in [{'type':'permissions.grant'},{'type':'files.pick','id':'anything'},{'type':'files.save','path':'/etc/passwd'}]){
      expect(()=>PluginUiNode.parse({'type':'button','label':'Open','nativeAction':native}),throwsFormatException);
    }
    expect(()=>PluginUiNode.parse({'type':'button','label':'Open','action':'run','nativeAction':{'type':'files.pick'}}),throwsFormatException);
  });
}
