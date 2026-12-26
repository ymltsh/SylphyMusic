import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_ui_invalidations.dart';

void main() {
  testWidgets('invalidation coalesces and matches only its session and surface', (tester) async {
    final host = PluginHost();
    final a = host.open('test.a', {});
    final b = host.open('test.b', {});
    final bus = PluginUiInvalidations();
    final updates = <PluginUiUpdate>[];
    bus.addListener(() => updates.add(bus.latest!));
    final identity = Object();
    bus.invalidate(a, identity, 'page', 'main');
    bus.invalidate(a, identity, 'page', 'main');
    bus.invalidate(a, identity, 'component', 'status');
    await tester.pump(const Duration(milliseconds: 499));
    expect(updates, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(updates, hasLength(1));
    expect(updates.single.matches(a.id, identity, 'page', 'main'), isTrue);
    expect(updates.single.matches(a.id, identity, 'component', 'status'), isTrue);
    expect(updates.single.matches(b.id, identity, 'page', 'main'), isFalse);
    expect(updates.single.matches(a.id, Object(), 'page', 'main'), isFalse);
    expect(bus.latest, isNull);
    bus.invalidate(a, identity, 'page', 'main');
    host.revoke(a);
    await tester.pump(const Duration(seconds: 1));
    expect(updates, hasLength(1));
    bus.dispose();
    host.close();
  });
}
