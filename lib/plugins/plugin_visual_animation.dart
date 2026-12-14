import 'dart:convert';

import 'plugin_visual_binding.dart';

class VisualKeyframe {
  const VisualKeyframe(this.at,this.value);
  final double at,value;
  Map<String,double> toJson() => {'at':at,'value':value};
}

/// All tracks of a node share one normalized native clock.
class VisualAnimation {
  VisualAnimation._(this.durationMs,this.curve,this.repeat,this.trigger,this.tracks) {
    signature = jsonEncode(toJson());
  }
  final int durationMs;
  final String curve,repeat,trigger;
  final Map<String,List<VisualKeyframe>> tracks;
  late final String signature;
  int get cost => tracks.values.fold<int>(0,(n,track)=>n+track.length);

  static Never _invalid() => throw const FormatException('视觉动画声明无效');

  factory VisualAnimation.parse(Object? raw,String kind) {
    if (raw is! Map || raw.keys.any((k)=>!const {
      'durationMs','curve','repeat','trigger','tracks'}.contains(k))) _invalid();
    final duration = raw['durationMs'];
    final curve = raw['curve'] ?? 'linear';
    final repeat = raw['repeat'] ?? 'once';
    final trigger = raw['trigger'] ?? 'playing';
    if (duration is! int || duration < 16 || duration > 120000 ||
        !const {'linear','easeIn','easeOut','easeInOut'}.contains(curve) ||
        !const {'once','loop','pingPong'}.contains(repeat) ||
        !const {'playing','visible'}.contains(trigger)) _invalid();
    final input = raw['tracks'];
    if (input is! Map || input.isEmpty) _invalid();
    final tracks = <String,List<VisualKeyframe>>{};
    for (final entry in input.entries) {
      final key = entry.key, frames = entry.value;
      if (key is! String || !visualBoundRanges.containsKey(key) ||
          (key == 'progress' && kind != 'ring') ||
          frames is! List || frames.length < 2 || frames.length > 256) _invalid();
      final range = visualBoundRanges[key]!;
      final result = <VisualKeyframe>[];
      for (final frame in frames) {
        if (frame is! Map || frame.length != 2) _invalid();
        final at = frame['at'], value = frame['value'];
        if (at is! num || !at.isFinite || at < 0 || at > 1 ||
            (result.isNotEmpty && at <= result.last.at) ||
            value is! num || !value.isFinite || value < range.$1 || value > range.$2) _invalid();
        result.add(VisualKeyframe(at.toDouble(),value.toDouble()));
      }
      if (result.first.at != 0 || result.last.at != 1) _invalid();
      tracks[key] = List.unmodifiable(result);
    }
    return VisualAnimation._(duration,curve as String,repeat as String,trigger as String,
        Map.unmodifiable(tracks));
  }

  Map<String,Object> toJson() => {
    'durationMs':durationMs,'curve':curve,'repeat':repeat,'trigger':trigger,
    'tracks':tracks.map((key,frames)=>MapEntry(key,frames.map((frame)=>frame.toJson()).toList())),
  };

  double? sample(String key,double phase,double Function(double) ease) {
    final frames = tracks[key];
    if (frames == null) return null;
    if (phase <= 0) return frames.first.value;
    if (phase >= 1) return frames.last.value;
    // Binary search avoids a linear frame scan on every native tick.
    var low = 0, high = frames.length - 1;
    while (high-low > 1) {
      final mid = (low+high)~/2;
      if (frames[mid].at <= phase) { low=mid; } else { high=mid; }
    }
    final a=frames[low], b=frames[high];
    final t=ease((phase-a.at)/(b.at-a.at));
    return a.value+(b.value-a.value)*t;
  }
}
