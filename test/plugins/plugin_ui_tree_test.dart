import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_ui.dart';
import '../../lib/plugins/plugin_ui_tree.dart';
void main(){
  test('nested layouts validate actions and fields',(){
    final model=PluginPageModel.parse({'actions':{'set':'Set'},'tree':{
      'type':'column','children':[{'type':'row','children':[{'type':'icon','icon':'cast'},{'type':'text','text':'Device'}]},
      {'type':'switch','label':'Connect','action':'set','value':false}]}});
    expect(model.acceptsAction('set',true),isTrue);
    expect(model.acceptsAction('set',1),isFalse);
    expect(model.acceptsAction('missing',true),isFalse);
    expect(()=>PluginPageModel.parse({'tree':{'type':'button','label':'Test','action':'missing'}}),throwsFormatException);
  });
  test('grid and local stack are bounded, images require opaque resource IDs',(){
    expect(PluginUiNode.parse({'type':'grid','columns':2,'children':[{'type':'text','text':'A'}]}).props['columns'],2);
    expect(PluginUiNode.parse({'type':'stack','height':80,'children':[{'type':'icon','icon':'music','anchor':'bottomEnd'}]}).children.single.props['anchor'],'bottomEnd');
    expect(()=>PluginUiNode.parse({'type':'column','children':List.generate(5,(_)=>{'type':'image','resource':'12345678-1234-1234-1234-123456789abc','width':80,'height':80})}),throwsFormatException);
    for(final raw in [{'type':'grid','columns':5,'children':[{'type':'text','text':'A'}]},
      {'type':'stack','height':10000,'children':[{'type':'text','text':'A'}]},
      {'type':'image','resource':'https://example.com','width':100,'height':100}]){
      expect(()=>PluginUiNode.parse(raw),throwsFormatException);
    }
  });
  test('tree rejects unknown nodes, invalid values and excessive depth',(){
    for(final raw in [{'type':'html'},{'type':'icon','icon':'unknown'},{'type':'slider','label':'X','action':'set','value':2},
      {'type':'button','label':'X','page':'a','action':'b'},{'type':'text','text':'X','url':'https://example.com'}]){
      expect(()=>PluginUiNode.parse(raw),throwsFormatException);
    }
    Object raw={'type':'text','text':'X'};
    for(var i=0;i<8;i++){raw={'type':'column','children':[raw]};}
    expect(()=>PluginUiNode.parse(raw),throwsFormatException);
  });
}
