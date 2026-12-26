import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter/painting.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'crash_journal.dart';

/// Opt-in, privacy-preserving diagnostics, intentionally separate from logcat.
///
/// All event names and detail keys/values are restricted to short, machine-
/// readable tokens. Never pass URLs, IDs, metadata, paths, exception messages,
/// stack traces or any credentials to [record].
class DiagnosticLogs {
  DiagnosticLogs(
    this.directory, {
    this.maxFileBytes = 1024 * 1024,
    this.retainedFiles = 4,
  }) : assert(maxFileBytes > 128),
       assert(retainedFiles >= 1);

  final Directory directory;
  final int maxFileBytes;
  final int retainedFiles;
  late final CrashJournal _crashes = CrashJournal(directory);
  static const _crashChannel = MethodChannel('music.sylphy/crash_reporting');
  bool enabled = false;
  bool _closed = false;
  Future<void> _pending = Future<void>.value();
  // Monotonic Dart sequence and elapsed time survive wall-clock adjustments.
  final Stopwatch _elapsed = Stopwatch()..start();
  int _sequence = 0;
  int _lastMemorySampleMs = -1000;

  static final RegExp _safeToken = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,47}$');
  // Only for allowlisted OS-build fields, not arbitrary event details.
  // Permit localized manufacturer/model strings while rejecting control
  // characters and obvious URLs/addresses/paths.
  static bool _safeSystemText(String value) {
    if (value.trim().isEmpty ||
        value.length > 160 ||
        value.contains('://') ||
        value.contains('@') ||
        value.startsWith('/') ||
        value.contains('\\'))
      return false;
    return !value.runes.any((rune) => rune < 32 || rune == 127);
  }

  static const _systemTextKeys = <String>{
    'app_version',
    'app_build',
    'android_release',
    'device_brand',
    'device_manufacturer',
    'device_model',
    'device_codename',
    'device_hardware',
    'rom_build',
    'rom_incremental',
    'security_patch',
    'cpu_abi',
  };
  static const _systemChannel = MethodChannel(
    'music.sylphy/system_diagnostics',
  );
  static const Set<String> _detailKeys = {
    'rss_bytes',
    'image_cache_bytes',
    'image_cache_count',
    'image_pending_count',
    'image_live_count',
    'queued_count',
    'active_count',
    'cover_bytes',
    'reused_count',
    'copied_count',
    'visited_count',
    // Device/import environment fields are allowlisted; no user identifiers or paths.
    'diagnostics_schema',
    'app_version',
    'app_build',
    'android_sdk',
    'android_release',
    'device_brand',
    'device_manufacturer',
    'device_model',
    'device_codename',
    'device_hardware',
    'rom_build',
    'rom_incremental',
    'security_patch',
    'cpu_abi',
    'target_sdk',
    'read_audio_permission',
    'read_audio_declared',
    'persisted_uri_grants',
    'system_info_status',
    'directory_exists',
    'os_error_code',
    'sample_rate',
    'decoded_sample_rate',
    'decoded_format',
    'precision_mode',
    'requested_format',
    'fallback_reason',
    'float_option_error',
    'format_option_error',
    'ao_option_error',
    'channels',
    'format',
    'eq_active',
    'output_reconfigs',
    'request_id',
    'candidate_count',
    'requested_count',
    'result_count',
    'response_bytes',
    'content_chars',
    'reason_count',
    'invalid_ids',
    'duplicate_ids',
    'prompt_tokens',
    'completion_tokens',
    'total_tokens',
    'finish_reason',
    'mode',
    'audio_mode',
    'autoplay',
    'attempt',
    'buffering',
    'cache_hit',
    'baseline_ms',
    'delay_ms',
    'delta_ms',
    'device_idle',
    'duration_ms',
    'early_stalled',
    'elapsed_ms',
    'fgs_confirmed',
    'fgs_requested',
    'focus_blocked',
    'focus_epoch',
    'gap_ms',
    'granted',
    'http_status',
    'index',
    'intent',
    'interactive',
    'load',
    'loop_epoch',
    'manual',
    'mpv_confirmed',
    'music_active',
    'native_playing',
    'native_pid',
    'native_seq',
    'native_uptime_ms',
    'nav',
    'os_fgs',
    'output_state',
    'pause_age_ms',
    'playing',
    'position_events',
    'position_ms',
    'progress_gap_ms',
    'queue_size',
    'rank',
    'reason',
    'resume_ms',
    'reused_output',
    'service_alive',
    'session_moving',
    'session_position_ms',
    'session_state',
    'source',
    'source_kind',
    'stage',
    'state',
    'system',
    'trigger',
    'type',
    'wake_lock',
    'watchdog_position_ms',
  };

  File _file(int index) => File(
    '${directory.path}${Platform.pathSeparator}'
    'diagnostic${index == 0 ? '' : '.$index'}.jsonl',
  );

  Future<Map<String, Object?>> _readEnvironment() async {
    final info = <String, Object?>{
      'diagnostics_schema': 2,
      'system': Platform.operatingSystem,
    };
    try {
      final app = await PackageInfo.fromPlatform().timeout(
        const Duration(seconds: 2),
      );
      info['app_version'] = app.version;
      info['app_build'] = app.buildNumber;
    } catch (_) {
      // The diagnostic file should still be exportable if this plugin fails.
    }
    if (Platform.isAndroid) {
      try {
        final native = await _systemChannel
            .invokeMapMethod<String, dynamic>('snapshot')
            .timeout(const Duration(seconds: 2));
        if (native != null) {
          info.addAll(native);
          info['system_info_status'] = 'ok';
        } else {
          info['system_info_status'] = 'unavailable';
        }
      } catch (_) {
        info['system_info_status'] = 'unavailable';
      }
    }
    return info;
  }

  Future<void> _recordEnvironment() async {
    if (_closed || !enabled) return;
    final details = await _readEnvironment();
    if (!_closed && enabled) {
      record('system', 'environment', details: details);
    }
  }

  Map<String, Object> _sanitizeDetails(
    String scope,
    String event,
    Map<String, Object?> details,
  ) {
    final safe = <String, Object>{};
    final systemEvent =
        scope == 'system' &&
        (event == 'environment' || event == 'export_environment');
    for (final item in details.entries) {
      if (!_detailKeys.contains(item.key)) continue;
      final value = item.value;
      if (value is bool) {
        safe[item.key] = value;
      } else if (value is int && value >= 0 && value <= 9007199254740991) {
        safe[item.key] = value;
      } else if (value is String &&
          (_safeToken.hasMatch(value) ||
              (systemEvent &&
                  _systemTextKeys.contains(item.key) &&
                  !value.contains('://') &&
                  !value.contains('@') &&
                  _safeSystemText(value)))) {
        safe[item.key] = value;
      }
    }
    return safe;
  }

  Future<void> initialize({required bool enabled}) async {
    if (_closed) return;
    this.enabled = enabled;
    if (enabled) CrashJournal.active = _crashes;
    if (enabled) {
      record('diagnostics', 'session_started');
      await _recordEnvironment();
    }
  }

  /// No raw free-form messages. Only allowlisted structured fields are saved.
  void record(
    String scope,
    String event, {
    Map<String, Object?> details = const {},
  }) {
    if (_closed || !enabled) return;
    if (!_safeToken.hasMatch(scope) || !_safeToken.hasMatch(event)) return;
    if (scope == 'catalog' || scope == 'webdav' || scope == 'artwork') {
      _sampleMemory();
    }
    final safeDetails = _sanitizeDetails(scope, event, details);
    final line =
        '${jsonEncode({'utc': DateTime.now().toUtc().toIso8601String(), 'seq': ++_sequence, 'pid': pid, 'uptime_ms': _elapsed.elapsedMilliseconds, 'scope': scope, 'event': event, ...safeDetails})}\n';
    // The queue preserves event order and never delays playback callbacks.
    unawaited(
      _serialize(() => _append(line)).catchError((Object _) {
        // Diagnostics must not interrupt music or crash the application.
      }),
    );
  }

  // Sample only during relevant work, at most once per second. No new timer.
  void _sampleMemory() {
    final now = _elapsed.elapsedMilliseconds;
    if (now - _lastMemorySampleMs < 1000) return;
    _lastMemorySampleMs = now;
    final details = <String, Object?>{};
    try {
      details['rss_bytes'] = ProcessInfo.currentRss;
    } catch (_) {}
    try {
      final images = PaintingBinding.instance.imageCache;
      details.addAll({
        'image_cache_bytes': images.currentSizeBytes,
        'image_cache_count': images.currentSize,
        'image_pending_count': images.pendingImageCount,
        'image_live_count': images.liveImageCount,
      });
    } catch (_) {}
    if (details.isNotEmpty) {
      record('performance', 'memory_snapshot', details: details);
    }
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    // Keep the shared queue healthy even if a single action fails, while
    // returning the actual failure to explicit export/clear callers.
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _append(String line) async {
    await directory.create(recursive: true);
    final file = _file(0);
    final incomingBytes = utf8.encode(line).length;
    if (await file.exists() &&
        await file.length() + incomingBytes > maxFileBytes) {
      final oldest = _file(retainedFiles - 1);
      if (await oldest.exists()) await oldest.delete();
      for (var i = retainedFiles - 2; i >= 0; i--) {
        final from = _file(i);
        if (await from.exists()) await from.rename(_file(i + 1).path);
      }
    }
    await file.writeAsString(line, mode: FileMode.append);
  }

  Future<void> flush() => _pending;

  Future<void> setEnabled(bool value) async {
    if (_closed || enabled == value) return;
    if (value) {
      enabled = true;
      CrashJournal.active = _crashes;
      record('diagnostics', 'enabled');
      await _recordEnvironment();
    } else {
      record('diagnostics', 'disabled');
      enabled = false;
      if (identical(CrashJournal.active, _crashes)) CrashJournal.active = null;
    }
    await flush();
  }

  String get exportFileName {
    final stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp(r'[-:.]'), '')
        .replaceAll('T', '_');
    return 'SylphyMusic-diagnostics-$stamp.txt';
  }

  String get exportReportFileName => exportFileName.replaceFirst('.txt', '.zip');

  Future<Uint8List> exportReportBytes() async {
    final diagnostics = await exportBytes();
    final raw = StringBuffer(await _crashes.read());
    if (Platform.isAndroid) {
      try {
        final native = await _crashChannel.invokeMethod<String>('export').timeout(
          const Duration(seconds: 5),
        );
        if (native != null) raw.write(native);
      } catch (_) {
        raw.writeln('\nAndroid crash journal unavailable.');
      }
    }
    final crashes = utf8.encode(raw.toString());
    final archive = Archive()
      ..addFile(ArchiveFile('diagnostics.txt', diagnostics.length, diagnostics))
      ..addFile(ArchiveFile('crashes.txt', crashes.length, crashes));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Future<Uint8List> exportBytes() => _serialize(() async {
    final output = StringBuffer(
      'SylphyMusic diagnostics (UTC, opt-in)\n'
      'Contains only allowlisted event names and fields. '
      'Android snapshots describe the media service, not AudioTrack PCM counters. '
      'Does not include Android logcat or native crash dumps.\n\n',
    );
    // Distinguish export-time OS/build from the environment at event time.
    output.writeln('Export environment (captured at export time):');
    output.writeln(
      jsonEncode({
        'utc': DateTime.now().toUtc().toIso8601String(),
        'scope': 'system',
        'event': 'export_environment',
        ..._sanitizeDetails(
          'system',
          'export_environment',
          await _readEnvironment(),
        ),
      }),
    );
    output.writeln();
    for (var i = retainedFiles - 1; i >= 0; i--) {
      final file = _file(i);
      if (await file.exists()) output.write(await file.readAsString());
    }
    if (Platform.isAndroid) {
      try {
        final raw = await const MethodChannel(
          'music.sylphy/playback_diagnostics',
        ).invokeMethod<String>('nativeExport');
        if (raw != null && raw.isNotEmpty) {
          output.write(
            '\nNative journal backup (may duplicate events above; UTC is batch delivery time):\n',
          );
          for (final line in const LineSplitter().convert(raw)) {
            try {
              final envelope = jsonDecode(line) as Map<String, dynamic>;
              final utc = envelope['utc'];
              if (utc is! String) continue;
              for (final rawEvent in envelope['records'] as List) {
                final event = Map<String, dynamic>.from(rawEvent as Map);
                final name = event.remove('event');
                if (name is! String || !_safeToken.hasMatch(name)) continue;
                final safe = <String, Object>{};
                for (final item in event.entries) {
                  if (!_detailKeys.contains(item.key)) continue;
                  final value = item.value;
                  if (value is bool ||
                      (value is int &&
                          value >= 0 &&
                          value <= 9007199254740991) ||
                      (value is String && _safeToken.hasMatch(value))) {
                    safe[item.key] = value as Object;
                  }
                }
                output.writeln(
                  jsonEncode({
                    'utc': utc,
                    'scope': 'native_audio_backup',
                    'event': name,
                    ...safe,
                  }),
                );
              }
            } catch (_) {
              /* Corrupt entries are skipped, not exported verbatim. */
            }
          }
        }
      } catch (_) {
        /* Native bridge unavailable: Dart log remains exportable. */
      }
    }
    return Uint8List.fromList(utf8.encode(output.toString()));
  });

  Future<void> clear() => _serialize(() async {
    await _crashes.clear();
    if (Platform.isAndroid) {
      try {
        await _crashChannel.invokeMethod<void>('clear');
      } catch (_) { /* Android journal may not be available. */ }
    }
    for (var i = 0; i < retainedFiles; i++) {
      final file = _file(i);
      if (await file.exists()) await file.delete();
    }
    if (Platform.isAndroid) {
      try {
        await const MethodChannel('music.sylphy/playback_diagnostics')
            .invokeMethod<void>('nativeClear');
      } catch (_) {
        /* Best effort during an inactive service. */
      }
    }
    if (enabled) {
      // Record only that a deletion happened, never the deleted contents.
      final line =
          '${jsonEncode({'utc': DateTime.now().toUtc().toIso8601String(), 'scope': 'diagnostics', 'event': 'cleared'})}\n';
      await _append(line);
    }
  });

  Future<void> shutdown() async {
    if (_closed) return;
    if (enabled) record('diagnostics', 'session_stopped');
    _closed = true;
    enabled = false;
    if (identical(CrashJournal.active, _crashes)) CrashJournal.active = null;
    await flush();
  }
}
