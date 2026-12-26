import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/root_contract.dart';
import '../core/models.dart';
import '../core/daily_model_record.dart';
import '../core/recommendation_models.dart';
import '../core/penpal_mailbox_models.dart';
import '../data/app_db.dart';
import '../data/recommendation_repository.dart';
import '../data/penpal_mailbox_repository.dart';
import 'public_music_trends.dart';
import 'recommendation_engine.dart';
import 'api_settings.dart' show LlmEndpoint;
import 'llm_recommendations.dart';
import 'penpal_memory.dart';
import 'rp_runtime.dart';
import 'rp_journal_service.dart';
import 'rp_prompt_context.dart';
import 'diagnostic_logs.dart';

enum DailyLetterStage { inviting, selecting, writing, sealing }

/// Two independent daily snapshots, both based on the user's own library.
@rootModule
class RecommendationService {
  RecommendationService(
    this.db,
    this.repository, {
    LlmRecommendationClient? llm,
    this.diagnostics,
    this.memory,
    this.rpRuntime,
    this.journal,
    this.mailbox,
    this.orderResults,
    this.provideCandidates,
  }) : llm = llm,
       _trends = PublicMusicTrends(db);
  /// Optional ordering only; the original candidates and reasons stay intact.
  final Future<Object?> Function(String kind, List<Track> tracks)? orderResults;
  final Future<List<TrackCandidate>?> Function(bool personal,int limit)? provideCandidates;
  final DiagnosticLogs? diagnostics;

  Future<List<T>> _order<T>(String kind,List<T> items,Track Function(T) track) async {
    final hook=orderResults;
    if(_closed || hook==null || items.length<2 || items.length>100)return items;
    try {
      final result=await hook(kind,List.unmodifiable(items.map(track)));
      if(_closed)return items;
      return applyRecommendationOrder(items,result);
    } catch (_) {return items;}
  }
  void _record(String event, String type, {int? count, String? reason}) {
    diagnostics?.record(
      'recommendation',
      event,
      details: {'type': type, 'result_count': count, 'reason': reason},
    );
  }

  final AppDb db;
  final RecommendationRepository repository;
  final LlmRecommendationClient? llm;
  final PenpalMemory? memory;
  final RpRuntime? rpRuntime;
  final RpJournalService? journal;

  /// Called only after a cached snapshot has been ruled out.
  Future<void> _prepareJournalForRecommendation(String cardId) async {
    if (_closed ||
        llm?.enabled != true ||
        journal == null ||
        memory == null ||
        memory!.personaKey != cardId)
      return;
    try {
      final state = await memory!.snapshot();
      if (!state.enabled || !state.recallEnabled) return;
      await journal!.prepareForRecommendation(cardId);
    } catch (_) {
      // Never block a recommendation because diary processing failed.
      // Pending evidence remains available to the shared RP context.
    }
  }

  final PenpalMailboxRepository? mailbox;
  final PublicMusicTrends _trends;
  final RecommendationEngine _engine = const RecommendationEngine();
  Future<DailyMix>? _dailyInFlight;
  Future<List<RecommendedAlbum>>? _albumsInFlight;
  bool _closed = false;
  final dailyStage = ValueNotifier(DailyLetterStage.inviting);

  static const allowedRefreshCounts = <int>[1, 2, 3, 4, 6];

  Future<int> dailyRefreshCount() async {
    final stored = int.tryParse(
      await db.setting('recommendation_daily_refresh_count') ?? '',
    );
    return allowedRefreshCounts.contains(stored) ? stored! : 3;
  }

  Future<void> setDailyRefreshCount(int value) async {
    if (!allowedRefreshCounts.contains(value)) {
      throw ArgumentError.value(value, 'value', '支持 1、2、3、4、6 次');
    }
    await db.setSetting('recommendation_daily_refresh_count', '$value');
  }

  String _dailyPeriod(DateTime now, int count) =>
      '$count:${(now.hour * count) ~/ 24}';

  Future<DailyMix> daily({bool regenerate = false}) {
    if (_closed)
      return Future.error(StateError('Recommendation service closed'));
    final ongoing = _dailyInFlight;
    if (ongoing != null) {
      if (!regenerate) return ongoing;
      // An explicit "换一批" must not silently reuse an automatic request.
      return ongoing.then(
        (_) => daily(regenerate: true),
        onError: (Object _, StackTrace __) => daily(regenerate: true),
      );
    }
    dailyStage.value = DailyLetterStage.inviting;
    return _dailyInFlight = _makeDaily(regenerate)
        .catchError((Object error) {
          _record('generation_failed', 'daily', reason: 'generation_error');
          throw error;
        })
        .whenComplete(() {
          _dailyInFlight = null;
        });
  }

  Future<DailyMix> _makeDaily(bool regenerate) async {
    _record(
      'generation_started',
      'daily',
      reason: regenerate ? 'manual_refresh' : 'load',
    );
    final now = DateTime.now();
    final day = localDay(now);
    final period = _dailyPeriod(now, await dailyRefreshCount());
    final previous = await repository.latestSnapshot('daily', day);
    final llmTag = llm?.configurationTag ?? 'local';
    final activeCardId = memory?.personaKey ?? 'primary';
    if (previous != null &&
        !regenerate &&
        previous.llmTag == llmTag &&
        previous.refreshPeriod == period) {
      final ready = await repository.dailyItems(previous.id);
      if (ready.isNotEmpty &&
          ready.length >= (previous.itemCount * .75).ceil()) {
        _record('snapshot_reused', 'daily', count: ready.length);
        return DailyMix(
          day,
          previous.generation,
          ready,
          introduction: previous.introduction,
          title: previous.letterTitle.isEmpty
              ? '写给你的今日音乐信'
              : previous.letterTitle,
          llmSucceeded: previous.llmSucceeded,
          modelStages: previous.modelStages,
        );
      }
    }
    await _prepareJournalForRecommendation(activeCardId);
    dailyStage.value = DailyLetterStage.selecting;
    final generation = await repository.nextDailyGeneration(
      day,
      previous: previous?.generation ?? -1,
    );
    final seed = stableSeed('daily:$day:$generation:v1');
    final personal =
        await db.setting('recommendation_personalization_enabled') != 'false';
    List<TrackCandidate>? provided;
    if(provideCandidates!=null && !_closed){
      try{provided=await provideCandidates!(personal,1200);}catch(_){/* native fallback */}
    }
    final candidates = provided ?? (personal
        ? await repository.candidates(seed)
        : await repository.randomCandidates(seed));
    if (candidates.isEmpty) {
      _record('generation_empty', 'daily', count: 0, reason: 'no_candidates');
      return DailyMix(day, generation, const []);
    }
    final favorites = personal ? await repository.favoriteKeys() : <String>{};
    final recent = await repository.recentTracks(now);
    final affinity = personal
        ? await repository.timeArtistAffinity(now)
        : <String, int>{};
    // Public charts are optional. Network errors fall back to the last chart
    // cache or to an entirely local recommendation.
    final trends = await _trends.load();
    final result = _engine.daily(
      seed: seed,
      now: now,
      candidates: candidates,
      favorites: favorites,
      recent: recent,
      timeArtists: affinity,
      trends: trends,
    );
    final hydrated = <RecommendedTrack>[];
    for (final item in result) {
      final full = await db.track(item.track.ref);
      if (full != null && !full.missing) {
        hydrated.add(RecommendedTrack(full, item.reason, item.score));
      }
    }
    PenpalMailboxNote? pendingNote;
    if (mailbox != null) {
      try {
        pendingNote = await mailbox!.pending(activeCardId);
      } catch (_) {
        // A broken outbox must never prevent local recommendations.
      }
    }
    final mainLetter =
        pendingNote != null || !await repository.hasDailyLetter(day);
    var finalTracks = hydrated;
    var introduction = _localLetter(hydrated, mainLetter: mainLetter);
    var title = '写给你的今日音乐信';
    var letterFromLlm = false;
    final modelStages = <DailyModelStage>[];
    var selfReflection = '';
    var letterTopic = '';
    if (!_closed && llm?.enabled == true && hydrated.isNotEmpty) {
      final options = [...hydrated];
      if (llm!.settings.llmMode == 'lead') {
        final selected = options.map((item) => item.track.ref.key).toSet();
        final remainder = candidates
            .where(
              (item) =>
                  !selected.contains(item.track.ref.key) &&
                  item.track.title.trim().isNotEmpty &&
                  item.track.artist.trim().isNotEmpty,
            )
            .toList();
        remainder.sort(
          (a, b) =>
              stableSeed('$seed:${a.track.ref.key}')
                  .compareTo(stableSeed('$seed:${b.track.ref.key}')),
        );
        for (final option in remainder) {
          if (options.length >= 48) break;
          final full = await db.track(option.track.ref);
          if (full == null || full.missing) continue;
          options.add(RecommendedTrack(full, '曲库中的更多发现', .18));
        }
      }
      // Legacy chat memories were purged in v21. Use the unified RP runtime
      // for state, conditional world lore, episodic recall and topic cooldown.
      Map<String, Object?> memoryContext = const {};
      var rpReady = rpRuntime != null && journal != null && memory != null;
      if (rpReady) {
        try {
          memoryContext = await RpPromptContext.build(
            cardId: activeCardId,
            memory: memory!,
            runtime: rpRuntime!,
            journal: journal!,
            currentMessage: pendingNote?.content ?? '',
            checkEvents: true,
          );
        } catch (_) {
          // An unavailable RP context produces a local recommendation,
          // never a memoryless AI letter marked as a successful RP result.
          rpReady = false;
        }
      }
      final selection = rpReady
          ? await llm!.daily(
              options,
              now: now,
              mainLetter: mainLetter,
              penpalMemory: memoryContext,
              pendingLetter: pendingNote?.content ?? '',
              pendingSongReferences: [
                for (final song in pendingNote?.songReferences ?? [])
                  song.asContext(),
              ],
              onWriting: () => dailyStage.value = DailyLetterStage.writing,
              onModelStage: modelStages.add,
              playCounts: {
                for (final candidate in candidates)
                  candidate.track.ref.key: candidate.plays,
              },
              favorites: favorites,
              publicTrends: trends,
            )
          : null;
      if (selection != null) {
        finalTracks = _mergeDailySelection(hydrated, options, selection);
        if (selection.title.trim().isNotEmpty) title = selection.title.trim();
        selfReflection = selection.selfReflection;
        letterTopic = selection.topic;
        if (selection.introduction.trim().isNotEmpty &&
            (pendingNote == null || selection.reply.trim().isNotEmpty)) {
          introduction = pendingNote == null
              ? selection.introduction
              : '${selection.reply.trim()}\n\n${selection.introduction.trim()}';
          letterFromLlm = true;
        }
        _record('llm_applied', 'daily', count: finalTracks.length);
      } else {
        _record(
          'local_fallback',
          'daily',
          count: hydrated.length,
          reason: 'llm_failed',
        );
      }
    } else {
      _record(
        'local_selected',
        'daily',
        count: hydrated.length,
        reason: _closed
            ? 'closed'
            : llm?.enabled != true
            ? 'llm_disabled'
            : 'no_candidates',
      );
    }
    if (_closed) {
      return DailyMix(
        day,
        generation,
        finalTracks,
        introduction: introduction,
        title: title,
        llmSucceeded: letterFromLlm,
      );
    }
    finalTracks = await _order('tracks',finalTracks,(item)=>item.track);
    if (_closed) {
      return DailyMix(day,generation,finalTracks,introduction:introduction,title:title,llmSucceeded:letterFromLlm);
    }
    // A role switch during generation cannot silently archive a letter
    // under the newly selected character.
    if (memory != null && activeCardId != memory!.personaKey) {
      return DailyMix(
        day,
        generation,
        finalTracks,
        introduction: introduction,
        title: title,
        llmSucceeded: false,
      );
    }
    dailyStage.value = DailyLetterStage.sealing;
    await repository.saveDaily(
      day,
      generation,
      seed,
      finalTracks,
      introduction: introduction,
      letterTitle: title,
      letterOrigin: letterFromLlm ? 'llm' : 'local',
      cardId: activeCardId,
      llmTag: llmTag,
      refreshPeriod: period,
      llmSucceeded: letterFromLlm,
      modelStages: modelStages,
      answeredNote: letterFromLlm ? pendingNote : null,
    );
    // Only actual user interaction is RP memory evidence. Generated letters
    // without a reply must not recursively teach the character its own words.
    _record('generation_completed', 'daily', count: finalTracks.length);
    return DailyMix(
      day,
      generation,
      finalTracks,
      introduction: introduction,
      title: title,
      llmSucceeded: letterFromLlm,
      modelStages: List.unmodifiable(modelStages),
    );
  }

  /// A deterministic private note, used if no model is configured or available.
  String _localLetter(List<RecommendedTrack> tracks, {bool mainLetter = true}) {
    if (tracks.isEmpty) return '';
    final titles = tracks
        .take(2)
        .map(
          (item) =>
              '《${String.fromCharCodes(item.track.title.runes.take(60))}》',
        )
        .toList();
    final songs = titles.join('和');
    if (!mainLetter) {
      return '今天又从曲库里挑出了$songs。'
          '这次只留一张短笺：不必急着听完，遇见喜欢的再慢慢听。\n\n'
          '你的音乐笔友';
    }
    return '你好：\n\n'
        '今天翻看你的曲库时，我留意到了$songs。'
        '我不知道此刻你最想听哪一种声音，也不想替你的心情下结论。'
        '只是觉得，熟悉与陌生的名字放在一起，或许会碰出新的趣味。\n\n'
        '所以我把这几首和另外一些曲子放在一起。'
        '不必急着听完，想起的时候再点开就好。\n\n'
        '你的音乐笔友';
  }

  Future<List<RecommendedAlbum>> albums({bool regenerate = false}) {
    if (_closed)
      return Future.error(StateError('Recommendation service closed'));
    return _albumsInFlight ??= _makeAlbums(regenerate)
        .catchError((Object error) {
          _record('generation_failed', 'albums', reason: 'generation_error');
          throw error;
        })
        .whenComplete(() {
          _albumsInFlight = null;
        });
  }

  Future<List<RecommendedAlbum>> _makeAlbums(bool regenerate) async {
    _record(
      'generation_started',
      'albums',
      reason: regenerate ? 'manual_refresh' : 'load',
    );
    final day = localDay(DateTime.now());
    final previous = await repository.latestSnapshot('albums', day);
    final llmTag = llm?.configurationTag ?? 'local';
    if (previous != null && !regenerate && previous.llmTag == llmTag) {
      final ready = await repository.albumItems(previous.id);
      if (ready.isNotEmpty &&
          ready.length >= (previous.itemCount * .75).ceil()) {
        _record('snapshot_reused', 'albums', count: ready.length);
        return ready;
      }
    }
    await _prepareJournalForRecommendation(memory?.personaKey ?? 'primary');
    final generation = (previous?.generation ?? -1) + 1;
    final seed = stableSeed('albums:$day:$generation:v1');
    final candidates = await repository.albumCandidates();
    if (candidates.isEmpty) {
      _record('generation_empty', 'albums', count: 0, reason: 'no_candidates');
      return [];
    }
    final personal =
        await db.setting('recommendation_personalization_enabled') != 'false';
    final listens = personal
        ? await repository.candidates(seed)
        : <TrackCandidate>[];
    final favorites = personal ? await repository.favoriteKeys() : <String>{};
    final result = _engine.albums(
      seed: seed,
      candidates: candidates,
      listeningCandidates: listens,
      favorites: favorites,
    );
    final hydrated = <RecommendedAlbum>[];
    for (final item in result) {
      final full = await db.track(item.representative.ref);
      if (full != null && !full.missing) {
        hydrated.add(
          RecommendedAlbum(
            representative: full,
            groupKey: item.groupKey,
            trackCount: item.trackCount,
            reason: item.reason,
            score: item.score,
          ),
        );
      }
    }
    var finalAlbums = hydrated;
    if (!_closed && llm?.enabled == true && hydrated.isNotEmpty) {
      final options = [...hydrated];
      if (llm!.settings.llmMode == 'lead') {
        final selected = options
            .map(
              (item) => '${item.representative.ref.sourceId}|${item.groupKey}',
            )
            .toSet();
        final remainder = candidates
            .where(
              (item) => !selected.contains(
                '${item.representative.ref.sourceId}|${item.groupKey}',
              ),
            )
            .toList();
        remainder.sort(
          (a, b) =>
              stableSeed('$seed:${a.groupKey}:${a.representative.ref.sourceId}')
                  .compareTo(
                    stableSeed(
                      '$seed:${b.groupKey}:${b.representative.ref.sourceId}',
                    ),
                  ),
        );
        for (final item in remainder) {
          if (options.length >= 16) break;
          final full = await db.track(item.representative.ref);
          if (full == null || full.missing) continue;
          options.add(
            RecommendedAlbum(
              representative: full,
              groupKey: item.groupKey,
              trackCount: item.trackCount,
              reason: '值得探索的专辑',
              score: .18,
            ),
          );
        }
      }
      Map<String, Object?> albumRpContext = const {};
      var rpReady = rpRuntime != null && journal != null && memory != null;
      if (rpReady) {
        try {
          albumRpContext = await RpPromptContext.build(
            cardId: memory!.personaKey,
            memory: memory!,
            runtime: rpRuntime!,
            journal: journal!,
            checkEvents: false,
          );
        } catch (_) {
          rpReady = false;
        }
      }
      final selection = rpReady
          ? await llm!.albums(
              options,
              now: DateTime.now(),
              rpContext: albumRpContext,
            )
          : null;
      if (selection != null) {
        finalAlbums = _mergeAlbumSelection(hydrated, options, selection);
        _record('llm_applied', 'albums', count: finalAlbums.length);
      } else {
        _record(
          'local_fallback',
          'albums',
          count: hydrated.length,
          reason: 'llm_failed',
        );
      }
    } else {
      _record(
        'local_selected',
        'albums',
        count: hydrated.length,
        reason: _closed
            ? 'closed'
            : llm?.enabled != true
            ? 'llm_disabled'
            : 'no_candidates',
      );
    }
    if (_closed) return finalAlbums;
    finalAlbums = await _order('albums',finalAlbums,(item)=>item.representative);
    if (_closed) return finalAlbums;
    await repository.saveAlbums(
      day,
      generation,
      seed,
      finalAlbums,
      llmTag: llmTag,
    );
    _record('generation_completed', 'albums', count: finalAlbums.length);
    return finalAlbums;
  }

  List<RecommendedTrack> _mergeDailySelection(
    List<RecommendedTrack> baseline,
    List<RecommendedTrack> options,
    LlmSelection selection,
  ) {
    final chosen = <RecommendedTrack>[];
    final used = <String>{};
    final artists = <String, int>{};
    final albums = <String, int>{};
    void append(RecommendedTrack item, String reason, {bool relax = false}) {
      if (chosen.length >= baseline.length) return;
      final track = item.track;
      if (used.contains(track.ref.key)) return;
      if (!relax &&
          ((artists[track.artistGroup] ?? 0) >= 3 ||
              (albums[track.albumGroup] ?? 0) >= 2))
        return;
      used.add(track.ref.key);
      artists[track.artistGroup] = (artists[track.artistGroup] ?? 0) + 1;
      albums[track.albumGroup] = (albums[track.albumGroup] ?? 0) + 1;
      chosen.add(RecommendedTrack(track, reason, item.score));
    }

    for (final id in selection.order) {
      final item = options[id];
      append(item, selection.reasons[id] ?? item.reason);
    }
    for (final item in baseline) {
      append(item, item.reason);
    }
    for (final item in baseline) {
      append(item, item.reason, relax: true);
    }
    return chosen;
  }

  List<RecommendedAlbum> _mergeAlbumSelection(
    List<RecommendedAlbum> baseline,
    List<RecommendedAlbum> options,
    LlmSelection selection,
  ) {
    final result = <RecommendedAlbum>[];
    final used = <String>{};
    void add(RecommendedAlbum item, String reason) {
      if (result.length >= baseline.length) return;
      final key = '${item.representative.ref.sourceId}|${item.groupKey}';
      if (!used.add(key)) return;
      result.add(
        RecommendedAlbum(
          representative: item.representative,
          groupKey: item.groupKey,
          trackCount: item.trackCount,
          reason: reason,
          score: item.score,
        ),
      );
    }

    for (final id in selection.order) {
      final item = options[id];
      add(item, selection.reasons[id] ?? item.reason);
    }
    for (final item in baseline) {
      add(item, item.reason);
    }
    return result;
  }

  Future<DailyMix> hide(TrackRef ref) async {
    await repository.hideTrack(ref);
    return daily(regenerate: true);
  }

  Future<void> setOnlineChartsEnabled(bool enabled) => db.setSetting(
    'recommendation_public_charts_enabled',
    enabled ? 'true' : 'false',
  );

  Future<bool> get onlineChartsEnabled async =>
      await db.setting('recommendation_public_charts_enabled') != 'false';

  Future<void> clearStatistics() async {
    await repository.clearAnalytics();
  }

  Future<LlmConnectionTestResult> checkLlmConnection({
    required LlmEndpoint endpoint,
  }) async =>
      await llm?.checkConnection(endpoint: endpoint) ??
      const LlmConnectionTestResult(success: false, error: 'LLM 服务尚未初始化');

  Future<void> shutdown() async {
    _closed = true;
    llm?.close();
    await _dailyInFlight?.catchError((Object _) => DailyMix('', 0, const []));
    await _albumsInFlight?.catchError((Object _) => <RecommendedAlbum>[]);
    dailyStage.dispose();
  }
}

/// Only exact permutations of the supplied candidates are accepted. Insertion,
/// deletion, duplication and out-of-range indexes leave the native list intact.
List<T> applyRecommendationOrder<T>(List<T> items,Object? result) {
  if(result is! List || result.length!=items.length ||
      result.any((i)=>i is! int || i<0 || i>=items.length) ||
      result.toSet().length!=items.length)return items;
  return [for(final index in result.cast<int>())items[index]];
}
