import 'dart:math';

import 'daily_model_record.dart';
import 'models.dart';

/// A complete, dated, locally reproducible set of recommendations.
class DailyMix {
  const DailyMix(
    this.day,
    this.generation,
    this.items, {
    this.introduction = '',
    this.title = '写给你的今日音乐信',
    this.llmSucceeded = false,
    this.modelStages,
  });
  final String day;
  final int generation;
  final List<RecommendedTrack> items;
  final String introduction;
  final String title;
  final bool llmSucceeded;

  /// Null for snapshots generated before request receipts were available.
  final List<DailyModelStage>? modelStages;
  List<TrackRef> get refs => items.map((item) => item.track.ref).toList();
}

class RecommendedTrack {
  const RecommendedTrack(this.track, this.reason, this.score);
  final Track track;
  final String reason;
  final double score;
}

class RecommendedAlbum {
  const RecommendedAlbum({
    required this.representative,
    required this.groupKey,
    required this.trackCount,
    required this.reason,
    required this.score,
  });
  final Track representative;
  final String groupKey;
  final int trackCount;
  final String reason;
  final double score;
}

/// One private letter per generated daily recommendation round.
class RecommendationLetter {
  const RecommendationLetter({
    required this.id,
    required this.day,
    required this.generation,
    required this.content,
    required this.detailsText,
    required this.origin,
    required this.createdAtMs,
    this.title = '写给你的今日音乐信',
    this.coverRefs = const [],
    this.trackCount = 0,
    this.cardId = '',
  });

  final String cardId;
  final int id;
  final String day;
  final int generation;
  final String content;
  final String detailsText;
  final String origin;
  final int createdAtMs;
  final String title;
  final List<TrackRef> coverRefs;
  final int trackCount;
}

class TrackCandidate {
  const TrackCandidate({
    required this.track,
    required this.plays,
    required this.completions,
    required this.skips,
    required this.lastPlayedAt,
  });
  final Track track;
  final int plays, completions, skips;
  final int? lastPlayedAt;
}

class AlbumCandidate {
  const AlbumCandidate({
    required this.representative,
    required this.groupKey,
    required this.trackCount,
    required this.unplayedCount,
    required this.plays,
  });
  final Track representative;
  final String groupKey;
  final int trackCount, unplayedCount, plays;
}

/// Strict title + artist matching: do not remove live, remaster or remix suffixes.
String trendIdentity(String title, String artist) {
  String clean(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return '${clean(artist)}\u0000${clean(title)}';
}

String localDay(DateTime time) =>
    '${time.year.toString().padLeft(4, '0')}-'
    '${time.month.toString().padLeft(2, '0')}-'
    '${time.day.toString().padLeft(2, '0')}';

int stableSeed(String value) {
  var hash = 2166136261;
  for (final rune in value.runes) {
    hash = ((hash ^ rune) * 16777619) & 0x7fffffff;
  }
  return hash;
}

double bounded(double number) => max(0.0, min(1.0, number));
