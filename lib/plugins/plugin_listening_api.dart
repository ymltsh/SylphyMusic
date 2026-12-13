import '../core/listening_report.dart';
import '../core/models.dart';
import 'plugin_host.dart';

/// Separate consent for personal listening data. No recommendation profile,
/// raw session journal, credentials, internal SQL or fabricated timestamps.
class PluginListeningApi {
  PluginListeningApi({required this.recent, required this.loadReport});
  final List<TrackRef> Function() recent;
  final Future<ListeningReport> Function(ListeningRange) loadReport;

  void register(PluginHost host) {
    host.register('history.recent', _recent, permission: 'history.read');
    host.register('listening.report', _report, permission: 'listening.read',
      timeout: const Duration(seconds: 10));
  }

  int _integer(Object? value, int min, int max) {
    if (value is! int || value < min || value > max) {
      throw const PluginException('invalid_argument');
    }
    return value;
  }

  JsonObject _ref(TrackRef ref) => {'sourceId': ref.sourceId, 'id': ref.id};

  Future<Object?> _recent(PluginCall call, JsonObject args) async {
    call.checkActive();
    final offset = _integer(args['offset'] ?? 0, 0, 10000000);
    final limit = _integer(args['limit'] ?? 30, 1, 100);
    final refs = List<TrackRef>.of(recent());
    final items = refs.skip(offset).take(limit).map(_ref).toList();
    final end = offset + items.length;
    return {'items': items, 'offset': offset, 'total': refs.length,
      'nextOffset': items.isNotEmpty && end < refs.length ? end : null};
  }

  static ListeningRange parseRange(Object? period, Object? day) {
    final kind = ListeningPeriod.values.where((p) => p.name == period).firstOrNull;
    if (kind == null || day is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
      throw const PluginException('invalid_argument');
    }
    final parts = day.split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    if (date.year < 1900 || date.year > 9998 || date.year != parts[0] ||
        date.month != parts[1] || date.day != parts[2]) {
      throw const PluginException('invalid_argument');
    }
    return ListeningRange(kind, date);
  }

  String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<Object?> _report(PluginCall call, JsonObject args) async {
    final range = parseRange(args['period'], args['day']);
    final report = await loadReport(range);
    call.checkActive();
    return {
      'period': range.period.name,
      'startDay': _day(range.start), 'endDayExclusive': _day(range.end),
      'trackCount': report.trackCount, 'playCount': report.plays,
      'listenedMs': report.listenedMs,
      'buckets': [for (final b in report.buckets) {'label': b.label, 'listenedMs': b.listenedMs}],
      'tracks': [for (final rank in report.tracks) {
        'title': rank.title, 'artist': rank.artist, 'playCount': rank.plays,
        'listenedMs': rank.listenedMs, 'playable': rank.playable,
        'ref': rank.track == null ? null : _ref(rank.track!.ref),
      }],
      'artists': [for (final rank in report.artists) {
        'name': rank.title, 'playCount': rank.plays, 'listenedMs': rank.listenedMs,
      }],
    };
  }
}
