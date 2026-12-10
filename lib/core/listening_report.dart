import 'models.dart';
import 'recommendation_models.dart';

enum ListeningPeriod {
  day('日'),
  week('周'),
  month('月'),
  year('年');

  const ListeningPeriod(this.label);
  final String label;
}

class ListeningRange {
  ListeningRange(this.period, DateTime date)
    : start = switch (period) {
        ListeningPeriod.day => DateTime(date.year, date.month, date.day),
        ListeningPeriod.week => DateTime(
          date.year,
          date.month,
          date.day - date.weekday + 1,
        ),
        ListeningPeriod.month => DateTime(date.year, date.month),
        ListeningPeriod.year => DateTime(date.year),
      };
  final ListeningPeriod period;
  final DateTime start;
  DateTime get end => switch (period) {
    ListeningPeriod.day => DateTime(start.year, start.month, start.day + 1),
    ListeningPeriod.week => DateTime(start.year, start.month, start.day + 7),
    ListeningPeriod.month => DateTime(start.year, start.month + 1),
    ListeningPeriod.year => DateTime(start.year + 1),
  };
  ListeningRange shift(int direction) =>
      ListeningRange(period, switch (period) {
        ListeningPeriod.day => DateTime(
          start.year,
          start.month,
          start.day + direction,
        ),
        ListeningPeriod.week => DateTime(
          start.year,
          start.month,
          start.day + 7 * direction,
        ),
        ListeningPeriod.month => DateTime(start.year, start.month + direction),
        ListeningPeriod.year => DateTime(start.year + direction),
      });
  String get title => switch (period) {
    ListeningPeriod.day => localDay(start),
    ListeningPeriod.week =>
      '${localDay(start)} — ${localDay(DateTime(end.year, end.month, end.day - 1))}',
    ListeningPeriod.month =>
      '${start.year}-${start.month.toString().padLeft(2, '0')}',
    ListeningPeriod.year => '${start.year} 年',
  };

  String get summaryPeriod {
    final now = DateTime.now();
    if (!now.isBefore(start) && now.isBefore(end)) {
      return switch (period) {
        ListeningPeriod.day => '今天',
        ListeningPeriod.week => '本周',
        ListeningPeriod.month => '本月',
        ListeningPeriod.year => '今年',
      };
    }
    return switch (period) {
      ListeningPeriod.day =>
        '在 ${start.year} 年 ${start.month} 月 ${start.day} 日',
      ListeningPeriod.week => '在这一周',
      ListeningPeriod.month => '在 ${start.year} 年 ${start.month} 月',
      ListeningPeriod.year => '在 ${start.year} 年',
    };
  }
}

class ListeningBucket {
  const ListeningBucket(this.label, this.listenedMs);
  final String label;
  final int listenedMs;
}

class ListeningRank {
  const ListeningRank({
    required this.title,
    required this.artist,
    required this.plays,
    required this.listenedMs,
    this.track,
    this.playable = false,
  });
  final String title, artist;
  final int plays, listenedMs;
  final Track? track;
  final bool playable;
}

class ListeningReport {
  const ListeningReport({
    required this.range,
    required this.trackCount,
    required this.plays,
    required this.listenedMs,
    required this.buckets,
    required this.tracks,
    required this.artists,
  });
  final ListeningRange range;
  final int trackCount, plays, listenedMs;
  final List<ListeningBucket> buckets;
  final List<ListeningRank> tracks, artists;
  String get summaryBody => '，你${range.summaryPeriod}听过 $trackCount 首歌曲';
}

String listeningDuration(int ms) {
  final seconds = ms ~/ 1000;
  if (seconds < 60) return '$seconds 秒';
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes 分钟';
  return '${minutes ~/ 60} 小时 ${minutes % 60} 分钟';
}
