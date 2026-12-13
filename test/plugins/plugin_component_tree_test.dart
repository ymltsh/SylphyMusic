import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_player_components.dart';

void main(){
  test('canvas text compatibility and interactive component models',(){
    expect(PluginComponentModel.parse('Old text').text,'Old text');
    final model=PluginComponentModel.parse({'tree':{'type':'iconButton','icon':'cast','label':'Choose','page':'devices'}},shortcut:true);
    expect(model.layout!.tree!.page,'devices');
    expect(()=>PluginComponentModel.parse('Old text',shortcut:true),throwsFormatException);
    expect(()=>PluginComponentModel.parse({'tree':{'type':'text','text':'No'}},shortcut:true),throwsFormatException);
    final control=PluginComponentModel.parse({'actions':{'set':'Set'},'tree':{'type':'slider','label':'Level','action':'set','value':.5}});
    expect(control.acceptsAction('set',.25),isTrue);
    expect(control.acceptsAction('set',2),isFalse);
    expect(control.acceptsAction('set',null),isFalse);
  });
  test('shortcut declarations require menu contribution permission',(){
    final raw={'test':{'label':'Test','quickIcon':'cast'}};
    expect(()=>parsePlayerComponents(raw,{'player.components'}),throwsFormatException);
    final c=parsePlayerComponents(raw,{'player.components','ui.contribute'})['test']!;
    expect(c.quickIcon,'cast');
    expect(c.toJson()['quickIcon'],'cast');
  });
}
