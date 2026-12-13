import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_extension_points.dart';
import '../../lib/services/recommendation_service.dart';

void main(){
  test('recommendation order only permits exact permutations',(){
    final original=['a','b','c'];
    expect(applyRecommendationOrder(original,[2,0,1]),['c','a','b']);
    for(final invalid in [null,[],[0,1],[0,1,1],[0,1,3],[-1,0,1],[0,1,2.0],['0',1,2]]){
      expect(identical(applyRecommendationOrder(original,invalid),original),isTrue);
    }
  });
  test('extension validators distinguish text and ordering contracts',(){
    const point=PluginExtensionPoint.recommendationOrder;
    expect(point.accepts([1,0]),isTrue);
    expect(point.accepts([1,1]),isFalse);
    expect(point.accepts('text'),isFalse);
    expect(point.accepts(List.generate(101,(i)=>i)),isFalse);
    expect(PluginExtensionPoint.lyricsTransform.accepts([1,0]),isFalse);
    expect(PluginExtensionPoint.lyricsTransform.accepts('lyrics'),isTrue);
  });
}
