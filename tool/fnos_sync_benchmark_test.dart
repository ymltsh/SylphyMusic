import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/core/models.dart';
import 'package:sylphy_music/data/app_db.dart';
import 'package:sylphy_music/services/library_sync.dart';
import 'package:sylphy_music/services/sources.dart';

class _LoopbackBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

class _MeasuredVault extends AuthVault {
  _MeasuredVault(this.delay);
  final Duration delay;
  int reads = 0;

  @override
  Future<String?> read(String id, String name) async {
    if (name != 'token') return null;
    reads++;
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    return 'benchmark-token';
  }
}

// Linux /proc/self/stat columns 14 and 15, in clock ticks. The Python
// launcher passes SC_CLK_TCK so that no subprocess runs in the measured span.
int? _cpuTicks() {
  if (!Platform.isLinux) return null;
  final stat = File('/proc/self/stat').readAsStringSync();
  final fields = stat.substring(stat.lastIndexOf(')') + 2).split(' ');
  return int.parse(fields[11]) + int.parse(fields[12]);
}

int _diskBytes(Directory root) => root
    .listSync(recursive: true)
    .whereType<File>()
    .fold(0, (total, file) => total + file.lengthSync());

void main() {
  _LoopbackBinding();
  test('synthetic fnOS adapter to staged SQLite index', () async {
    final env = Platform.environment;
    final url = Uri.parse(env['SYLPHY_BENCH_URL']!);
    if (url.scheme != 'http' || url.host != '127.0.0.1') {
      throw ArgumentError('Benchmark must use the local synthetic fixture');
    }
    final tracks = int.parse(env['SYLPHY_BENCH_TRACKS']!);
    final vault = _MeasuredVault(
      Duration(microseconds: int.parse(env['SYLPHY_BENCH_VAULT_US']!)),
    );
    final root = await Directory.systemTemp.createTemp('fnos-sync-bench-');
    final db = AppDb(root);
    await db.open();
    final sync = LibrarySync(db, AdapterFactory(vault));
    addTearDown(() async {
      sync.dispose();
      await db.close();
      await root.delete(recursive: true);
    });

    final source = SourceProfile(
      id: 'benchmark',
      name: 'Synthetic fnOS',
      kind: SourceKind.fnMusic,
      url: url.toString(),
      username: 'benchmark',
    );
    await db.putSource(source);
    await db.replaceSourceTracks(source.id, [
      const Track(
        ref: TrackRef('benchmark', 'old-track'),
        title: 'Previous snapshot',
        artist: '',
        album: '',
      ),
    ]);

    final streamClock = Stopwatch();
    var lastStreamEvent = 0;
    var streamBytes = 0;
    var measuringStream = false;
    final streamGaps = <int>[];
    if (env['SYLPHY_BENCH_STREAM'] == '1') {
      final client = HttpClient();
      final reply = await (await client.getUrl(
        url.replace(path: '/fixture-audio'),
      )).close();
      if (reply.statusCode != HttpStatus.ok) {
        client.close(force: true);
        throw StateError('Could not start synthetic stream');
      }
      final firstChunk = Completer<void>();
      final subscription = reply.listen(
        (bytes) {
          if (!firstChunk.isCompleted) firstChunk.complete();
          if (!measuringStream) return;
          final now = streamClock.elapsedMicroseconds;
          streamGaps.add(now - lastStreamEvent);
          lastStreamEvent = now;
          streamBytes += bytes.length;
        },
        onError: (Object error, StackTrace stack) {
          if (!firstChunk.isCompleted) firstChunk.completeError(error, stack);
        },
      );
      addTearDown(() async {
        client.close(force: true);
        await subscription.cancel();
      });
      await firstChunk.future.timeout(const Duration(seconds: 3));
      measuringStream = true;
      streamClock.start();
    }

    final diskBefore = _diskBytes(root);
    final rssBefore = ProcessInfo.currentRss;
    final cpuStart = _cpuTicks();
    final wall = Stopwatch()..start();
    await sync.sync(source);
    wall.stop();
    if (measuringStream) {
      measuringStream = false;
      streamClock.stop();
      streamGaps.add(streamClock.elapsedMicroseconds - lastStreamEvent);
      streamGaps.sort();
    }
    final cpuEnd = _cpuTicks();
    final rssEnd = ProcessInfo.currentRss;
    final peak = ProcessInfo.maxRss;
    final diskEnd = _diskBytes(root);

    expect(sync.progress[source.id]?.state, 'completed');
    expect(sync.progress[source.id]?.count, tracks);
    final rollup = (await db.db.rawQuery(
      'SELECT COUNT(*) AS n,COUNT(DISTINCT id) AS n_unique,MIN(id) AS low,'
      " MAX(id) AS high,SUM(CAST(substr(id,7) AS INTEGER)) AS id_sum FROM tracks "
      'WHERE source_id=? AND missing=0',
      [source.id],
    )).single;
    expect(rollup['n'], tracks);
    expect(rollup['n_unique'], tracks);
    expect(rollup['low'], 'track-00000000');
    expect(rollup['high'], 'track-${(tracks - 1).toString().padLeft(8, '0')}');
    expect(rollup['id_sum'], tracks * (tracks - 1) ~/ 2);
    expect(await db.db.query('index_tracks', limit: 1), isEmpty);
    expect(await db.db.query('index_runs', limit: 1), isEmpty);
    final sample = await db.track(
      const TrackRef('benchmark', 'track-00000000'),
    );
    expect(sample?.title, '合成歌曲 0');
    final tickRate = int.parse(env['SYLPHY_BENCH_TICKS_PER_SECOND']!);
    // Machine-readable result for the fixture launcher, not a timing assertion.
    final metrics = {
      'tracks': tracks,
      'wall_ms': wall.elapsedMicroseconds / 1000,
      'cpu_ms': cpuStart == null || cpuEnd == null
          ? null
          : (cpuEnd - cpuStart) * 1000 / tickRate,
      'rss_before_bytes': rssBefore,
      'rss_end_bytes': rssEnd,
      'process_peak_rss_bytes': peak,
      'disk_before_bytes': diskBefore,
      'disk_end_bytes': diskEnd,
      'vault_reads': vault.reads,
      if (streamGaps.isNotEmpty) ...{
        'stream_bytes': streamBytes,
        'stream_gap_samples': streamGaps.length,
        'stream_gap_p95_ms':
            streamGaps[(streamGaps.length * .95).ceil() - 1] / 1000,
        'stream_gap_max_ms': streamGaps.last / 1000,
      },
    };
    print('FNOS_BENCH_RESULT ${jsonEncode(metrics)}');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
