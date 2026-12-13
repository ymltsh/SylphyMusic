import 'package:flutter_test/flutter_test.dart';
import '../../lib/plugins/plugin_playback_target.dart';
import '../../lib/plugins/plugin_host.dart';

Map<String, Object?> state() => {
  'tracks': [{'sourceId':'s', 'id':'t'}], 'index':0,
  'positionMs':500, 'durationMs':1000, 'playing':true, 'buffering':false,
  'volume':80, 'speed':1, 'mode':'listLoop',
};

void main() {
  test('remote state projection is independent', () {
    final projected = PluginPlaybackState.parse(state());
    expect(projected.queue.tracks, ['["s","t"]']);
    expect(projected.position.inMilliseconds, 500);
    expect(projected.playing, isTrue);
  });
  test('rejects malformed, out of range and oversized remote states', () {
    for (final change in [
      {'index':1}, {'positionMs':1001}, {'volume':double.nan},
      {'mode':'arbitrary'}, {'tracks':[]}, {'tracks':List.filled(101, {'sourceId':'s','id':'t'})},
    ]) {
      expect(() => PluginPlaybackState.parse({...state(), ...change}), throwsA(isA<PluginException>()));
    }
  });
}
