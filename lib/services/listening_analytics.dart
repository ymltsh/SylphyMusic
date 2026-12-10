import 'dart:async';
import 'dart:math';

import '../core/models.dart';
import '../core/recommendation_models.dart';
import '../data/recommendation_repository.dart';
import '../data/listening_report_repository.dart';
import 'listening_events.dart';
import 'playback.dart';

class _ActiveListen {
  _ActiveListen(this.ref, DateTime now, int nonce)
    : id = '${now.microsecondsSinceEpoch}-$nonce',
      startedAt = now.millisecondsSinceEpoch,
      localHour = now.hour,
      localWeekday = now.weekday,
      day = localDay(now);

  final TrackRef ref;
  final String id;
  final int startedAt, localHour, localWeekday;
  final String day;
  int listenedMs = 0;
  int lastPositionMs = -1;
  int lastClockMs = -1;
  int lastCheckpointMs = 0;
  int durationMs = 0;
  String? countDay;
  final Map<String, int> slices = {};
}

/// Listens to real playback progress, never to queue preparation or history UI.
/// All database writes are serialized, but no database call blocks native audio.
class ListeningAnalytics {
  ListeningAnalytics(this.playback, this.repository);
  final PlaybackCoordinator playback;
  final RecommendationRepository repository;
  final Stopwatch _clock = Stopwatch()..start();
  StreamSubscription<ListeningBoundary>? _boundaries;
  Future<void> _writes = Future<void>.value();
  _ActiveListen? _active;
  int _nonce = 0;
  bool _shuttingDown = false;
  bool _enabled = true;
  bool get enabled => _enabled;
  bool _personalized = true;
  bool get personalized => _personalized;
  bool _mutating = false;

  Future<void> initialize() async {
    _personalized =
        await repository.database.setting(
          'recommendation_personalization_enabled',
        ) !=
        'false';
    _enabled =
        await repository.database.setting('listening_recording_enabled') !=
        'false';
    playback.addListener(_observe);
    _boundaries = playback.listeningBoundaries.listen(_boundary);
  }

  void _queue(
    _ActiveListen session, {
    bool completed = false,
    bool skipped = false,
  }) {
    final duration = session.durationMs;
    final threshold = duration > 0
        ? min(30000, max(2000, duration ~/ 2))
        : 30000;
    final qualified = session.listenedMs >= threshold;
    if (qualified) session.countDay ??= localDay(DateTime.now());
    final at = DateTime.now().millisecondsSinceEpoch;
    final listened = session.listenedMs;
    final slices = Map<String, int>.of(session.slices);
    final countDay = session.countDay;
    _writes = _writes
        .then(
          (_) => repository.checkpoint(
            sessionId: session.id,
            track: session.ref,
            startedAt: session.startedAt,
            updatedAt: at,
            hour: session.localHour,
            weekday: session.localWeekday,
            day: session.day,
            listenedMs: listened,
            qualified: qualified,
            completed: completed && duration > 0 && listened >= duration * 0.6,
            skipped:
                skipped &&
                listened >= 2000 &&
                listened < min(30000, duration > 0 ? duration * .3 : 30000),
            reportSlices: slices,
            reportCountDay: countDay,
          ),
        )
        .catchError((Object _) {
          // Statistics must not interrupt music or escape into native callbacks.
        });
    session.lastCheckpointMs = listened;
  }

  void _finish({bool completed = false, bool skipped = false}) {
    final session = _active;
    _active = null;
    if (session == null || session.listenedMs == 0) return;
    _queue(session, completed: completed, skipped: skipped);
  }

  void _boundary(ListeningBoundary boundary) {
    if (!_enabled) return;
    final active = _active;
    if (active == null || active.ref != boundary.track) return;
    _finish(
      completed:
          boundary.kind == ListeningBoundaryKind.completed ||
          boundary.kind == ListeningBoundaryKind.repeatOne,
      skipped: boundary.kind == ListeningBoundaryKind.manualSkip,
    );
  }

  void _observe() {
    if (_shuttingDown || !_enabled || _mutating) return;
    final ref = playback.currentRef;
    if (_active != null && _active!.ref != ref) _finish();
    if (ref == null ||
        playback.error != null ||
        !playback.playing ||
        playback.buffering) {
      final active = _active;
      if (active != null) active.lastPositionMs = -1;
      return;
    }
    final position = playback.position.inMilliseconds;
    if (position < 0) return;
    var active = _active;
    if (active == null) {
      active = _ActiveListen(ref, DateTime.now(), ++_nonce);
      _active = active;
    }
    if (playback.duration.inMilliseconds > 0) {
      active.durationMs = playback.duration.inMilliseconds;
    }
    final nowMs = _clock.elapsedMilliseconds;
    final previous = active.lastPositionMs;
    final elapsed = active.lastClockMs < 0 ? 0 : nowMs - active.lastClockMs;
    final moved = previous < 0 ? 0 : position - previous;
    if (previous >= 0 && position + 1000 < previous) {
      // Backup for native repeat-one seeking to zero without changing TrackRef.
      if (active.durationMs > 0 &&
          previous >= active.durationMs - 2500 &&
          position <= 2500) {
        _finish(completed: true);
        active = _ActiveListen(ref, DateTime.now(), ++_nonce)
          ..durationMs = playback.duration.inMilliseconds;
        _active = active;
      }
    } else if (moved > 0 &&
        elapsed > 0 &&
        elapsed <= 10000 &&
        moved <= elapsed * playback.speed.clamp(.5, 2) * 1.5 + 750) {
      // Count wall time, not media position jumps, paused time or seek distance.
      active.listenedMs += elapsed;
      final end = DateTime.now();
      _addSlices(active, end, elapsed);
      final threshold = active.durationMs > 0
          ? min(30000, max(2000, active.durationMs ~/ 2))
          : 30000;
      if (active.listenedMs >= threshold && active.countDay == null) {
        active.countDay = localDay(
          end.subtract(
            Duration(milliseconds: min(elapsed, active.listenedMs - threshold)),
          ),
        );
      }
      if (active.listenedMs - active.lastCheckpointMs >= 15000) {
        _queue(active);
      }
    }
    // Repeated snapshots with unchanged position do not erase the clock baseline.
    if (moved == 0 && previous >= 0 && elapsed <= 10000) return;
    active.lastPositionMs = position;
    active.lastClockMs = nowMs;
  }

  void _addSlices(_ActiveListen session, DateTime end, int ms) {
    var cursor = end.subtract(Duration(milliseconds: ms));
    while (cursor.isBefore(end)) {
      var next = DateTime(
        cursor.year,
        cursor.month,
        cursor.day,
        cursor.hour + 1,
      );
      if (!next.isAfter(cursor)) next = cursor.add(const Duration(hours: 1));
      if (next.isAfter(end)) next = end;
      final key = '${localDay(cursor)}/${cursor.hour}';
      session.slices.update(
        key,
        (value) => value + next.difference(cursor).inMilliseconds,
        ifAbsent: () => next.difference(cursor).inMilliseconds,
      );
      cursor = next;
    }
  }

  Future<void> setPersonalized(bool value) async {
    await repository.database.setSetting(
      'recommendation_personalization_enabled',
      value ? 'true' : 'false',
    );
    _personalized = value;
  }

  Future<void> setEnabled(bool value) async {
    if (!value) {
      _enabled = false;
      _finish();
    }
    await _writes;
    await repository.database.setSetting(
      'listening_recording_enabled',
      value ? 'true' : 'false',
    );
    _enabled = value;
  }

  Future<void> forgetSource(String sourceId) async {
    if (_active?.ref.sourceId == sourceId) _finish();
    await _writes;
  }

  Future<void> clearStats() async {
    _mutating = true;
    try {
      final active = _active;
      if (active != null && active.listenedMs > 0) _queue(active);
      await _writes;
      // Keep the current session baseline so resetting recommendation data
      // neither reimports its old duration nor splits a report play in two.
      await repository.clearAnalytics(preserveSessionId: active?.id);
    } finally {
      _mutating = false;
    }
  }

  Future<void> clearReports() async {
    _mutating = true;
    try {
      _finish();
      await _writes;
      await ListeningReportRepository(repository.database).clear();
    } finally {
      _mutating = false;
    }
  }

  Future<void> flush() async {
    _observe();
    final active = _active;
    if (active != null && active.listenedMs > 0) _queue(active);
    await _writes;
  }

  Future<void> shutdown() async {
    if (_shuttingDown) return;
    _shuttingDown = true;
    playback.removeListener(_observe);
    await _boundaries?.cancel();
    _finish();
    await _writes;
    _clock.stop();
  }
}
