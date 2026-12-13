import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_ui_tree.dart';
import '../../lib/ui/plugin_ui_tree_view.dart';

void main(){
  testWidgets('small canvas does not overflow on a compact switch and grid',(tester)async{
    final node=PluginUiNode.parse({'type':'column','children':[
      {'type':'switch','label':'Enabled','action':'toggle','value':false},
      {'type':'grid','columns':3,'children':[{'type':'text','text':'A'},{'type':'text','text':'B'},{'type':'text','text':'C'}]},
    ]});
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:100,height:100,child:SingleChildScrollView(child:PluginUiTreeView(node:node,onAction:(_,__) {},onPage:(_,__) {}))))));
    expect(tester.takeException(),isNull);
  });
  testWidgets('native tree routes explicit button and page gestures',(tester)async{
    final actions=<String>[],pages=<String>[];
    final node=PluginUiNode.parse({'type':'column','children':[
      {'type':'row','children':[{'type':'iconButton','label':'Open','icon':'cast','page':'panel'},
        {'type':'button','label':'Apply','action':'apply','flex':1}]},
      {'type':'grid','columns':2,'children':[{'type':'text','text':'First'},{'type':'text','text':'Second'}]},
      {'type':'stack','height':48,'children':[{'type':'icon','icon':'music','anchor':'center'}]},
      {'type':'switch','label':'Enabled','action':'toggle','value':false},
    ]});
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:280,child:PluginUiTreeView(node:node,
      onAction:(id,v)=>actions.add('$id:$v'),onPage:(id,p)=>pages.add('$id:$p'))))));
    await tester.tap(find.byTooltip('Open'));await tester.pump();
    expect(pages,['panel:sheet']);
    await tester.tap(find.text('Apply'));await tester.pump();
    expect(actions,['apply:null']);
    await tester.tap(find.byType(Switch));await tester.pump();
    expect(actions,['apply:null','toggle:true']);
    expect(tester.takeException(),isNull);
  });
}
