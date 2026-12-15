import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart' hide Track;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:synchronized/synchronized.dart';

import '../core/models.dart';
import '../data/app_db.dart';
import 'audio_output_recovery_policy.dart';
import 'early_resume_recovery_policy.dart';
import 'artwork.dart';
import 'cache.dart';
import 'diagnostic_logs.dart';
import 'media_proxy.dart';
import 'listening_events.dart';
import 'media_session_projection.dart';
import 'native_command_gate.dart';
import 'notification_clock.dart';
import 'playback_reliability.dart';
import 'transient_focus_policy.dart';

/// Metadata sent to Android must include an actual artwork URI; the platform
/// cannot access Flutter's in-widget Image.file cache automatically.
MediaItem mediaItemForTrack(Track track, {Uri? artUri}) => MediaItem(
  id: track.ref.key,
  title: track.title,
  artist: track.artist,
  album: track.album,
  duration: Duration(milliseconds: track.durationMs),
  artUri: artUri,
);

class PlaybackCoordinator extends ChangeNotifier {
  PlaybackCoordinator(this.db, this.proxy, this.cache, {this.diagnostics});
  final StreamController<ListeningBoundary> _listeningEvents =
      StreamController<ListeningBoundary>.broadcast(sync: true);
  final _viewState = ValueNotifier<int>(0);
  final _seekEvents=StreamController<({TrackRef ref,int positionMs})>.broadcast(sync:true);
  Stream<({TrackRef ref,int positionMs})> get seekEvents=>_seekEvents.stream;
  @protected
  void emitSeek(TrackRef? ref,int positionMs){
    if(ref!=null && _seekEvents.hasListener && !_seekEvents.isClosed)_seekEvents.add((ref:ref,positionMs:positionMs));
  }

  /// UI state excluding normal position samples. Progress and lyrics can
  /// continue listening to this coordinator for the full event stream.
  Listenable get viewState => _viewState;

  @override
  void notifyListeners() {
    _viewState.value++;
    super.notifyListeners();
  }

  @protected
  void notifyPositionChanged() => super.notifyListeners();

  void _disposeNotifiers() {
    unawaited(_seekEvents.close());
    _viewState.dispose();
    super.dispose();
  }

  Stream<ListeningBoundary> get listeningBoundaries => _listeningEvents.stream;
  @protected
  void emitListeningBoundary(TrackRef? ref, ListeningBoundaryKind kind) {
    if (ref != null && !_listeningEvents.isClosed) {
      _listeningEvents.add(ListeningBoundary(ref, kind));
    }
  }

  static const _nativeDiagnosticChannel = MethodChannel(
    'music.sylphy/playback_diagnostics',
  );
  final AppDb db;
  final MediaProxy proxy;
  final CacheManager cache;
  final DiagnosticLogs? diagnostics;
  late Player player = Player();
  bool get hasLoadedOutput => player.state.playlist.medias.isNotEmpty;
  QueueSnapshot snapshot = const QueueSnapshot();
  Track? current;
  bool playing = false, buffering = false;
  // Play intent must survive the native player's between-track false events.
  // audio_service uses PlaybackState.playing to keep the Android FGS alive.
  bool _playRequested = false;
  Duration position = Duration.zero, duration = Duration.zero;
  String? error;
  int failures = 0;
  String replayGain = 'no';
  bool mixWithOthers = false;
  bool usbAudioConnected = false;
  bool eqEnabled = false;
  bool eqCanUndo = false;
  String eqPreset = 'flat';
  List<int> eqGains = List<int>.filled(10, 0);
  Future<void> setMixWithOthers(bool enabled) async {}
  Future<void> setEqEnabled(bool enabled) async {}
  Future<void> setEqPreset(String preset) async {}
  Future<void> setEqBand(int index, int gain) async {}
  Future<void> undoEq() async {}
  Future<void> setNativeDiagnostics(bool enabled) async {}
  double speed = 1.0;
  double volume = 100;
  double _lastAudibleVolume = 100;
  @protected
  void rememberAudibleVolume(double value) {
    if (volume > 0) _lastAudibleVolume = volume;
    if (value > 0) _lastAudibleVolume = value.clamp(0, 100);
  }

  Future<void> toggleMute() => setVolume(volume > 0 ? 0 : _lastAudibleVolume);
  // Avoid cutting the PCM waveform at an arbitrary non-zero sample on pause.
  // This envelope is separate from saved volume and Android audio ducking.
  static const _fadeOutDuration = Duration(milliseconds: 48);
  static const _fadeInDuration = Duration(milliseconds: 64);
  static const _fadeStep = Duration(milliseconds: 8);
  final Lock _volumeWriteLock = Lock();
  // All native transport operations share the same serialized gate.
  final NativeCommandGate _nativeCommands = NativeCommandGate();
  bool _nativeEngineBroken = false;
  double _playbackGain = 1;
  int _gainGeneration = 0;
  bool _opening = false, _userPaused = false;
  bool _handlingFailure = false;
  bool _finishingTrack = false;
  // Covers the await before player.open when navigating away from a track.
  int _navigationInFlight = 0;
  // An Android audio-focus loss is not a user pause. The lease has one owner
  // and keeps the media FGS alive only for an eligible transient interruption.
  final TransientFocusPolicy<TrackRef> _focusRecovery =
      TransientFocusPolicy<TrackRef>();
  bool get _focusWasLost => _focusRecovery.blocked;
  bool _ducking = false;
  Timer? _focusResumeTimer;
  Timer? _focusHoldTimer;
  int _focusResumeEpoch = 0;
  static const _focusResumeDelay = Duration(seconds: 2);
  static const _focusResumeMaxAge = Duration(seconds: 15);
  static const _focusHoldLimit = Duration(minutes: 5);
  int _lastSaved = 0;
  int _reconnects = 0;
  TrackRef? _recoveryRef;
  DateTime? _proxyTicketIssuedAt;
  DateTime? _pausedAt;
  bool _openedWithProxy = false;
  bool _openedFromCompleteCache = false;
  Timer? _resumeProgressTimer;
  // A near-EOF media_kit error can precede completed by a few hundred ms.
  // Hold it briefly to avoid racing the real single-track repeat transition.
  Timer? _pendingEndErrorTimer;
  int? _pendingEndErrorLoad;
  int? _resumeReopenTriedIntent;
  TrackRef? _resumeReopenTriedRef;
  int? _audioOutputReloadTriedIntent;
  TrackRef? _audioOutputReloadTriedRef;
  int? _awaitingProgressIntent;
  DateTime? _lastPlayCommandAt;
  DateTime? _steadyProgressSince;
  DateTime? _lastSteadyProgress;
  AudioSession? _session;
  // Sample the actual mpv AO once per track, after audio advances.
  bool _androidAudioOutputProbed = false;
  // Repeat-one native seek does not go through the public seek() path. Ignore
  // the previous decoder's last samples until the new <=4s position arrives.
  bool _loopPositionResetPending = false;
  bool _loopStaleSampleLogged = false;
  final Stopwatch _loopResetWatch = Stopwatch();
  int _positionEventSequence = 0;
  final List<Timer> _earlyResumeProbeTimers = [];
  TrackRef? _leased;
  final Set<String> _reloadSources = {};
  Future<String?> Function(Track)? _lyricsLoader;
  final Set<TrackRef> _lyricsWarmupRequested = {};
  Future<File?> Function(Track)? _artworkLoader;
  final Set<TrackRef> _artworkWarmupRequested = {};
  String? _aheadPlan;
  int _aheadGeneration = 0;
  final Set<TrackRef> _aheadDownloads = {};

  // The stall watchdog and the Android media clock have separate purposes.
  final Stopwatch _progressWatch = Stopwatch()..start();
  final MediaNotificationClock _notificationTimeline = MediaNotificationClock();
  final MediaSessionPublishGate _sessionPublishGate = MediaSessionPublishGate();
  Timer? _stallTimer;
  Timer? _notificationClockTimer;
  bool _lastPublishedNotificationClockRunning = false;
  int? _lastWatchdogTickMs;
  int _playIntentGeneration = 0;
  int _watchdogPositionMs = -1;
  int _loadGeneration = 0;
  bool _stalledRecoveryRunning = false;
  bool _openStallLogged = false;
  bool _transitionStallLogged = false;
  int _transitionEpoch = 0;
  int _transitionStartIndex = -1;
  int _navigationEpoch = 0;
  bool _seekPending = false;

  bool get _notificationClockRunning => _notificationTimeline.isAdvancing(
    playRequested: _playRequested,
    nativePlaying: playing,
    opening: _opening || _seekPending,
    finishingTrack: _finishingTrack,
    buffering: buffering,
  );

  /// Non-blocking, opt-in snapshot of the *native media service* in the same
  /// Flutter engine that remains alive in the background. This intentionally
  /// does not claim AudioTrack PCM write/head counters (owned by libmpv).
  void _snapshotNative(String stage) {
    final log = diagnostics;
    if (!Platform.isAndroid || log == null || !log.enabled) return;
    final intent = _playIntentGeneration;
    final load = _loadGeneration;
    final nav = _navigationEpoch;
    final focusEpoch = _focusResumeEpoch;
    unawaited(
      _nativeDiagnosticChannel
          .invokeMapMethod<String, dynamic>('snapshot')
          .timeout(const Duration(seconds: 2))
          .then<void>((data) {
            if (data == null) return;
            log.record(
              'android',
              'snapshot',
              details: {
                'stage': stage,
                'intent': intent,
                'load': load,
                'nav': nav,
                'focus_epoch': focusEpoch,
                ...data,
              },
            );
          })
          .catchError((Object error) {
            log.record(
              'android',
              'snapshot_failed',
              details: {'stage': stage, 'type': error.runtimeType.toString()},
            );
          }),
    );
  }

  void _cancelEarlyResumeProbes() {
    for (final timer in _earlyResumeProbeTimers) {
      timer.cancel();
    }
    _earlyResumeProbeTimers.clear();
  }

  /// Sample ordinary starts for diagnosis, but enable early recovery only for
  /// an existing local/verified-cache output resumed by a fresh Play intent.
  /// Both probes must observe no material media-clock advancement. This timer
  /// remains active when diagnostics are off; logging is strictly opt-in.
  void _armEarlyResumeProbes({
    required TrackRef? ref,
    required int generation,
    required int intent,
    required int navigation,
    required bool reusedLocalOutput,
  }) {
    _cancelEarlyResumeProbes();
    if (!Platform.isAndroid ||
        (!reusedLocalOutput && diagnostics?.enabled != true)) {
      return;
    }
    final baseline = position.inMilliseconds;
    final initialEvents = _positionEventSequence;
    final started = Stopwatch()..start();
    var firstProbeStalled = false;
    for (final seconds in const [2, 3]) {
      final stage = seconds == 2 ? 'early_2s' : 'early_3s';
      _earlyResumeProbeTimers.add(
        Timer(Duration(seconds: seconds), () {
          final currentIntent =
              generation == _loadGeneration &&
              intent == _playIntentGeneration &&
              navigation == _navigationEpoch &&
              currentRef == ref &&
              _playRequested &&
              !_userPaused &&
              !_focusWasLost;
          if (!currentIntent) return;
          final currentMs = position.inMilliseconds;
          final gapMs = _progressWatch.elapsedMilliseconds;
          final elapsedMs = started.elapsedMilliseconds;
          final confirmed = _awaitingProgressIntent != intent;
          final busy =
              _opening ||
              _seekPending ||
              _finishingTrack ||
              _loopPositionResetPending ||
              _navigationInFlight != 0 ||
              _handlingFailure ||
              _stalledRecoveryRunning;
          final stalledSample = isEarlyResumeStalledSample(
            nativePlaying: playing,
            buffering: buffering,
            busy: busy,
            progressConfirmed: confirmed,
            baselinePositionMs: baseline,
            positionMs: currentMs,
            progressGapMs: gapMs,
            minProgressGapMs: seconds == 2 ? 1800 : 2500,
          );
          // If the Dart isolate was frozen, two delayed callbacks are not two
          // independent samples. Fall through to the original 12s watchdog.
          if (seconds == 2) {
            firstProbeStalled = stalledSample && elapsedMs <= 3000;
          }
          diagnostics?.record(
            'playback',
            'early_resume_probe',
            details: {
              'stage': stage,
              'intent': intent,
              'load': generation,
              'elapsed_ms': elapsedMs,
              'baseline_ms': baseline,
              'position_ms': currentMs,
              'delta_ms': max(0, currentMs - baseline),
              'position_events': _positionEventSequence - initialEvents,
              'watchdog_position_ms': max(0, _watchdogPositionMs),
              'progress_gap_ms': gapMs,
              'native_playing': playing,
              'buffering': buffering,
              'mpv_confirmed': confirmed,
              'reused_output': reusedLocalOutput,
              'early_stalled': stalledSample,
              'source': _openedWithProxy
                  ? 'proxy'
                  : (_openedFromCompleteCache ? 'cache' : 'local'),
            },
          );
          if (!confirmed) _snapshotNative(stage);
          if (seconds != 3 || !reusedLocalOutput) return;
          final recoveryIdle = !_handlingFailure && !_stalledRecoveryRunning;
          final eligible = shouldAttemptEarlyAudioReload(
            isAndroid: Platform.isAndroid,
            reusedLocalOutput: reusedLocalOutput && !_openedWithProxy,
            currentIntent: currentIntent,
            firstProbeStalled: firstProbeStalled,
            secondProbeStalled: stalledSample && elapsedMs <= 4500,
            recoveryIdle: recoveryIdle,
            reloadNotTried:
                _audioOutputReloadTriedIntent != intent ||
                _audioOutputReloadTriedRef != ref,
          );
          diagnostics?.record(
            'playback',
            'early_recovery_decision',
            details: {
              'intent': intent,
              'load': generation,
              'elapsed_ms': elapsedMs,
              'position_ms': currentMs,
              'progress_gap_ms': gapMs,
              'early_stalled': eligible,
              'reason': eligible
                  ? 'early_no_progress'
                  : confirmed
                  ? 'progress_confirmed'
                  : !firstProbeStalled
                  ? 'first_probe_not_stalled'
                  : !stalledSample
                  ? 'second_probe_not_stalled'
                  : 'guarded',
            },
          );
          if (!eligible) return;
          _snapshotNative('early_recovery');
          unawaited(
            _reopenUnconfirmedResume(
              ref,
              generation,
              intent,
              navigation,
              fromEarlyProbe: true,
            ),
          );
        }),
      );
    }
  }

  void _checkForStall() {
    if (!_playRequested ||
        _userPaused ||
        _focusWasLost ||
        currentRef == null ||
        _handlingFailure ||
        _stalledRecoveryRunning) {
      return;
    }
    if (_finishingTrack) {
      if (!_transitionStallLogged &&
          _progressWatch.elapsed >= const Duration(seconds: 50)) {
        _transitionStallLogged = true;
        diagnostics?.record('playback', 'transition_stalled');
        unawaited(
          _recoverHungPhase(
            transition: true,
            ref: currentRef,
            intent: _playIntentGeneration,
          ),
        );
      }
      return;
    }
    if (_opening) {
      if (!_openStallLogged &&
          _progressWatch.elapsed >= const Duration(seconds: 50)) {
        _openStallLogged = true;
        diagnostics?.record('playback', 'open_stalled');
        unawaited(
          _recoverHungPhase(
            transition: false,
            ref: currentRef,
            intent: _playIntentGeneration,
          ),
        );
      }
      return;
    }
    if (_progressWatch.elapsed < const Duration(seconds: 45)) return;

    final stuckRef = currentRef;
    final generation = _loadGeneration;
    final intentGeneration = _playIntentGeneration;
    diagnostics?.record(
      'playback',
      'progress_stalled',
      details: {
        'index': snapshot.index,
        'intent': intentGeneration,
        'load': generation,
        'position_ms': position.inMilliseconds,
        'progress_gap_ms': _progressWatch.elapsedMilliseconds,
      },
    );
    _snapshotNative('watchdog_stall');
    // One recovery owner for both the 12s resume check and 45s watchdog.
    // It owns the guards; the watchdog never takes the lock first.
    _awaitingProgressIntent = intentGeneration;
    unawaited(
      _reopenUnconfirmedResume(
        stuckRef,
        generation,
        intentGeneration,
        _navigationEpoch,
        fromWatchdog: true,
      ),
    );
  }

  bool _sameRecovery(TrackRef? ref, int generation, int intentGeneration) =>
      currentRef == ref &&
      _loadGeneration == generation &&
      _playIntentGeneration == intentGeneration &&
      _playRequested &&
      !_userPaused &&
      !_focusWasLost;

  // No second _recoverStall entry: the watchdog and resume verification both
  // enter _reopenUnconfirmedResume. A native output stall is never a reason to
  // call _failed(), whose source-type retry can advance to another song.

  void _cancelResumeProgressTimer() {
    _resumeProgressTimer?.cancel();
    _resumeProgressTimer = null;
  }

  /// Verify *actual* media progress, not only native.play() completion. This
  /// timer may be delayed by Android freeze; stale callbacks always recheck
  /// the focus, track and intent before touching the player.
  void _verifyResumeProgress({
    required TrackRef? ref,
    required int generation,
    required int intent,
    required int navigation,
    bool afterRecovery = false,
    bool reusedLocalOutput = false,
  }) {
    _cancelResumeProgressTimer();
    // Ordinary remote startup gets the regular 45-second watchdog. After a
    // forced same-track reopen, both remote and cached media must be verified.
    if (!Platform.isAndroid ||
        (_openedWithProxy && !afterRecovery) ||
        _awaitingProgressIntent != intent)
      return;
    if (!afterRecovery) {
      _armEarlyResumeProbes(
        ref: ref,
        generation: generation,
        intent: intent,
        navigation: navigation,
        reusedLocalOutput: reusedLocalOutput,
      );
    }
    final timeout = _openedWithProxy
        ? const Duration(seconds: 30)
        : const Duration(seconds: 12);
    diagnostics?.record(
      'playback',
      'resume_probe_armed',
      details: {
        'intent': intent,
        'load': generation,
        'resume_ms': timeout.inMilliseconds,
        'output_state': 'unverified',
        'reused_output': reusedLocalOutput,
      },
    );
    _resumeProgressTimer = Timer(timeout, () {
      _resumeProgressTimer = null;
      diagnostics?.record(
        'playback',
        'resume_probe_fired',
        details: {
          'intent': intent,
          'load': generation,
          'elapsed_ms': _lastPlayCommandAt == null
              ? 0
              : DateTime.now().difference(_lastPlayCommandAt!).inMilliseconds,
          'progress_gap_ms': _progressWatch.elapsedMilliseconds,
          'position_ms': position.inMilliseconds,
          'watchdog_position_ms': max(0, _watchdogPositionMs),
          'position_events': _positionEventSequence,
          'native_playing': playing,
          'buffering': buffering,
          'mpv_confirmed': _awaitingProgressIntent != intent,
        },
      );
      _snapshotNative('resume_timeout');
      unawaited(_reopenUnconfirmedResume(ref, generation, intent, navigation));
    });
  }

  /// The *only* stalled-output recovery executor. Both watchdog and resume
  /// verification enter here. It never skips a song and is fenced by current
  /// track, load, play intent and navigation epochs.
  Future<void> _reopenUnconfirmedResume(
    TrackRef? ref,
    int generation,
    int intent,
    int navigation, {
    bool fromWatchdog = false,
    bool fromEarlyProbe = false,
  }) async {
    bool stillCurrent() =>
        _sameRecovery(ref, generation, intent) &&
        _navigationEpoch == navigation &&
        !_opening &&
        !_finishingTrack &&
        !_nativeEngineBroken;
    if (!mayRecoverUnconfirmedResume(
      stillCurrent: stillCurrent(),
      playRequested: _playRequested,
      userPaused: _userPaused,
      focusLost: _focusWasLost,
      progressConfirmed: _awaitingProgressIntent != intent,
      recoveryRunning: _handlingFailure || _stalledRecoveryRunning,
    )) {
      diagnostics?.record('playback', 'resume_recheck_cancelled');
      return;
    }
    _stalledRecoveryRunning = true;
    _handlingFailure = true;
    _cancelResumeProgressTimer();
    _cancelEarlyResumeProbes();
    _snapshotNative('recovery_started');
    diagnostics?.record(
      'playback',
      'output_recovery_started',
      details: {
        'trigger': fromWatchdog
            ? 'watchdog'
            : fromEarlyProbe
            ? 'early_no_progress'
            : 'resume_check',
        'output_state': 'recovering',
        'intent': intent,
        'load': generation,
        'source': _openedWithProxy
            ? 'proxy'
            : (_openedFromCompleteCache ? 'cache' : 'local'),
      },
    );
    try {
      // If a fresh same-track open has already failed for this intent, stop.
      // Repeated timers must not retry forever or advance the queue.
      final action = nextAudioRecoveryAction(
        isAndroid: Platform.isAndroid,
        sourceIsLocal: !_openedWithProxy,
        audioOutputReloadTried:
            _audioOutputReloadTriedIntent == intent &&
            _audioOutputReloadTriedRef == ref,
        sameTrackReopenTried:
            _resumeReopenTriedIntent == intent && _resumeReopenTriedRef == ref,
      );
      if (action == AudioRecoveryAction.failClosed) {
        diagnostics?.record('playback', 'output_recovery_exhausted');
        error = '音频输出未恢复，请手动重试';
        await pause();
        notifyListeners();
        return;
      }

      // First try rebuilding the mpv AO without changing the current song.
      // This command is experimental, so failure/unsupported builds fall back
      // to the proven same-track reopen. Only local/complete-cache sources
      // qualify: a dead HTTP stream is not necessarily an AO failure.
      if (action == AudioRecoveryAction.reloadAudioOutput) {
        _audioOutputReloadTriedIntent = intent;
        _audioOutputReloadTriedRef = ref;
        diagnostics?.record(
          'playback',
          'audio_output_reload_started',
          details: {
            'intent': intent,
            'load': generation,
            'position_ms': position.inMilliseconds,
          },
        );
        _snapshotNative('ao_reload_before');
        bool accepted = false;
        try {
          accepted = await _runNativeCommand(
            (native) async {
              final platform = native.platform;
              if (platform is! NativePlayer) {
                throw UnsupportedError('mpv AO reload unavailable');
              }
              await platform.command(['ao-reload']);
            },
            generation: generation,
            navigationEpoch: navigation,
            allowed: stillCurrent,
          );
        } catch (e) {
          diagnostics?.record(
            'playback',
            'audio_output_reload_unsupported',
            details: {'type': e.runtimeType.toString()},
          );
        }
        if (accepted && stillCurrent()) {
          diagnostics?.record(
            'playback',
            'audio_output_reload_requested',
            details: {'intent': intent, 'load': generation},
          );
          _snapshotNative('ao_reload_after');
          // Completion of ao-reload is not proof of PCM output. Only an
          // advancing media position can cancel the next verification.
          _verifyResumeProgress(
            ref: ref,
            generation: generation,
            intent: intent,
            navigation: navigation,
            afterRecovery: true,
          );
          return;
        }
        if (!stillCurrent()) return;
      }

      // Only an actual proxy source needs a proxy health check. Do not probe
      // the proxy when a song is opened from a complete cache/local file.
      if (_openedWithProxy) {
        diagnostics?.record('playback', 'recovery_proxy_probe');
        final healthy = await proxy.ping();
        if (!stillCurrent()) return;
        if (!healthy) {
          try {
            await proxy.restart();
            diagnostics?.record('playback', 'recovery_proxy_restarted');
          } catch (e) {
            diagnostics?.record(
              'playback',
              'recovery_proxy_restart_failed',
              details: {'type': e.runtimeType.toString()},
            );
          }
        }
      }

      // One same-song open is the known fallback (switching songs proved this
      // creates a fresh AudioTrack on Xiaomi). Preserve the current position;
      // manual:true prevents source retry from automatically skipping tracks.
      await save();
      if (!stillCurrent() || _awaitingProgressIntent != intent) return;
      _resumeReopenTriedIntent = intent;
      _resumeReopenTriedRef = ref;
      diagnostics?.record(
        'playback',
        'resume_same_track_reopen',
        details: {'intent': intent, 'load': generation},
      );
      _snapshotNative('same_track_reopen');
      await _loadCurrent(autoplay: true, manual: true);
      if (_sameRecovery(ref, _loadGeneration, intent) &&
          navigation == _navigationEpoch &&
          _awaitingProgressIntent == intent) {
        _verifyResumeProgress(
          ref: ref,
          generation: _loadGeneration,
          intent: intent,
          navigation: navigation,
          afterRecovery: true,
        );
      }
    } catch (e) {
      diagnostics?.record(
        'playback',
        'output_recovery_failed',
        details: {'type': e.runtimeType.toString()},
      );
      if (currentRef == ref &&
          _playIntentGeneration == intent &&
          _playRequested &&
          !_userPaused) {
        error = '音频输出恢复失败，请手动重试';
        await pause();
        notifyListeners();
      }
    } finally {
      _handlingFailure = false;
      _stalledRecoveryRunning = false;
      _progressWatch.reset();
      _publish();
    }
  }

  /// Install the app-owned lyrics loader after its stores/settings are ready.
  /// The current track may already have been restored during initialization.
  void setLyricsLoader(Future<String?> Function(Track) loader) {
    _lyricsLoader = loader;
    final track = current;
    if (track != null) _warmLyrics(track);
  }

  /// Warm the same persistent artwork store used by widgets and SystemUI.
  void setArtworkLoader(Future<File?> Function(Track) loader) {
    _artworkLoader = loader;
    final track = current;
    if (track != null) _warmArtwork(track);
  }

  void _warmArtwork(Track track) {
    final loader = _artworkLoader;
    if (loader == null || !_artworkWarmupRequested.add(track.ref)) return;
    unawaited(
      Future<File?>.sync(() => loader(track))
          .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
  }

  void _warmLyrics(Track track) {
    final loader = _lyricsLoader;
    if (loader == null || !_lyricsWarmupRequested.add(track.ref)) return;
    // Lyrics are best-effort background work: a failed lookup must not affect
    // opening or playing the audio, and must not become an unhandled error.
    unawaited(
      Future<String?>.sync(() => loader(track))
          .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
  }

  void invalidateSource(String id) {
    _reloadSources.add(id);
    _lyricsWarmupRequested.removeWhere((ref) => ref.sourceId == id);
    _artworkWarmupRequested.removeWhere((ref) => ref.sourceId == id);
    // Source cancellation is owned by the app's source lifecycle.
    _aheadPlan = null;
    ++_aheadGeneration;
  }

  SylphyAudioHandler? handler;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final List<StreamSubscription<dynamic>> _playerSubscriptions = [];

  // The Android media session needs its own image URI in addition to the
  // Flutter UI's CoverArt widget. Keep the cached file leased while current.
  ArtworkStore? _notificationArtwork;
  Track? _notificationArtworkTrack;
  String? _notificationArtworkKey;
  Uri? _notificationArtUri;
  int _notificationArtworkRequest = 0;
  ({
    String id,
    String title,
    String artist,
    String album,
    int durationMs,
    Uri? artUri,
  })?
  _lastMediaItem;

  void _cancelFocusResume({bool keepEligibility = false}) {
    ++_focusResumeEpoch;
    _focusResumeTimer?.cancel();
    _focusResumeTimer = null;
    if (!keepEligibility) {
      _focusRecovery.cancel();
      _focusHoldTimer?.cancel();
      _focusHoldTimer = null;
    }
  }

  /// Bounded by an active foreground media service, not an unbounded pause.
  /// The timer only *withdraws* permission; it never starts playback.
  void _holdTransientFocusForeground() {
    if (!_focusRecovery.foregroundHeld) return;
    // Repeated focus losses do not extend the bounded CPU wake-lock hold.
    if (_focusHoldTimer != null) return;
    _focusHoldTimer = Timer(_focusHoldLimit, () {
      _focusHoldTimer = null;
      if (!_focusRecovery.foregroundHeld) return;
      diagnostics?.record('audio_focus', 'transient_hold_expired');
      _cancelFocusResume();
      _publish();
    });
    _publish();
  }

  // Serialize native writes so an older fade step cannot overwrite a newer
  // volume, ducking or playback-intent change while setVolume is in flight.
  Future<void> _applyPlayerVolume() => _volumeWriteLock.synchronized(() {
    return player.setVolume(volume * (_ducking ? 0.25 : 1.0) * _playbackGain);
  });

  Future<void> _setPlaybackGain(double value, int generation) async {
    if (generation != _gainGeneration) return;
    _playbackGain = value;
    await _applyPlayerVolume();
  }

  Future<void> _fadePlaybackGain(
    double target,
    Duration duration,
    int generation,
  ) async {
    final start = _playbackGain;
    final steps = max(
      1,
      (duration.inMilliseconds / _fadeStep.inMilliseconds).ceil(),
    );
    for (var i = 1; i <= steps; i++) {
      if (generation != _gainGeneration) return;
      final t = i / steps;
      // Smoothstep has zero slope at both ends, unlike a hard volume cut.
      final eased = t * t * (3 - 2 * t);
      _playbackGain = start + (target - start) * eased;
      await _applyPlayerVolume();
      if (i < steps) await Future<void>.delayed(_fadeStep);
    }
  }

  Future<void> _abandonAudioFocus() async {
    if (_session == null) return;
    try {
      await _session!.setActive(false);
    } catch (_) {
      // Cleanup must not fail if Android has already reclaimed the session.
      diagnostics?.record('audio_focus', 'release_failed');
    }
  }

  void _onAudioInterruption(AudioInterruptionEvent event) {
    diagnostics?.record(
      'audio_focus',
      'interruption',
      details: {
        'state': event.begin ? 'begin' : 'end',
        'type': event.type.name,
        'intent': _playIntentGeneration,
        'focus_epoch': _focusResumeEpoch,
        'playing': _playRequested,
      },
    );
    _snapshotNative(event.begin ? 'focus_loss' : 'focus_gain');
    if (event.begin) {
      if (event.type == AudioInterruptionType.duck) {
        // Duck is a volume decision, not a newer pause/play request. Do not
        // invalidate an already scheduled transient-focus recovery.
        _ducking = true;
        unawaited(_applyPlayerVolume());
        return;
      }
      ++_focusResumeEpoch; // Retire any pre-loss async native play.
      _focusResumeTimer?.cancel();
      _focusResumeTimer = null;
      if (_ducking) {
        _ducking = false;
        unawaited(_applyPlayerVolume());
      }
      final wasRequested = _playRequested;
      if (event.type == AudioInterruptionType.pause) {
        // Repeated transient losses must retain the original resume right.
        // Arm the FGS hold BEFORE pause(system:true) publishes playing:false.
        _focusRecovery.transientLoss(
          wasPlayRequested: wasRequested,
          track: currentRef,
        );
        if (_focusRecovery.foregroundHeld) {
          diagnostics?.record('audio_focus', 'transient_hold_started');
          _holdTransientFocusForeground();
        }
      } else {
        // An unknown interruption represents permanent focus loss. No resume.
        _focusRecovery.permanentLoss();
        _cancelFocusResume();
      }
      if (wasRequested) {
        unawaited(pause(system: true));
      } else {
        // E.g. permanent loss after we are already paused for a transient
        // loss: publish the revoked foreground hold immediately.
        _publish();
      }
      return;
    }
    if (event.type == AudioInterruptionType.duck) {
      _ducking = false;
      unawaited(_applyPlayerVolume());
      return;
    }
    final resumeRef = event.type == AudioInterruptionType.pause
        ? _focusRecovery.regained()
        : null;
    if (event.type != AudioInterruptionType.pause) {
      _focusRecovery.focusGranted();
    }
    // Duplicate GAIN must not revoke a previous pending resume timer.
    if (resumeRef == null || _userPaused) return;
    ++_focusResumeEpoch;
    final focusEpoch = _focusResumeEpoch;
    final intentGeneration = _playIntentGeneration;
    final loadGeneration = _loadGeneration;
    final gainTime = DateTime.now();
    _focusResumeTimer?.cancel();
    _focusResumeTimer = Timer(_focusResumeDelay, () {
      _focusResumeTimer = null;
      if (focusEpoch != _focusResumeEpoch ||
          _focusWasLost ||
          !_focusRecovery.foregroundHeld ||
          _userPaused ||
          _playRequested ||
          currentRef != resumeRef ||
          _playIntentGeneration != intentGeneration ||
          _loadGeneration != loadGeneration ||
          DateTime.now().difference(gainTime) > _focusResumeMaxAge) {
        _cancelFocusResume();
        _publish();
        return;
      }
      // Keep the FGS through pause -> play -> first real progress. Dropping it
      // at GAIN would recreate the background FGS denial we are fixing.
      _cancelFocusResume(keepEligibility: true);
      diagnostics?.record('audio_focus', 'resume_after_stable_gain');
      unawaited(play(automaticFocusResume: true));
    });
  }

  // Prefer Android AudioTrack with OpenSL ES
  // fallback. Do not change network caching, focus or the output buffer here.
  Future<void> _configureAndroidAudioOutput() async {
    if (!Platform.isAndroid) return;
    final native = player.platform;
    if (native is! NativePlayer) {
      diagnostics?.record('playback', 'audio_output_native_unavailable');
      return;
    }
    try {
      // media_kit may ignore mpv error codes: this records only the request.
      await native.setProperty('ao', 'audiotrack,opensles,');
      diagnostics?.record('playback', 'audio_output_override_requested');
    } catch (_) {
      // Keep the package's default output backend if the override fails.
      diagnostics?.record('playback', 'audio_output_override_failed');
    }
  }

  Future<void> _probeAndroidAudioOutput() async {
    if (!Platform.isAndroid || _androidAudioOutputProbed) return;
    _androidAudioOutputProbed = true;
    final native = player.platform;
    if (native is! NativePlayer) return;
    try {
      // Unlike the requested `ao`, `current-ao` reports the actual driver.
      final actual = await native.getProperty('current-ao');
      const known = {'audiotrack', 'aaudio', 'opensles', 'null'};
      final driver = known.contains(actual)
          ? actual
          : (actual.isEmpty ? 'unavailable' : 'other');
      diagnostics?.record(
        'playback',
        'audio_output_selected',
        details: {'type': driver},
      );
    } catch (_) {
      diagnostics?.record('playback', 'audio_output_probe_failed');
    }
  }

  void _registerPlayerSubscription(StreamSubscription<dynamic> subscription) {
    _playerSubscriptions.add(subscription);
    _subscriptions.add(subscription);
  }

  void _attachPlayerListeners() {
    _registerPlayerSubscription(
      player.stream.playing.listen((v) {
        playing = v;
        diagnostics?.record(
          'playback',
          'playing_changed',
          details: {
            'playing': v,
            'intent': _playIntentGeneration,
            'load': _loadGeneration,
            'buffering': buffering,
          },
        );
        cache.updatePlaybackPriority(active: v, buffering: buffering);
        notifyListeners();
        _publish();
      }),
    );
    _registerPlayerSubscription(
      player.stream.buffering.listen((v) {
        if (v && !buffering) _notificationTimeline.reset();
        buffering = v;
        diagnostics?.record(
          'playback',
          'buffering_changed',
          details: {'buffering': v},
        );
        // A temporary stall must not discard valid ahead-track preview data.
        cache.updatePlaybackPriority(active: playing, buffering: v);
        notifyListeners();
        _publish();
      }),
    );
    _registerPlayerSubscription(
      player.stream.position.listen((v) {
        final nextMs = v.inMilliseconds;
        ++_positionEventSequence;
        if (_loopPositionResetPending) {
          // media_kit may deliver one last EOF-position sample after seek(0).
          // That sample must not establish a fake high watchdog baseline.
          if (nextMs > 4000 &&
              _loopResetWatch.elapsed < const Duration(seconds: 5)) {
            if (!_loopStaleSampleLogged) {
              _loopStaleSampleLogged = true;
              diagnostics?.record(
                'playback',
                'loop_old_position_ignored',
                details: {
                  'position_ms': nextMs,
                  'duration_ms': max(0, duration.inMilliseconds),
                  'loop_epoch': _transitionEpoch,
                },
              );
            }
            return;
          }
          _loopPositionResetPending = false;
          _loopResetWatch.stop();
          _watchdogPositionMs = nextMs;
          _progressWatch.reset();
          diagnostics?.record(
            'playback',
            'loop_first_position',
            details: {
              'position_ms': nextMs,
              'loop_epoch': _transitionEpoch,
              'load': _loadGeneration,
              'stage': nextMs > 4000 ? 'fallback' : 'fresh',
            },
          );
        }
        if (Platform.isAndroid &&
            playing &&
            !_androidAudioOutputProbed &&
            nextMs >= 500) {
          unawaited(_probeAndroidAudioOutput());
        }
        // Each mpv sample updates the evidence clock. MediaSession itself is
        // published only on state changes or meaningful anchor corrections.
        _notificationTimeline.observe(v, nativePlaying: playing);
        final previousProgressMs = _watchdogPositionMs;
        if (nextMs > previousProgressMs + 400) {
          _watchdogPositionMs = nextMs;
          _progressWatch.reset();
          if (_focusRecovery.foregroundHeld &&
              _playRequested &&
              playing &&
              !buffering &&
              previousProgressMs >= 0 &&
              nextMs - previousProgressMs <= 4000) {
            _focusRecovery.progressConfirmed();
            _focusHoldTimer?.cancel();
            _focusHoldTimer = null;
            diagnostics?.record('audio_focus', 'transient_hold_released');
            _publish();
          }
          if (_playRequested &&
              playing &&
              !buffering &&
              previousProgressMs >= 0 &&
              nextMs - previousProgressMs <= 4000 &&
              _awaitingProgressIntent == _playIntentGeneration) {
            _awaitingProgressIntent = null;
            _cancelResumeProgressTimer();
            final startedAt = _lastPlayCommandAt;
            diagnostics?.record(
              'playback',
              'progress_resumed',
              details: {
                'delay_ms': startedAt == null
                    ? -1
                    : DateTime.now().difference(startedAt).inMilliseconds,
                'intent': _playIntentGeneration,
                'load': _loadGeneration,
                'position_ms': nextMs,
                'source': _openedWithProxy
                    ? 'proxy'
                    : (_openedFromCompleteCache ? 'cache' : 'local'),
                'output_state': 'advancing',
              },
            );
            _snapshotNative('progress_resumed');
          }
          if (_playRequested &&
              playing &&
              !buffering &&
              previousProgressMs >= 0 &&
              nextMs - previousProgressMs <= 4000) {
            final now = DateTime.now();
            if (_lastSteadyProgress == null ||
                now.difference(_lastSteadyProgress!) >
                    const Duration(seconds: 5)) {
              _steadyProgressSince = now;
            }
            _lastSteadyProgress = now;
            if (_reconnects > 0 &&
                _recoveryRef == currentRef &&
                _steadyProgressSince != null &&
                now.difference(_steadyProgressSince!) >=
                    const Duration(seconds: 20)) {
              _reconnects = 0;
              diagnostics?.record('playback', 'reconnect_budget_refreshed');
            }
          }
        }
        final recovered =
            error != null && playing && !buffering && v > position;
        if (recovered) error = null;
        position = v;
        if (v >= const Duration(seconds: 5)) failures = 0;
        if (recovered) {
          notifyListeners();
        } else {
          notifyPositionChanged();
        }
        _publish();
        final now = DateTime.now().millisecondsSinceEpoch;
        if (!_opening && now - _lastSaved > 5000) {
          _lastSaved = now;
          unawaited(save());
        }
      }),
    );
    _registerPlayerSubscription(
      player.stream.duration.listen((v) {
        duration = v;
        notifyListeners();
        _publish();
      }),
    );
    _registerPlayerSubscription(
      player.stream.completed.listen((done) {
        if (done &&
            !_opening &&
            _navigationInFlight == 0 &&
            !_finishingTrack &&
            !_stalledRecoveryRunning) {
          if (_pendingEndErrorLoad == _loadGeneration &&
              _pendingEndErrorTimer != null) {
            _cancelPendingEndError();
            diagnostics?.record('playback', 'end_error_ignored');
          }
          emitListeningBoundary(currentRef, ListeningBoundaryKind.completed);
          diagnostics?.record(
            'playback',
            'track_completed',
            details: {
              'index': snapshot.index,
              'position_ms': max(0, position.inMilliseconds),
              'duration_ms': max(0, duration.inMilliseconds),
              'watchdog_position_ms': max(0, _watchdogPositionMs),
              'load': _loadGeneration,
              'loop_epoch': _transitionEpoch,
            },
          );
          _cancelEarlyResumeProbes();
          _finishingTrack = true;
          final transitionEpoch = ++_transitionEpoch;
          _transitionStartIndex = snapshot.index;
          _notificationTimeline.reset();
          _transitionStallLogged = false;
          _progressWatch.reset();
          _publish();
          unawaited(
            _finished().whenComplete(() {
              if (transitionEpoch != _transitionEpoch) return;
              _finishingTrack = false;
              _publish();
            }),
          );
        }
      }),
    );
    _registerPlayerSubscription(
      player.stream.error.listen((e) {
        // On this Android/libmpv build, the error stream can emit shortly
        // before a genuine EOF completion. Do not publish a false loading
        // error or start a reconnect while repeat-one is seeking to zero.
        final positionMs = position.inMilliseconds;
        final durationMs = duration.inMilliseconds;
        final nearEnd =
            !_opening &&
            _playRequested &&
            durationMs > 0 &&
            positionMs >= durationMs - 2500;
        if (nearEnd) {
          final load = _loadGeneration;
          final nav = _navigationEpoch;
          final intent = _playIntentGeneration;
          final transition = _transitionEpoch;
          _cancelPendingEndError();
          _pendingEndErrorLoad = load;
          diagnostics?.record(
            'playback',
            'end_error_deferred',
            details: {'load': load, 'position_ms': positionMs},
          );
          _pendingEndErrorTimer = Timer(const Duration(milliseconds: 750), () {
            _pendingEndErrorTimer = null;
            _pendingEndErrorLoad = null;
            if (load != _loadGeneration ||
                nav != _navigationEpoch ||
                intent != _playIntentGeneration ||
                transition != _transitionEpoch ||
                _opening ||
                _finishingTrack) {
              diagnostics?.record('playback', 'end_error_superseded');
              return;
            }
            _reportPlayerError(e);
          });
          return;
        }
        _reportPlayerError(e);
      }),
    );
  }

  void _cancelPendingEndError() {
    _pendingEndErrorTimer?.cancel();
    _pendingEndErrorTimer = null;
    _pendingEndErrorLoad = null;
  }

  void _reportPlayerError(String reason) {
    diagnostics?.record(
      'playback',
      'player_error',
      details: {
        'load': _loadGeneration,
        'position_ms': position.inMilliseconds,
      },
    );
    error = reason;
    notifyListeners();
    if (!_opening && !_handlingFailure) {
      _handlingFailure = true;
      unawaited(_failed(reason).whenComplete(() => _handlingFailure = false));
    }
  }

  // Called under _nativeCommands. Future.timeout cannot cancel native open.
  Future<void> _replaceNativePlayer() async {
    _nativeEngineBroken = true;
    ++_gainGeneration; // Cancel any fade still targeting the retired player.
    for (final subscription in _playerSubscriptions.toList()) {
      _subscriptions.remove(subscription);
      await subscription.cancel().timeout(const Duration(seconds: 3));
    }
    _playerSubscriptions.clear();
    // Never create a second engine unless the old one is fully disposed.
    await player.dispose().timeout(const Duration(seconds: 8));
    player = Player();
    await player.setRate(speed);
    await _applyPlayerVolume();
    await _configureAndroidAudioOutput();
    await _configureGaplessAudio();
    await _setMpvOption('replaygain', replayGain);
    await _setMpvOption('audio-pitch-correction', 'yes');
    await _setMpvOption('sub-auto', 'no');
    playing = false;
    buffering = false;
    _androidAudioOutputProbed = false;
    _notificationTimeline.reset();
    _attachPlayerListeners();
    _nativeEngineBroken = false;
    diagnostics?.record('playback', 'native_player_replaced');
  }

  void _recordNativeQueueWait(Duration elapsed) {
    if (elapsed >= const Duration(seconds: 2)) {
      diagnostics?.record(
        'playback',
        'native_queue_delayed',
        details: {'gap_ms': elapsed.inMilliseconds},
      );
    }
  }

  void _failUnresponsiveNativeQueue() {
    _nativeEngineBroken = true;
    _playRequested = false;
    _userPaused = true;
    _opening = false;
    _finishingTrack = false;
    error = '原生播放器命令队列长时间无响应，请重新启动应用';
    diagnostics?.record('playback', 'native_queue_timeout');
    notifyListeners();
    _publish();
  }

  Future<void> _openNative(
    Media media, {
    required bool play,
    required int generation,
    required int resumeMs,
  }) async {
    await _nativeCommands.run(
      () async {
        if (_nativeEngineBroken) {
          throw StateError('原生播放器无法安全恢复，请重新启动应用');
        }
        try {
          if (player.state.playlist.medias.isNotEmpty) {
            await player.stop().timeout(const Duration(seconds: 12));
            await Future<void>.delayed(const Duration(milliseconds: 300));
            if (generation != _loadGeneration) return;
          }
          final intent = _playIntentGeneration;
          final startPlaying = play && _playRequested && !_focusWasLost;
          await player
              .open(media, play: startPlaying)
              .timeout(const Duration(seconds: 25));
          if (generation != _loadGeneration) return;
          if (resumeMs > 0) {
            await player
                .seek(Duration(milliseconds: resumeMs))
                .timeout(const Duration(seconds: 12));
          }
          // media_kit 1.2.6 can pass a one-byte Bool to libmpv's
          // four-byte MPV_FORMAT_FLAG (upstream issue #1482).
          // Verify the actual engine state, not the optimistic Dart state.
          // The string setter avoids that FFI flag conversion.
          final native = player.platform;
          bool mayStart() =>
              startPlaying &&
              generation == _loadGeneration &&
              intent == _playIntentGeneration &&
              _playRequested &&
              !_userPaused &&
              !_focusWasLost;
          if (native is NativePlayer && mayStart()) {
            try {
              final paused = await native.getProperty('pause');
              diagnostics?.record(
                'playback',
                'native_open_pause_readback',
                details: {
                  'load': generation,
                  'paused': paused == 'yes',
                  'known': paused == 'yes' || paused == 'no',
                },
              );
              if (paused == 'yes' && mayStart()) {
                await native.setProperty('pause', 'no');
                final actual = await native.getProperty('pause');
                diagnostics?.record(
                  'playback',
                  'native_open_unpause_readback',
                  details: {
                    'load': generation,
                    'unpaused': actual == 'no',
                  },
                );
              }
            } catch (e) {
              diagnostics?.record(
                'playback',
                'native_open_pause_readback_failed',
                details: {'type': e.runtimeType.toString()},
              );
            }
          }
          if (generation != _loadGeneration) return;
          if (!_playRequested || _focusWasLost) {
            await player.pause().timeout(const Duration(seconds: 12));
          }
        } on TimeoutException {
          diagnostics?.record('playback', 'native_open_or_restore_timeout');
          await _replaceNativePlayer();
          throw TimeoutException('原生播放器打开或恢复超时');
        }
      },
      isCurrent: () => generation == _loadGeneration,
      maxQueueWait: const Duration(seconds: 45),
      onQueueEntered: _recordNativeQueueWait,
    );
  }

  /// Commands queued while an old open/replacement is running cannot touch a
  /// retired player. The validity predicate is rechecked after lock acquisition.
  Future<bool> _runNativeCommand(
    Future<void> Function(Player) command, {
    int? generation,
    int? navigationEpoch,
    bool Function()? allowed,
  }) async {
    try {
      return await _nativeCommands.run(
        () async {
          try {
            await command(player).timeout(const Duration(seconds: 12));
          } on TimeoutException {
            diagnostics?.record('playback', 'native_command_timeout');
            await _replaceNativePlayer();
            throw TimeoutException('原生播放器操作超时');
          }
        },
        isCurrent: () =>
            !_nativeEngineBroken &&
            (generation == null || generation == _loadGeneration) &&
            (navigationEpoch == null || navigationEpoch == _navigationEpoch) &&
            (allowed == null || allowed()),
        maxQueueWait: const Duration(seconds: 45),
        onQueueEntered: _recordNativeQueueWait,
      );
    } on NativeCommandQueueTimeout {
      // An obsolete queued command must not poison a newer play/skip session.
      if (!_nativeEngineBroken &&
          (generation == null || generation == _loadGeneration) &&
          (navigationEpoch == null || navigationEpoch == _navigationEpoch) &&
          (allowed == null || allowed())) {
        // Do not race a still-running operation with a new native engine.
        _failUnresponsiveNativeQueue();
      }
      return false;
    }
  }

  // Fallback for blocked pre-open preparation or track transition.
  Future<void> _recoverHungPhase({
    required bool transition,
    required TrackRef? ref,
    required int intent,
  }) async {
    if (_stalledRecoveryRunning) return;
    _stalledRecoveryRunning = true;
    _handlingFailure = true;
    final generation = ++_loadGeneration;
    ++_navigationEpoch;
    ++_transitionEpoch;
    final finishedAt = _transitionStartIndex;
    final oldEngine = player;
    try {
      await _nativeCommands.run(
        () async {
          if (identical(player, oldEngine) && !_nativeEngineBroken) {
            await _replaceNativePlayer();
          }
        },
        isCurrent: () =>
            _loadGeneration == generation &&
            _playIntentGeneration == intent &&
            currentRef == ref &&
            _playRequested &&
            !_userPaused,
        maxQueueWait: const Duration(seconds: 45),
        onQueueEntered: _recordNativeQueueWait,
      );
      if (currentRef != ref ||
          _loadGeneration != generation ||
          _playIntentGeneration != intent ||
          !_playRequested ||
          _userPaused) {
        return;
      }
      _opening = false;
      _finishingTrack = false;
      _publish();
      if (transition &&
          snapshot.index == finishedAt &&
          snapshot.repeat != RepeatKind.one &&
          _nextIndex() != null) {
        await next(manual: false);
      } else {
        await _failed(transition ? '切歌流程超时' : '歌曲加载流程超时');
      }
    } catch (e) {
      if (e is NativeCommandQueueTimeout &&
          _loadGeneration == generation &&
          _playIntentGeneration == intent &&
          currentRef == ref &&
          _playRequested &&
          !_userPaused) {
        _failUnresponsiveNativeQueue();
      }
      diagnostics?.record('playback', 'native_recovery_failed');
      if (currentRef == ref &&
          _playIntentGeneration == intent &&
          _playRequested) {
        error = '播放器未能安全恢复，请重新启动应用';
        _playRequested = false;
        _userPaused = true;
        _opening = false;
        _finishingTrack = false;
        notifyListeners();
        _publish();
      }
    } finally {
      if (_loadGeneration == generation) {
        _opening = false;
        _finishingTrack = false;
        _publish();
      }
      _stalledRecoveryRunning = false;
      _handlingFailure = false;
      _progressWatch.reset();
    }
  }

  Future<void> initialize() async {
    snapshot = await db.queue();
    speed = double.tryParse(await db.setting('speed') ?? '1') ?? 1;
    volume = double.tryParse(await db.setting('volume') ?? '100') ?? 100;
    await player.setRate(speed);
    await _applyPlayerVolume();
    await _configureAndroidAudioOutput();
    await _configureGaplessAudio();
    final savedGain = await db.setting('replaygain');
    replayGain = const ['no', 'track', 'album'].contains(savedGain)
        ? savedGain!
        : 'no';
    await _setMpvOption('replaygain', replayGain);
    await _setMpvOption('audio-pitch-correction', 'yes');
    // Lyrics are resolved by SylphyApp, not mpv's external subtitle loader.
    // Autoloading a sidecar LRC can emit a fatal stream error on Windows
    // extended-length paths even though the audio itself is playable.
    await _setMpvOption('sub-auto', 'no');
    _attachPlayerListeners();
    _stallTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final previous = _lastWatchdogTickMs;
      _lastWatchdogTickMs = now;
      if (previous != null && now - previous > 15000) {
        // A delayed Dart timer alone does not prove the process was killed.
        diagnostics?.record(
          'playback',
          'dart_timer_delayed',
          details: {'gap_ms': now - previous},
        );
      }
      _checkForStall();
    });
    // If mpv stops emitting position samples, freeze the extrapolated Android
    // clock at the last known position. Never post notifications on a timer.
    if (Platform.isAndroid) {
      _notificationClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (handler != null &&
            _notificationClockRunning !=
                _lastPublishedNotificationClockRunning) {
          _publish();
        }
      });
    }
    await _prepareCurrent(); // Restore metadata only, never autoplay after process restart.
    if (Platform.isAndroid) {
      _session = await AudioSession.instance;
      await _session!.configure(
        (const AudioSessionConfiguration.music()).copyWith(
          // Prevent opaque system ducking from leaving the media output
          // permanently quiet; interruptions now have one Dart owner.
          androidWillPauseWhenDucked: true,
        ),
      );
      _subscriptions.add(
        _session!.interruptionEventStream.listen(_onAudioInterruption),
      );
      _subscriptions.add(
        _session!.becomingNoisyEventStream.listen((_) {
          _cancelFocusResume();
          // A disconnected headset is not a transient interruption to resume.
          unawaited(pause(system: true));
        }),
      );
    }
  }

  /// A new Android source must not inherit an output device left unusable by
  /// the OEM. The option is set before opening any media on both engine paths.
  /// Unlike an accepted setter Future, the readback reports the actual option.
  Future<void> _configureGaplessAudio() async {
    if (!Platform.isAndroid) {
      await _setMpvOption('gapless-audio', 'weak');
      return;
    }
    final native = player.platform;
    if (native is! NativePlayer) return;
    try {
      await native.setProperty('options/gapless-audio', 'no');
      final selected = await native.getProperty('options/gapless-audio');
      diagnostics?.record(
        'playback',
        selected == 'no'
            ? 'android_gapless_disabled_confirmed'
            : 'android_gapless_setting_unconfirmed',
      );
    } catch (e) {
      diagnostics?.record(
        'playback',
        'android_gapless_setting_failed',
        details: {'type': e.runtimeType.toString()},
      );
    }
  }

  Future<void> _setMpvOption(String key, String value) async {
    final native = player.platform;
    if (native is NativePlayer) {
      try {
        await native.setProperty('options/$key', value);
      } catch (_) {
        // Some libmpv builds expose this option only at initialization time.
      }
    }
  }

  Future<void> setReplayGain(String mode) async {
    if (!const ['no', 'track', 'album'].contains(mode)) return;
    await _setMpvOption('replaygain', mode);
    await db.setSetting('replaygain', mode);
    replayGain = mode;
    notifyListeners();
  }

  Future<void> attachHandler() async {
    if (!Platform.isAndroid) return;
    diagnostics?.record('android', 'media_service_initializing');
    handler = await AudioService.init(
      builder: () => SylphyAudioHandler(this),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'music.sylphy.playback',
        androidNotificationChannelName: 'Sylphy Music',
        androidNotificationIcon: 'drawable/ic_stat_sylphy',
        // A long manual pause is not an active media foreground session.
        // Transient focus continuity is carried by the projected playing flag.
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: true,
        // Avoid sending large artwork bitmaps across the MediaSession binder.
        artDownscaleWidth: 256,
        artDownscaleHeight: 256,
      ),
    );
    diagnostics?.record('android', 'media_service_ready');
    _publish();
  }

  /// Connect the same authenticated, on-disk artwork cache used by the UI.
  /// Network artwork URLs are intentionally not exposed to Android SystemUI.
  void attachNotificationArtwork(ArtworkStore artwork) {
    if (_notificationArtwork != null) {
      throw StateError('媒体通知封面已经初始化');
    }
    _notificationArtwork = artwork;
    artwork.assets.addListener(_onNotificationArtworkChanged);
    _publish();
  }

  void _onNotificationArtworkChanged() {
    final store = _notificationArtwork;
    final track = current;
    final change = store?.assets.lastChange;
    if (store == null ||
        track == null ||
        change == null ||
        change.sourceId != track.ref.sourceId ||
        change.key != store.key(track)) {
      return;
    }
    _requestNotificationArtwork(track);
  }

  void _syncNotificationArtwork(Track? track) {
    final key = track == null
        ? null
        : '${track.ref.key}/${track.artworkVersion}';
    if (_notificationArtworkKey == key) return;

    final previous = _notificationArtworkTrack;
    if (previous != null) _notificationArtwork?.release(previous);
    _notificationArtworkTrack = track;
    _notificationArtworkKey = key;
    _notificationArtUri = null;
    // Invalidate outstanding loads from the previous song.
    ++_notificationArtworkRequest;

    if (track != null && _notificationArtwork != null) {
      _notificationArtwork!.retain(track);
      _requestNotificationArtwork(track);
    }
  }

  void _requestNotificationArtwork(Track track) {
    final store = _notificationArtwork;
    if (store == null) return;
    final request = ++_notificationArtworkRequest;
    unawaited(_loadNotificationArtwork(store, track, request));
  }

  Future<void> _loadNotificationArtwork(
    ArtworkStore store,
    Track track,
    int request,
  ) async {
    try {
      final file = await store.load(track);
      if (request != _notificationArtworkRequest) return;
      final uri = file != null && await file.exists()
          ? await _mediaSessionArtUri(file, track)
          : null;
      if (request != _notificationArtworkRequest) return;
      if (_notificationArtUri != uri) {
        _notificationArtUri = uri;
        _publish();
      }
    } catch (_) {
      // Missing/unavailable artwork must never interrupt audio playback.
    }
  }

  /// SystemUI and Android Auto read the art URI in their own process. Copy
  /// only this already-cached cover to a narrowly scoped FileProvider cache.
  /// Never expose source credentials or an arbitrary library directory.
  Future<Uri> _mediaSessionArtUri(File source, Track track) async {
    if (!Platform.isAndroid) return source.uri;
    final cacheDirectory = Directory(
      p.join((await getTemporaryDirectory()).path, 'media_session_covers'),
    );
    await cacheDirectory.create(recursive: true);
    final name =
        '${sha256.convert(utf8.encode('${track.ref.key}/${track.artworkVersion}'))}.image';
    final target = File(p.join(cacheDirectory.path, name));
    final original = await source.stat();
    if (!await target.exists() ||
        (await target.stat()).modified.isBefore(original.modified) ||
        (await target.stat()).size != original.size) {
      await source.copy(target.path);
    }
    return Uri(
      scheme: 'content',
      host: '${(await PackageInfo.fromPlatform()).packageName}.mediaartwork',
      pathSegments: ['media_artwork', name],
    );
  }

  void _detachNotificationArtwork() {
    ++_notificationArtworkRequest;
    final store = _notificationArtwork;
    if (store != null) {
      store.assets.removeListener(_onNotificationArtworkChanged);
      final retained = _notificationArtworkTrack;
      if (retained != null) store.release(retained);
    }
    _notificationArtwork = null;
    _notificationArtworkTrack = null;
    _notificationArtworkKey = null;
  }

  TrackRef? get currentRef =>
      snapshot.tracks.isEmpty ||
          snapshot.index < 0 ||
          snapshot.index >= snapshot.tracks.length
      ? null
      : TrackRef.parse(snapshot.tracks[snapshot.index]);
  Future<void> _prepareCurrent() async {
    final ref = currentRef;
    current = ref == null ? null : await db.track(ref);
    if (current != null) {
      _warmLyrics(current!);
      _warmArtwork(current!);
    }
    position = Duration(milliseconds: snapshot.positionMs);
    notifyListeners();
    _publish();
  }

  /// Open the restored track and fill the existing two-track look-ahead while
  /// remaining paused. A cold launch must not request audio focus or play.
  Future<void> prepareRestoredQueue() async {
    if (currentRef == null || current == null) return;
    await _loadCurrent(autoplay: false);
    if (error == null) {
      _scheduleAhead(allowPaused: true);
    }
  }

  Future<void> setQueue(
    List<TrackRef> tracks, {
    int start = 0,
    bool autoplay = true,
  }) async {
    if (tracks.isEmpty) return;
    emitListeningBoundary(currentRef, ListeningBoundaryKind.replaced);
    _cancelFocusResume();
    if (autoplay) _userPaused = false;
    final navigationEpoch = ++_navigationEpoch;
    ++_loadGeneration; // Invalidate an older, still resolving load immediately.
    final previousRef = currentRef;
    if (previousRef != null) {
      await cache.cancel(previousRef, automaticOnly: true);
    }
    if (navigationEpoch != _navigationEpoch) return;
    final safe = start.clamp(0, tracks.length - 1);
    final order = List.generate(tracks.length, (i) => i);
    if (snapshot.shuffle) {
      order.remove(safe);
      order.shuffle(Random());
      order.insert(0, safe);
    }
    snapshot = QueueSnapshot(
      tracks: tracks.map((e) => e.key).toList(),
      index: safe,
      order: order,
      shuffle: snapshot.shuffle,
      repeat: snapshot.repeat,
    );
    position = Duration.zero;
    duration = Duration.zero;
    _cancelAhead();
    cache.beginQueueSession();
    failures = 0;
    await save();
    if (navigationEpoch != _navigationEpoch) return;
    await _loadCurrent(autoplay: autoplay, manual: true);
  }

  Future<void> _loadCurrent({
    bool autoplay = true,
    bool manual = false,
    int? resumePositionMs,
  }) async {
    if (_nativeEngineBroken) {
      error = '播放器无法安全恢复，请重新启动应用';
      _playRequested = false;
      _userPaused = true;
      notifyListeners();
      _publish();
      return;
    }
    _cancelPendingEndError();
    diagnostics?.record(
      'playback',
      'load_started',
      details: {
        'index': snapshot.index,
        'queue_size': snapshot.tracks.length,
        'autoplay': autoplay,
        'manual': manual,
        'intent': _playIntentGeneration,
        'nav': _navigationEpoch,
      },
    );
    _cancelResumeProgressTimer();
    _cancelEarlyResumeProbes();
    _loopPositionResetPending = false;
    _opening = true;
    _playRequested = autoplay;
    if (!autoplay) _pausedAt = DateTime.now();
    _proxyTicketIssuedAt = null;
    _openedWithProxy = false;
    _openedFromCompleteCache = false;
    _androidAudioOutputProbed = false;
    _seekPending = false;
    final generation = ++_loadGeneration;
    _notificationTimeline.reset();
    _steadyProgressSince = null;
    _lastSteadyProgress = null;
    _watchdogPositionMs = -1;
    _openStallLogged = false;
    _progressWatch.reset();
    final resumeMs = resumePositionMs ?? snapshot.positionMs;
    diagnostics?.record(
      'playback',
      'load_context',
      details: {
        'intent': _playIntentGeneration,
        'load': generation,
        'nav': _navigationEpoch,
        'resume_ms': resumeMs,
      },
    );
    error = null;
    try {
      if (_leased != null) {
        cache.release(_leased!);
        _leased = null;
      }
      final ref = currentRef;
      if (ref == null) return;
      position = Duration(milliseconds: snapshot.positionMs);
      duration = Duration.zero;
      final loadedTrack = await db.track(ref);
      if (generation != _loadGeneration) return;
      if (loadedTrack == null) throw StateError('歌曲索引不存在');
      if (loadedTrack.missing) {
        final available = await cache.contains(ref);
        if (generation != _loadGeneration) return;
        if (!available) {
          throw StateError('服务器歌曲已消失，且本机没有完整缓存');
        }
      }
      current = loadedTrack;
      final source = await db.source(ref.sourceId);
      if (generation != _loadGeneration) return;
      if (source == null) throw StateError('来源已删除');
      if (!source.enabled) throw StateError('来源已停用');
      _warmLyrics(current!);
      _warmArtwork(current!);
      diagnostics?.record(
        'playback',
        'source_resolved',
        details: {'source_kind': source.kind.name},
      );
      // Start/retain the media playback foreground service *before* opening
      // the next URL or requesting audio focus in the background.
      _publish();
      if (autoplay && _playRequested && _session != null) {
        final focusEpoch = _focusResumeEpoch;
        final focusIntent = _playIntentGeneration;
        final focusGranted = await _session!.setActive(true);
        diagnostics?.record(
          'audio_focus',
          'load_focus_result',
          details: {'load': generation, 'granted': focusGranted},
        );
        if (generation != _loadGeneration) return;
        if (!focusGranted) {
          // Focus denial is not a broken media source. Do not skip tracks.
          _playRequested = false;
          error = '系统暂时未授予音频焦点';
          notifyListeners();
          _publish();
          return;
        }
        // An explicit skip/open reacquires focus just like Play. A successful
        // activation must clear a previous focus block, but never a newer
        // interruption or pause that arrived while activation was pending.
        if (_playRequested &&
            focusEpoch == _focusResumeEpoch &&
            focusIntent == _playIntentGeneration) {
          _focusRecovery.focusGranted();
        }
      }
      if (generation != _loadGeneration) return;
      cache.lease(ref);
      _leased = ref;
      diagnostics?.record('playback', 'player_opening');
      final shouldPlay = autoplay && _playRequested;
      late final Uri uri;
      if (source.kind == SourceKind.local) {
        final f = File(current!.remote['path']?.toString() ?? ref.id);
        if (!await f.exists()) throw StateError('本地原始音频文件不存在');
        uri = f.uri;
        diagnostics?.record(
          'playback',
          'source_selected',
          details: {'source': 'local', 'load': generation},
        );
      } else {
        final cached = await cache.find(ref, touch: true);
        if (generation != _loadGeneration) return;
        _openedWithProxy = cached == null;
        _openedFromCompleteCache = cached != null;
        if (cached != null) {
          uri = cached.file.uri;
        } else {
          uri = proxy.ticket(current!, source);
          _proxyTicketIssuedAt = DateTime.now();
        }
        diagnostics?.record(
          'playback',
          cached == null ? 'remote_ticket_open' : 'cached_file_open',
          details: {'load': generation, 'intent': _playIntentGeneration},
        );
        diagnostics?.record(
          'playback',
          'source_selected',
          details: {
            'source': cached == null ? 'proxy' : 'cache',
            'cache_hit': cached != null,
            'load': generation,
          },
        );
      }
      // Fade out any previous output before replacing its media source.
      // Mute before open so the new decoder cannot emit an initial click.
      final gainGeneration = ++_gainGeneration;
      if (_playbackGain > 0 && player.state.playlist.medias.isNotEmpty) {
        await _fadePlaybackGain(0, _fadeOutDuration, gainGeneration);
      } else {
        await _setPlaybackGain(0, gainGeneration);
      }
      if (generation != _loadGeneration) return;
      diagnostics?.record(
        'playback',
        'native_open_started',
        details: {
          'load': generation,
          'intent': _playIntentGeneration,
          'resume_ms': resumeMs,
        },
      );
      _snapshotNative('native_open_before');
      await _openNative(
        Media(uri.toString()),
        play: shouldPlay,
        generation: generation,
        resumeMs: resumeMs,
      );
      if (generation != _loadGeneration) return;
      diagnostics?.record(
        'playback',
        'player_opened',
        details: {'load': generation, 'intent': _playIntentGeneration},
      );
      _snapshotNative('native_open_after');
      _watchdogPositionMs = position.inMilliseconds;
      _progressWatch.reset();
      // _openNative already applies the resume seek and any intervening pause
      // under the same native command gate.
      if (_playRequested && shouldPlay && gainGeneration == _gainGeneration) {
        await _fadePlaybackGain(1, _fadeInDuration, gainGeneration);
        if (_playRequested) _pausedAt = null;
      }
      // Never infer a USER pause from _playRequested: audio focus may have
      // paused us while player.open was still awaiting native preparation.
      diagnostics?.record('playback', 'load_finished');
      _reloadSources.remove(source.id);
      notifyListeners();
      _publish();
      await save();
      // Reopening a local or fully cached file does not prove that its Android
      // audio output has become usable. Verify progress after explicit resume.
      if (shouldPlay &&
          Platform.isAndroid &&
          _playRequested &&
          generation == _loadGeneration &&
          !_openedWithProxy &&
          _awaitingProgressIntent == _playIntentGeneration) {
        _verifyResumeProgress(
          ref: ref,
          generation: generation,
          intent: _playIntentGeneration,
          navigation: _navigationEpoch,
        );
      }
      _scheduleAhead();
    } catch (e) {
      if (generation != _loadGeneration) return;
      diagnostics?.record(
        'playback',
        'load_failed',
        details: {'type': e.runtimeType.toString()},
      );
      if (e is NativeCommandQueueTimeout) {
        _failUnresponsiveNativeQueue();
        return;
      }
      error = e.toString();
      notifyListeners();
      if (autoplay && _playRequested) {
        await _failed(error!, manual: manual);
      }
    } finally {
      if (generation == _loadGeneration) {
        _opening = false;
        _publish();
      }
    }
  }

  /// Append a playlist in one queue update, keeping duplicate identities.
  /// Adding to an empty queue prepares it without starting playback.
  Future<void> enqueueAll(List<TrackRef> refs) async {
    if (refs.isEmpty) return;
    if (snapshot.tracks.isEmpty) {
      await setQueue(refs, autoplay: false);
      return;
    }
    final previousLength = snapshot.tracks.length;
    final order = snapshot.order.length == previousLength
        ? [...snapshot.order]
        : List.generate(previousLength, (i) => i);
    order.addAll(List.generate(refs.length, (i) => previousLength + i));
    snapshot = QueueSnapshot(
      tracks: [...snapshot.tracks, ...refs.map((ref) => ref.key)],
      index: snapshot.index,
      positionMs: position.inMilliseconds,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: order,
      history: [...snapshot.history],
    );
    await save();
    notifyListeners();
    cache.invalidatePreview();
    _scheduleAhead();
  }

  /// Insert a batch immediately after the current song with one queue save.
  /// The incoming order is preserved in normal and shuffle playback modes.
  Future<void> enqueueNextAll(List<TrackRef> refs) async {
    if (refs.isEmpty) return;
    if (snapshot.tracks.isEmpty) {
      await setQueue(refs, autoplay: false);
      return;
    }
    final previousLength = snapshot.tracks.length;
    final index = snapshot.index;
    final history = [...snapshot.history];
    late final List<String> tracks;
    late final List<int> order;
    if (!snapshot.shuffle) {
      final insertion = (index + 1).clamp(0, previousLength);
      tracks = [
        ...snapshot.tracks.take(insertion),
        ...refs.map((ref) => ref.key),
        ...snapshot.tracks.skip(insertion),
      ];
      for (var i = 0; i < history.length; i++) {
        if (history[i] >= insertion) history[i] += refs.length;
      }
      order = List.generate(tracks.length, (i) => i);
    } else {
      tracks = [...snapshot.tracks, ...refs.map((ref) => ref.key)];
      order = snapshot.order.length == previousLength
          ? [...snapshot.order]
          : List.generate(previousLength, (i) => i);
      final at = order.indexOf(index);
      order.insertAll(
        at < 0 ? order.length : at + 1,
        List.generate(refs.length, (i) => previousLength + i),
      );
    }
    snapshot = QueueSnapshot(
      tracks: tracks,
      index: index,
      positionMs: position.inMilliseconds,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: order,
      history: history,
    );
    await save();
    notifyListeners();
    cache.invalidatePreview();
    _scheduleAhead();
  }

  Future<void> enqueue(TrackRef ref, {bool next = false}) async {
    if (snapshot.tracks.isEmpty) {
      await setQueue([ref]);
      return;
    }
    final tracks = [...snapshot.tracks];
    var index = snapshot.index;
    var history = [...snapshot.history];
    List<int> order;
    if (next && !snapshot.shuffle) {
      final insertion = (index + 1).clamp(0, tracks.length);
      tracks.insert(insertion, ref.key);
      history = [for (final i in history) i >= insertion ? i + 1 : i];
      order = List.generate(tracks.length, (i) => i);
    } else {
      tracks.add(ref.key);
      order = snapshot.order.length == snapshot.tracks.length
          ? [...snapshot.order]
          : List.generate(snapshot.tracks.length, (i) => i);
      if (next) {
        final at = order.indexOf(index);
        order.insert(at < 0 ? order.length : at + 1, tracks.length - 1);
      } else {
        order.add(tracks.length - 1);
      }
    }
    snapshot = QueueSnapshot(
      tracks: tracks,
      index: index,
      positionMs: position.inMilliseconds,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: order,
      history: history,
    );
    await save();
    notifyListeners();
    cache.invalidatePreview();
    _scheduleAhead();
  }

  /// Follow actual play order, including a deterministic list-loop wrap.
  /// Shuffle creates a new order at wrap time, so its future order is unknown.
  List<int> _aheadIndices() {
    if (snapshot.repeat == RepeatKind.one || snapshot.tracks.length < 2) {
      return const [];
    }
    final order = snapshot.order.length == snapshot.tracks.length
        ? snapshot.order
        : List.generate(snapshot.tracks.length, (i) => i);
    final at = order.indexOf(snapshot.index);
    if (at < 0) return const [];
    final indices = <int>[];
    for (var step = 1; step <= 2 && step < order.length; step++) {
      final offset = at + step;
      if (offset >= order.length &&
          (snapshot.repeat != RepeatKind.all || snapshot.shuffle)) {
        break;
      }
      indices.add(order[offset % order.length]);
    }
    return indices;
  }

  void _cancelAhead() {
    ++_aheadGeneration;
    _aheadPlan = null;
    for (final ref in _aheadDownloads.toList()) {
      unawaited(cache.cancel(ref, automaticOnly: true));
    }
    _aheadDownloads.clear();
  }

  void _scheduleAhead({bool allowPaused = false}) {
    if ((!_playRequested && !allowPaused) || currentRef == null) return;
    final indices = _aheadIndices();
    final targets = [
      for (final index in indices) TrackRef.parse(snapshot.tracks[index]),
    ];
    final key = '${currentRef!.key}/${targets.map((t) => t.key).join('/')}';
    if (_aheadPlan == key) return;
    _aheadPlan = key;
    final generation = ++_aheadGeneration;
    final keep = <TrackRef>{currentRef!, ...targets};
    for (final ref in _aheadDownloads.toList()) {
      if (keep.contains(ref)) continue;
      _aheadDownloads.remove(ref);
      unawaited(cache.cancel(ref, automaticOnly: true));
    }
    if (indices.isNotEmpty) {
      unawaited(_warmAhead(indices, generation, allowPaused: allowPaused));
    }
  }

  Future<void> _warmAhead(
    List<int> indices,
    int generation, {
    bool allowPaused = false,
  }) async {
    final ready = <({Track track, SourceProfile source})>[];
    // Warm the first two covers and lyrics before downloading either audio.
    for (final index in indices) {
      if (generation != _aheadGeneration) return;
      try {
        final track = await db.track(TrackRef.parse(snapshot.tracks[index]));
        if (generation != _aheadGeneration) return;
        if (track == null) continue;
        final source = await db.source(track.ref.sourceId);
        if (generation != _aheadGeneration) return;
        if (source == null || !source.enabled) continue;
        _warmArtwork(track);
        _warmLyrics(track);
        if (source.kind != SourceKind.local && !track.missing) {
          ready.add((track: track, source: source));
        }
      } catch (_) {
        // Optional warming must never interrupt playback.
      }
    }
    // P1 is a verified whole-file cache. P2 only consumes bandwidth after P1.
    for (var rank = 0; rank < ready.length; rank++) {
      if (generation != _aheadGeneration || (!_playRequested && !allowPaused)) {
        return;
      }
      final item = ready[rank];
      _aheadDownloads.add(item.track.ref);
      try {
        await cache.fetchWhole(item.track, item.source, automatic: true);
        diagnostics?.record(
          'playback',
          'ahead_audio_ready',
          details: {'rank': rank + 1},
        );
      } catch (_) {
        diagnostics?.record(
          'playback',
          'ahead_audio_failed',
          details: {'rank': rank + 1},
        );
        if (rank == 0 && generation == _aheadGeneration) {
          // Strict whole-file validation may fail on a Range-only server.
          unawaited(
            cache.prefetchNext(
              item.track,
              item.source,
              planId: '${_aheadPlan ?? ''}/${item.track.ref.key}',
            ),
          );
        }
      }
    }
  }

  Future<void> play({bool automaticFocusResume = false}) async {
    if (!automaticFocusResume) {
      // Never forge focus-GAIN when the user clicks Play. The outcome of the
      // actual AudioSession.setActive(true) request is authoritative.
      _cancelFocusResume();
    }
    final focusEpoch = _focusResumeEpoch;
    final intentGeneration = ++_playIntentGeneration;
    final navigationEpoch = _navigationEpoch;
    _awaitingProgressIntent = intentGeneration;
    _lastPlayCommandAt = DateTime.now();
    diagnostics?.record(
      'playback',
      'play_requested',
      details: {
        'intent': intentGeneration,
        'load': _loadGeneration,
        'nav': navigationEpoch,
        'focus_epoch': focusEpoch,
        'position_ms': position.inMilliseconds,
        'source': _openedWithProxy
            ? 'proxy'
            : (_openedFromCompleteCache ? 'cache' : 'local'),
        'focus_blocked': _focusWasLost,
        'playing': _playRequested,
      },
    );
    _snapshotNative('play_requested');
    _userPaused = false;
    if (current == null) {
      diagnostics?.record('playback', 'play_prepare_current_started');
      await _prepareCurrent();
    }
    if (current == null) return;
    final requestedRef = currentRef;
    diagnostics?.record('playback', 'play_resolve_source_started');
    final source = await db.source(current!.ref.sourceId);
    diagnostics?.record('playback', 'play_resolve_source_completed');
    if (intentGeneration != _playIntentGeneration ||
        navigationEpoch != _navigationEpoch ||
        currentRef != requestedRef ||
        focusEpoch != _focusResumeEpoch ||
        (automaticFocusResume &&
            (focusEpoch != _focusResumeEpoch ||
                _focusWasLost ||
                _userPaused))) {
      return;
    }
    if (source == null || !source.enabled) {
      error = '来源已停用或移除';
      await pause();
      notifyListeners();
      return;
    }
    // All play paths (reuse, cached-file reopen, HTTP ticket refresh) obtain
    // focus BEFORE native open, instead of bypassing focus in the reload arm.
    diagnostics?.record(
      'audio_focus',
      'focus_request',
      details: {'intent': intentGeneration, 'focus_epoch': focusEpoch},
    );
    var focusGranted = _session == null;
    try {
      if (_session != null) focusGranted = await _session!.setActive(true);
    } catch (e) {
      diagnostics?.record(
        'audio_focus',
        'activation_failed',
        details: {'type': e.runtimeType.toString()},
      );
    }
    diagnostics?.record(
      'audio_focus',
      'focus_result',
      details: {
        'intent': intentGeneration,
        'focus_epoch': focusEpoch,
        'granted': focusGranted,
      },
    );
    if (intentGeneration != _playIntentGeneration ||
        navigationEpoch != _navigationEpoch ||
        currentRef != requestedRef ||
        focusEpoch != _focusResumeEpoch ||
        (automaticFocusResume && _focusWasLost)) {
      return;
    }
    if (!focusGranted) {
      _cancelFocusResume();
      _playRequested = false;
      _publish();
      error = '系统暂时未授予音频焦点';
      notifyListeners();
      return;
    }
    _focusRecovery.focusGranted();
    // A complete cache may have finished downloading after this song was
    // opened through the proxy. Prefer the verified local file at the next
    // explicit Play; never interrupt an already advancing playback to switch.
    var switchToCompleteCache = false;
    if (!_playRequested &&
        _openedWithProxy &&
        source.kind != SourceKind.local &&
        requestedRef != null) {
      try {
        switchToCompleteCache = await cache.find(requestedRef) != null;
        diagnostics?.record(
          'playback',
          'resume_cache_checked',
          details: {
            'intent': intentGeneration,
            'cache_hit': switchToCompleteCache,
          },
        );
      } catch (e) {
        // Cache lookup is best effort. A transient filesystem error must not
        // make the notification Play command fail when the proxy still works.
        diagnostics?.record(
          'playback',
          'resume_cache_lookup_failed',
          details: {'type': e.runtimeType.toString()},
        );
      }
      // The I/O above can overlap a pause, skip or a focus interruption.
      if (intentGeneration != _playIntentGeneration ||
          navigationEpoch != _navigationEpoch ||
          currentRef != requestedRef ||
          focusEpoch != _focusResumeEpoch ||
          (automaticFocusResume && _focusWasLost)) {
        return;
      }
    }
    final now = DateTime.now();
    final refreshPausedProxy = shouldReopenPausedProxy(
      usingProxy: _openedWithProxy,
      pausedAt: _pausedAt,
      now: now,
    );
    final refreshRemote = shouldRefreshRemotePlaybackSource(
      ticketIssuedAt: _proxyTicketIssuedAt,
      pausedAt: _pausedAt,
      now: now,
      ticketLifetime: MediaProxy.ticketValidity,
    );
    final refreshCache = shouldReopenPausedCache(
      usingCompleteCache: _openedFromCompleteCache,
      pausedAt: _pausedAt,
      now: now,
    );
    final refreshAndroidLocal = shouldReopenPausedAndroidLocal(
      isAndroid: Platform.isAndroid,
      isLocalSource: source.kind == SourceKind.local,
      pausedAt: _pausedAt,
      now: now,
    );
    if (player.state.playlist.medias.isEmpty ||
        _reloadSources.contains(source.id) ||
        error != null ||
        switchToCompleteCache ||
        refreshRemote ||
        refreshPausedProxy ||
        refreshCache ||
        refreshAndroidLocal) {
      if (switchToCompleteCache) {
        diagnostics?.record('playback', 'resume_switch_to_complete_cache');
      } else if (refreshRemote || refreshPausedProxy) {
        diagnostics?.record('playback', 'resume_source_refresh');
      }
      if (refreshCache) {
        diagnostics?.record('playback', 'resume_cached_reopen');
      }
      if (refreshAndroidLocal) {
        diagnostics?.record('playback', 'resume_local_reopen');
      }
      // A fresh open selects a verified cache file when present, or refreshes
      // the remote ticket only when no complete cache is available.
      await _loadCurrent(
        autoplay: true,
        manual: true,
        // A fast Pause -> Play may race the asynchronous pause save.
        // Preserve the live position when promoting the proxy to a file.
        resumePositionMs: switchToCompleteCache
            ? position.inMilliseconds
            : null,
      );
      return;
    }
    final wasRequested = _playRequested;
    if (!wasRequested) _notificationTimeline.reset();
    _playRequested = true;
    _progressWatch.reset();
    _publish();
    if (automaticFocusResume &&
        (focusEpoch != _focusResumeEpoch || _focusWasLost || _userPaused)) {
      _playRequested = false;
      _publish();
      return;
    }
    if (_playRequested && intentGeneration == _playIntentGeneration) {
      final fadeIn = !wasRequested;
      final gainGeneration = fadeIn ? ++_gainGeneration : _gainGeneration;
      // If pause already reached mpv, the new play must begin muted. If we
      // interrupted an unfinished fade-out, ramp back up from its live gain.
      if (fadeIn && !player.state.playing) {
        await _setPlaybackGain(0, gainGeneration);
      }
      if (!_playRequested ||
          intentGeneration != _playIntentGeneration ||
          _focusWasLost)
        return;
      diagnostics?.record(
        'playback',
        'native_play_started',
        details: {'intent': intentGeneration, 'load': _loadGeneration},
      );
      _snapshotNative('native_play_before');
      final started = await _runNativeCommand(
        (native) async {
          await native.play();
          // A focus loss may arrive before the native play Future completes.
          if (!_playRequested || _focusWasLost) await native.pause();
        },
        navigationEpoch: navigationEpoch,
        allowed: () =>
            _playRequested &&
            intentGeneration == _playIntentGeneration &&
            !_focusWasLost,
      );
      if (started &&
          _playRequested &&
          intentGeneration == _playIntentGeneration) {
        diagnostics?.record(
          'playback',
          'native_play_completed',
          details: {'intent': intentGeneration, 'load': _loadGeneration},
        );
        _snapshotNative('native_play_after');
        _verifyResumeProgress(
          ref: requestedRef,
          generation: _loadGeneration,
          intent: intentGeneration,
          navigation: navigationEpoch,
          // This path reused an already opened mpv output. Fresh opens and
          // proxy streams retain the original conservative 12s/45s checks.
          reusedLocalOutput:
              !wasRequested &&
              (source.kind == SourceKind.local || _openedFromCompleteCache),
        );
        if (fadeIn && gainGeneration == _gainGeneration) {
          await _fadePlaybackGain(1, _fadeInDuration, gainGeneration);
        }
        if (_playRequested) _pausedAt = null;
        _scheduleAhead();
      }
    }
  }

  Future<void> pause({bool system = false}) async {
    final wasRequested = _playRequested;
    if (!system) {
      _cancelFocusResume();
      _userPaused = true;
    }
    ++_playIntentGeneration;
    _cancelPendingEndError();
    diagnostics?.record(
      'playback',
      'pause_requested',
      details: {
        'system': system,
        'intent': _playIntentGeneration,
        'load': _loadGeneration,
        'position_ms': position.inMilliseconds,
      },
    );
    _snapshotNative('pause_requested');
    _playRequested = false;
    _pausedAt = DateTime.now();
    _awaitingProgressIntent = null;
    _cancelResumeProgressTimer();
    _cancelEarlyResumeProbes();
    _loopPositionResetPending = false;
    _notificationTimeline.reset();
    _steadyProgressSince = null;
    _lastSteadyProgress = null;
    // Allow a resume to continue unfinished ahead warming.
    _aheadPlan = null;
    ++_aheadGeneration;
    _publish();
    final gainGeneration = ++_gainGeneration;
    if ((wasRequested || player.state.playing) && _playbackGain > 0) {
      await _fadePlaybackGain(0, _fadeOutDuration, gainGeneration);
    } else {
      await _setPlaybackGain(0, gainGeneration);
    }
    // A new play during the fade must not be paused by this stale request.
    if (gainGeneration != _gainGeneration || _playRequested) return;
    await _runNativeCommand((native) async {
      if (!_playRequested) await native.pause();
    }, allowed: () => !_playRequested);
    await save();
  }

  Future<void> toggle() async {
    // The native playing stream can lag behind a fade or an in-flight open.
    if (_playRequested || _focusRecovery.foregroundHeld) {
      await pause();
    } else {
      await play();
    }
  }

  int? _nextIndex() {
    if (snapshot.tracks.isEmpty) return null;
    final seq = snapshot.order.length == snapshot.tracks.length
        ? snapshot.order
        : List.generate(snapshot.tracks.length, (i) => i);
    final at = seq.indexOf(snapshot.index);
    if (at >= 0 && at < seq.length - 1) return seq[at + 1];
    if (snapshot.repeat != RepeatKind.all) return null;
    return seq.isNotEmpty ? seq.first : null;
  }

  Future<void> next({bool manual = true}) async {
    if (manual) {
      _cancelFocusResume();
      _userPaused = false;
    }
    diagnostics?.record(
      'playback',
      'next_requested',
      details: {'manual': manual, 'index': snapshot.index},
    );
    // Automatic continuation must not override a pause during a transition.
    if (!manual && !_playRequested) return;
    var next = _nextIndex();
    if (next == null) {
      await pause();
      return;
    }
    final old = currentRef;
    if (manual) {
      emitListeningBoundary(old, ListeningBoundaryKind.manualSkip);
    }
    final newHistory = appendPlaybackHistory(snapshot.history, snapshot.index);
    var order = snapshot.order;
    if (snapshot.shuffle &&
        snapshot.repeat == RepeatKind.all &&
        snapshot.order.isNotEmpty &&
        next == snapshot.order.first) {
      order = List.generate(snapshot.tracks.length, (i) => i)
        ..shuffle(Random());
      if (order.length > 1 && order.first == snapshot.index) {
        final first = order.removeAt(0);
        order.add(first);
      }
      next = order.first;
    }
    snapshot = QueueSnapshot(
      tracks: snapshot.tracks,
      index: next,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: order,
      history: newHistory,
    );
    final intentGeneration = _playIntentGeneration;
    final navigationEpoch = ++_navigationEpoch;
    ++_loadGeneration; // Cancel any earlier loading operation before awaiting.
    ++_navigationInFlight;
    try {
      if (old != null) await cache.cancel(old, automaticOnly: true);
      position = Duration.zero;
      // A user pause during cache.cancel must not be undone by the skip.
      if (navigationEpoch != _navigationEpoch) return;
      final autoplay =
          (manual || _playRequested) &&
          !_userPaused &&
          intentGeneration == _playIntentGeneration;
      await _loadCurrent(autoplay: autoplay, manual: manual);
    } finally {
      --_navigationInFlight;
    }
  }

  Future<void> previous() async {
    if (snapshot.tracks.isEmpty) return;
    _cancelFocusResume();
    _userPaused = false;
    int? index;
    var hist = [...snapshot.history];
    if (hist.isNotEmpty) {
      index = hist.removeLast();
    } else if (!snapshot.shuffle && snapshot.index > 0) {
      index = snapshot.index - 1;
    }
    if (index == null) return;
    emitListeningBoundary(currentRef, ListeningBoundaryKind.manualSkip);
    final navigationEpoch = ++_navigationEpoch;
    ++_loadGeneration;
    final old = currentRef;
    snapshot = QueueSnapshot(
      tracks: snapshot.tracks,
      index: index,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: snapshot.order,
      history: hist,
    );
    final intentGeneration = _playIntentGeneration;
    ++_navigationInFlight;
    try {
      if (old != null) await cache.cancel(old, automaticOnly: true);
      if (navigationEpoch != _navigationEpoch) return;
      position = Duration.zero;
      cache.invalidatePreview();
      await _loadCurrent(
        autoplay: !_userPaused && intentGeneration == _playIntentGeneration,
        manual: true,
      );
    } finally {
      --_navigationInFlight;
    }
  }

  Future<void> _finished() async {
    diagnostics?.record('playback', 'finish_handler_started');
    if (!_playRequested) return;
    if (snapshot.repeat == RepeatKind.one) {
      final epoch = _transitionEpoch;
      final generation = _loadGeneration;
      final intent = _playIntentGeneration;
      // Internal repeat-one uses a native seek rather than seek(). Reset the
      // previous track's high EOF baseline before decoding the new loop.
      _cancelResumeProgressTimer();
      _cancelEarlyResumeProbes();
      _awaitingProgressIntent = null;
      _loopPositionResetPending = true;
      _loopStaleSampleLogged = false;
      _loopResetWatch
        ..reset()
        ..start();
      _watchdogPositionMs = -1;
      _progressWatch.reset();
      diagnostics?.record(
        'playback',
        'loop_seek_started',
        details: {
          'intent': intent,
          'load': generation,
          'loop_epoch': epoch,
          'position_ms': max(0, position.inMilliseconds),
          'duration_ms': max(0, duration.inMilliseconds),
        },
      );
      bool accepted;
      try {
        accepted = await _runNativeCommand(
          (native) async {
            await native.seek(Duration.zero);
            if (epoch == _transitionEpoch &&
                generation == _loadGeneration &&
                intent == _playIntentGeneration &&
                _playRequested) {
              await native.play();
            }
          },
          allowed: () =>
              epoch == _transitionEpoch &&
              generation == _loadGeneration &&
              intent == _playIntentGeneration &&
              _playRequested,
        );
      } catch (e) {
        _loopPositionResetPending = false;
        _loopResetWatch.stop();
        diagnostics?.record(
          'playback',
          'loop_seek_failed',
          details: {
            'load': generation,
            'loop_epoch': epoch,
            'type': e.runtimeType.toString(),
          },
        );
        if (epoch == _transitionEpoch &&
            generation == _loadGeneration &&
            intent == _playIntentGeneration &&
            _playRequested) {
          _reportPlayerError('单曲循环重启失败');
        }
        return;
      }
      if (accepted &&
          epoch == _transitionEpoch &&
          generation == _loadGeneration &&
          intent == _playIntentGeneration &&
          _playRequested) {
        // A first low position sample may already have arrived during seek.
        if (_loopPositionResetPending) position = Duration.zero;
        _notificationTimeline.reset();
        _publish();
        diagnostics?.record(
          'playback',
          'loop_seek_completed',
          details: {
            'intent': intent,
            'load': generation,
            'loop_epoch': epoch,
            'position_ms': max(0, position.inMilliseconds),
          },
        );
      } else {
        _loopPositionResetPending = false;
        _loopResetWatch.stop();
        diagnostics?.record(
          'playback',
          'loop_seek_superseded',
          details: {'intent': intent, 'load': generation, 'loop_epoch': epoch},
        );
      }
      return;
    }
    if (_nextIndex() == null) {
      await pause();
      return;
    }
    await next(manual: false);
  }

  Future<void> _failed(String reason, {bool manual = false}) async {
    final transitionAtFailure = _transitionEpoch;
    diagnostics?.record(
      'playback',
      'recovery_started',
      details: {'manual': manual, 'attempt': _reconnects},
    );
    if (_userPaused || !_playRequested) return;
    if (_nativeEngineBroken) {
      error = '播放器未能安全恢复，请重新启动应用';
      _playRequested = false;
      _userPaused = true;
      notifyListeners();
      _publish();
      return;
    }
    if (manual) {
      await pause();
      return;
    }
    final ref = currentRef;
    final recoveryGeneration = _loadGeneration;
    final proxyFailure = ref == null ? null : proxy.failureFor(ref);
    final failureKind = classifyPlaybackFailure(reason, proxyFailure);
    if (failureKind == PlaybackFailureKind.authentication) {
      await pause();
      return;
    }
    if (_recoveryRef != ref) {
      _recoveryRef = ref;
      _reconnects = 0;
    }
    final source = ref == null ? null : await db.source(ref.sourceId);
    if (_loadGeneration != recoveryGeneration ||
        _transitionEpoch != transitionAtFailure ||
        currentRef != ref ||
        !_playRequested ||
        _userPaused) {
      return;
    }
    final resumeMs = max(position.inMilliseconds, snapshot.positionMs);
    if (source != null &&
        source.enabled &&
        source.kind != SourceKind.local &&
        _reconnects < 2 &&
        !_userPaused &&
        _playRequested &&
        failureKind != PlaybackFailureKind.missing) {
      _reconnects++;
      if (ref != null) await cache.cancel(ref, automaticOnly: true);
      diagnostics?.record(
        'playback',
        'reconnect_attempt',
        details: {'attempt': _reconnects},
      );
      position = Duration(milliseconds: resumeMs);
      await save();
      await Future<void>.delayed(Duration(milliseconds: 400 * _reconnects));
      if (currentRef == ref &&
          _loadGeneration == recoveryGeneration &&
          _transitionEpoch == transitionAtFailure &&
          !_userPaused &&
          _playRequested) {
        await _loadCurrent(autoplay: true, manual: false);
      }
      return;
    }
    failures++;
    if (failures >= 3) {
      error = '连续 3 首歌曲播放失败，已停止自动跳过。最后错误：$reason';
      await pause();
      return;
    }
    if (_nextIndex() == null) {
      await pause();
      return;
    }
    await next(manual: false);
  }

  Future<void> seek(Duration target) async {
    _cancelResumeProgressTimer();
    _cancelEarlyResumeProbes();
    _loopPositionResetPending = false;
    _cancelPendingEndError();
    _awaitingProgressIntent = null;
    ++_playIntentGeneration;
    final generation = _loadGeneration;
    final navigationEpoch = _navigationEpoch;
    // A seek jump is not proof that audio has started advancing again.
    _seekPending = true;
    _notificationTimeline.reset();
    _steadyProgressSince = null;
    _lastSteadyProgress = null;
    _watchdogPositionMs = target.inMilliseconds;
    _progressWatch.reset();
    cache.invalidatePreview();
    _publish(); // Freeze the old position during the asynchronous seek.
    final applied =
        await _runNativeCommand(
          (native) => native.seek(target),
          generation: generation,
          navigationEpoch: navigationEpoch,
        ).whenComplete(() {
          if (generation == _loadGeneration &&
              navigationEpoch == _navigationEpoch) {
            _seekPending = false;
            _notificationTimeline.reset();
            _publish(force: true);
          }
        });
    if (!applied ||
        generation != _loadGeneration ||
        navigationEpoch != _navigationEpoch)
      return;
    position = target;
    emitSeek(current?.ref,target.inMilliseconds);
    _notificationTimeline.reset(); // An old decoder sample is not seek proof.
    _publish(force: true); // Always anchor a seek, even a short one.
    await save();
    notifyListeners();
  }

  Future<void> cyclePlaybackMode() =>
      setPlaybackMode(snapshot.playbackMode.next);

  Future<void> setPlaybackMode(PlaybackMode mode) async {
    final shuffle = mode == PlaybackMode.shuffle;
    final indices = List.generate(snapshot.tracks.length, (i) => i);
    var order = indices;
    if (shuffle && snapshot.shuffle) {
      order = snapshot.order;
    } else if (shuffle && indices.isNotEmpty) {
      indices.remove(snapshot.index);
      indices.shuffle(Random());
      indices.insert(0, snapshot.index);
    }
    snapshot = QueueSnapshot(
      tracks: snapshot.tracks,
      index: snapshot.index,
      positionMs: snapshot.positionMs,
      repeat: mode == PlaybackMode.singleLoop ? RepeatKind.one : RepeatKind.all,
      shuffle: shuffle,
      order: order,
      history: snapshot.history,
    );
    cache.invalidatePreview();
    await save();
    notifyListeners();
    _scheduleAhead();
  }

  Future<void> setRepeat(RepeatKind repeat) => setPlaybackMode(
    repeat == RepeatKind.one
        ? PlaybackMode.singleLoop
        : snapshot.shuffle
        ? PlaybackMode.shuffle
        : PlaybackMode.listLoop,
  );

  Future<void> setShuffle(bool active) => setPlaybackMode(
    active
        ? PlaybackMode.shuffle
        : snapshot.repeat == RepeatKind.one
        ? PlaybackMode.singleLoop
        : PlaybackMode.listLoop,
  );

  Future<void> setSpeed(double v) async {
    speed = v.clamp(0.5, 2);
    await player.setRate(speed);
    await db.setSetting('speed', '$speed');
    _publish(); // Keep the Android timeline rate in sync with libmpv.
    notifyListeners();
  }

  Future<void> setVolume(double v) async {
    rememberAudibleVolume(v);
    volume = v.clamp(0, 100);
    await _applyPlayerVolume();
    await db.setSetting('volume', '$volume');
    notifyListeners();
  }

  Future<void> save() async {
    final next = QueueSnapshot(
      tracks: snapshot.tracks,
      index: snapshot.index,
      positionMs: position.inMilliseconds,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: snapshot.order,
      history: snapshot.history,
    );
    snapshot = next;
    await db.saveQueue(next);
  }

  Future<void> retry() async {
    _cancelFocusResume();
    _userPaused = false;
    failures = 0;
    await save();
    await _loadCurrent(autoplay: true, manual: true);
  }

  Future<void> jumpTo(int index) async {
    if (index < 0 || index >= snapshot.tracks.length) return;
    _cancelFocusResume();
    _userPaused = false;
    final navigationEpoch = ++_navigationEpoch;
    ++_loadGeneration;
    final old = currentRef;
    if (old != null) await cache.cancel(old, automaticOnly: true);
    if (navigationEpoch != _navigationEpoch) return;
    snapshot = QueueSnapshot(
      tracks: snapshot.tracks,
      index: index,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: snapshot.order,
      history: appendPlaybackHistory(snapshot.history, snapshot.index),
    );
    position = Duration.zero;
    failures = 0;
    await _loadCurrent(manual: true);
  }

  Future<void> removeAt(int index) async {
    if (index < 0 || index >= snapshot.tracks.length) return;
    final wasCurrent = index == snapshot.index;
    if (wasCurrent) _cancelFocusResume();
    final wasPlaying = _playRequested;
    final tracks = [...snapshot.tracks]..removeAt(index);
    if (tracks.isEmpty) {
      await clearQueue();
      return;
    }
    final currentIndex = index < snapshot.index
        ? snapshot.index - 1
        : snapshot.index.clamp(0, tracks.length - 1);
    List<int> remap(List<int> items) => [
      for (final i in items)
        if (i != index) i > index ? i - 1 : i,
    ];
    snapshot = QueueSnapshot(
      tracks: tracks,
      index: currentIndex,
      positionMs: wasCurrent ? 0 : position.inMilliseconds,
      repeat: snapshot.repeat,
      shuffle: snapshot.shuffle,
      order: remap(snapshot.order),
      history: remap(snapshot.history),
    );
    if (wasCurrent) {
      position = Duration.zero;
      await _loadCurrent(autoplay: wasPlaying, manual: true);
    }
    await save();
    notifyListeners();
    if (!wasCurrent) _scheduleAhead();
  }

  /// Used by source removal after pausing; never stops an unrelated new track.
  Future<void> stopCurrentOutput({required String sourceId}) async {
    if (currentRef?.sourceId != sourceId) return;
    final navigationEpoch = _navigationEpoch;
    ++_loadGeneration;
    ++_transitionEpoch;
    _opening = false;
    _finishingTrack = false;
    await _runNativeCommand(
      (native) => native.stop(),
      navigationEpoch: navigationEpoch,
      allowed: () => currentRef?.sourceId == sourceId,
    );
    _publish();
  }

  Future<void> clearQueue() async {
    _cancelFocusResume();
    final navigationEpoch = ++_navigationEpoch;
    ++_loadGeneration;
    ++_transitionEpoch;
    ++_playIntentGeneration;
    final gainGeneration = ++_gainGeneration;
    diagnostics?.record('playback', 'queue_cleared');
    _playRequested = false;
    _cancelAhead();
    _publish();
    final ref = currentRef;
    if (ref != null) await cache.cancel(ref, automaticOnly: true);
    if (navigationEpoch != _navigationEpoch) return;
    if (gainGeneration == _gainGeneration && _playbackGain > 0) {
      await _fadePlaybackGain(0, _fadeOutDuration, gainGeneration);
    } else {
      await _setPlaybackGain(0, gainGeneration);
    }
    await _runNativeCommand(
      (native) => native.stop(),
      navigationEpoch: navigationEpoch,
    );
    if (navigationEpoch != _navigationEpoch) return;
    await _abandonAudioFocus();
    _opening = false;
    _finishingTrack = false;
    if (_leased != null) {
      cache.release(_leased!);
      _leased = null;
    }
    snapshot = const QueueSnapshot();
    current = null;
    position = Duration.zero;
    duration = Duration.zero;
    cache.invalidatePreview();
    await save();
    notifyListeners();
    _publish();
  }

  void _publish({bool force = false}) {
    final h = handler;
    final t = current;
    if (h == null) return;
    final clockRunning = _notificationClockRunning;
    _lastPublishedNotificationClockRunning = clockRunning;
    // One deterministic projection owns the Android MediaSession contract.
    // It does not make a playback decision or manipulate the native player.
    final view = MediaSessionProjection.fromRuntime(
      hasTrack: t != null,
      playWhenReady: _playRequested,
      transientFocusHold: _focusRecovery.foregroundHeld,
      progressAdvancing: clockRunning,
      opening: _opening || _seekPending || _finishingTrack,
      buffering: buffering,
      recoveryInProgress: _handlingFailure || _stalledRecoveryRunning,
      terminalError: error != null,
      playbackSpeed: speed,
    );
    _syncNotificationArtwork(t);
    if (t == null) {
      if (_lastMediaItem != null) {
        h.mediaItem.add(null);
        _lastMediaItem = null;
      }
    } else {
      final metadata = (
        id: t.ref.key,
        title: t.title,
        artist: t.artist,
        album: t.album,
        durationMs: t.durationMs,
        artUri: _notificationArtUri,
      );
      if (_lastMediaItem != metadata) {
        _lastMediaItem = metadata;
        h.mediaItem.add(mediaItemForTrack(t, artUri: _notificationArtUri));
      }
    }
    if (!_sessionPublishGate.shouldPublish(
      mediaId: t?.ref.key,
      phase: view.phase.name,
      playRequested: view.sessionPlaying,
      position: position,
      rate: view.progressRate,
      force: force,
    )) {
      return;
    }
    h.playbackState.add(
      PlaybackState(
        controls: t == null
            ? const <MediaControl>[]
            : [
                MediaControl.skipToPrevious,
                view.showPause ? MediaControl.pause : MediaControl.play,
                MediaControl.skipToNext,
              ],
        androidCompactActionIndices: t == null
            ? const <int>[]
            : const <int>[0, 1, 2],
        systemActions: t == null
            ? const <MediaAction>{}
            : const {
                MediaAction.seek,
                MediaAction.skipToPrevious,
                MediaAction.skipToNext,
              },
        processingState: view.processingState,
        // The raw exception may contain a remote URL or access token.
        errorMessage: view.phase == MediaSessionPhase.failed
            ? '播放失败，请重试'
            : null,
        playing: view.sessionPlaying,
        updatePosition: position,
        speed: view.progressRate,
      ),
    );
  }

  @protected
  void disposeNativeGateway() {
    unawaited(_listeningEvents.close());
    _disposeNotifiers();
  }

  @override
  void dispose() {
    ++_gainGeneration;
    _cancelFocusResume();
    _cancelResumeProgressTimer();
    _cancelEarlyResumeProbes();
    _cancelPendingEndError();
    _cancelAhead();
    _stallTimer?.cancel();
    _stallTimer = null;
    _notificationClockTimer?.cancel();
    _notificationClockTimer = null;
    _detachNotificationArtwork();
    if (_leased != null) cache.release(_leased!);
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    unawaited(player.dispose());
    _disposeNotifiers();
  }

  Future<void> shutdown() async {
    ++_gainGeneration;
    _cancelFocusResume();
    _cancelResumeProgressTimer();
    _cancelEarlyResumeProbes();
    _cancelPendingEndError();
    _stallTimer?.cancel();
    _stallTimer = null;
    _notificationClockTimer?.cancel();
    _notificationClockTimer = null;
    _playRequested = false;
    _cancelAhead();
    _lyricsLoader = null;
    _lyricsWarmupRequested.clear();
    _artworkLoader = null;
    _artworkWarmupRequested.clear();
    _publish();
    _detachNotificationArtwork();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    await _abandonAudioFocus();
    await save();
    if (_leased != null) {
      cache.release(_leased!);
      _leased = null;
    }
    await _nativeCommands.run(() => player.dispose(), isCurrent: () => true);
    await _listeningEvents.close();
    _disposeNotifiers();
  }
}

class SylphyAudioHandler extends BaseAudioHandler with SeekHandler {
  SylphyAudioHandler(this.controller);
  final PlaybackCoordinator controller;
  // Serialize notification transport skips so native player.open cannot overlap.
  final Lock _notificationSkipLock = Lock();

  // Audio focus and noisy-device events use system:true and never come through
  // this gate. Only external MediaSession transport commands are rate-limited;
  // the in-app UI can always use PlaybackCoordinator directly.
  static const _transportQuietMs = 800;
  static const _transportBurstLimit = 6;
  final Stopwatch _transportClock = Stopwatch()..start();
  int? _lastTransportMs;
  int _transportBurstCount = 0;
  bool _transportStorm = false;

  bool _allowTransport(String type) {
    final now = _transportClock.elapsedMilliseconds;
    final last = _lastTransportMs;
    if (last == null || now - last > _transportQuietMs) {
      _transportBurstCount = 0;
      _transportStorm = false;
    }
    _lastTransportMs = now;
    if (_transportStorm) return false;
    if (++_transportBurstCount > _transportBurstLimit) {
      _transportStorm = true;
      controller.diagnostics?.record(
        'media_control',
        'transport_storm',
        details: {'type': type},
      );
      // Fail safe: stop the audible oscillation and keep ignoring repeated
      // commands until the accessory/OS has been quiet for 800 ms.
      unawaited(controller.pause().catchError((Object _) {}));
      return false;
    }
    controller.diagnostics?.record(
      'media_control',
      'transport_command',
      details: {'type': type},
    );
    return true;
  }

  Future<void> _queueNotificationSkip(Future<void> Function() skip) {
    final intentGeneration = controller._playIntentGeneration;
    return _notificationSkipLock.synchronized(() async {
      // An intervening play/pause/seek invalidates queued navigation commands.
      if (intentGeneration != controller._playIntentGeneration) return;
      await skip();
    });
  }

  @override
  Future<void> play() =>
      _allowTransport('play') ? controller.play() : Future<void>.value();

  @override
  Future<void> pause() =>
      _allowTransport('pause') ? controller.pause() : Future<void>.value();

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    if (button == MediaButton.media) {
      if (!_allowTransport('toggle')) return;
      // Play intent updates synchronously, while native `playing` can lag.
      if (controller._playRequested ||
          controller._focusRecovery.foregroundHeld) {
        await controller.pause();
      } else {
        await controller.play();
      }
    } else if (button == MediaButton.next) {
      await skipToNext();
    } else if (button == MediaButton.previous) {
      await skipToPrevious();
    }
  }

  // Android media resumption browses the "recent" root after a session is
  // reclaimed. Expose only the restored current item, not the private library.
  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) async {
    if (parentMediaId != 'recent') return const <MediaItem>[];
    final track = controller.current;
    if (track == null) return const <MediaItem>[];
    return [mediaItemForTrack(track, artUri: controller._notificationArtUri)];
  }

  @override
  Future<MediaItem?> getMediaItem(String mediaId) async {
    final track = controller.current;
    if (track == null || track.ref.key != mediaId) return null;
    return mediaItemForTrack(track, artUri: controller._notificationArtUri);
  }

  @override
  Future<void> playFromMediaId(
    String mediaId, [
    Map<String, dynamic>? extras,
  ]) async {
    controller.diagnostics?.record('media_control', 'restore_requested');
    // Refuse stale/foreign IDs. The queue is already restored by bootstrap;
    // simply resume it rather than replacing the user's play order.
    if (controller.current?.ref.key != mediaId) return;
    await play();
  }

  // Stop must remain available even in a transport-command storm.
  @override
  Future<void> stop() => controller.pause();
  @override
  Future<void> skipToNext() => _queueNotificationSkip(() => controller.next());
  @override
  Future<void> skipToPrevious() =>
      _queueNotificationSkip(() => controller.previous());
  @override
  Future<void> seek(Duration position) => controller.seek(position);
}
