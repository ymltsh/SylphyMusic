import 'package:flutter_test/flutter_test.dart';
import '../../lib/core/listening_report.dart';
import '../../lib/core/models.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_listening_api.dart';

void main() {
  test('personal data permissions are distinct and pages contain only references', () async {
    final host = PluginHost();
    final api = PluginListeningApi(recent: () => [const TrackRef('s','a'), const TrackRef('s','b')],
      loadReport: (range) async => ListeningReport(range:range,trackCount:1,plays:2,
        listenedMs:1200,buckets:[const ListeningBucket('0',1200)],tracks:[],artists:[]));
    api.register(host);
    final history = host.open('test.history', {'history.read'});
    final report = host.open('test.report', {'listening.read'});
    final library = host.open('test.library', {'library.read'});
    try {
      expect(await host.invoke(history,'history.recent',{'limit':1}), {
        'items':[{'sourceId':'s','id':'a'}],'offset':0,'total':2,'nextOffset':1});
      await expectLater(host.invoke(library,'history.recent',{}),throwsA(isA<PluginException>()));
      await expectLater(host.invoke(history,'listening.report',{'period':'day','day':'2026-12-13'}),throwsA(isA<PluginException>()));
      final value = await host.invoke(report,'listening.report',{'period':'day','day':'2026-12-13'}) as Map;
      expect(value['startDay'],'2026-12-13');
      expect(value['endDayExclusive'],'2026-12-14');
      expect(value['playCount'],2);
      await expectLater(host.invoke(report,'history.recent',{}),throwsA(isA<PluginException>()));
    } finally {host.close();}
  });

  test('report calendar range validation', () {
    final week = PluginListeningApi.parseRange('week','2026-12-13');
    expect(week.start,DateTime(2026,12,7));
    expect(week.end,DateTime(2026,12,14));
    for (final day in ['2026-02-29','2026-13-01','2026-12-00','2026-12-13T00:00:00','9999-01-01']) {
      expect(() => PluginListeningApi.parseRange('day',day),throwsA(isA<PluginException>()));
    }
  });
}
