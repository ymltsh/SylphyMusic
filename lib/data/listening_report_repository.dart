import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../core/listening_report.dart';
import '../core/models.dart';
import '../core/recommendation_models.dart';
import 'app_db.dart';

/// Report aggregates are independent of recommendation retention and resets.
class ListeningReportRepository {
  ListeningReportRepository(this.database);
  final AppDb database;

  static const schema = [
    '''CREATE TABLE listening_daily_tracks(
      local_day TEXT NOT NULL,source_id TEXT NOT NULL,track_id TEXT NOT NULL,
      listened_ms INTEGER NOT NULL DEFAULT 0,play_count INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY(local_day,source_id,track_id))''',
    '''CREATE TABLE listening_hourly(
      local_day TEXT NOT NULL,local_hour INTEGER NOT NULL,source_id TEXT NOT NULL,
      listened_ms INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY(local_day,local_hour,source_id))''',
    '''CREATE TABLE listening_report_checkpoints(
      session_id TEXT PRIMARY KEY,source_id TEXT NOT NULL,updated_at_ms INTEGER NOT NULL,
      slices_json TEXT NOT NULL,counted INTEGER NOT NULL DEFAULT 0)''',
    'CREATE INDEX idx_report_checkpoint_time ON listening_report_checkpoints(updated_at_ms)',
  ];

  static Future<void> create(
    DatabaseExecutor tx, {
    bool importSessions = false,
  }) async {
    for (final sql in schema) {
      await tx.execute(sql);
    }
    if (importSessions) {
      await tx.execute('''INSERT INTO listening_daily_tracks
        SELECT local_day,source_id,track_id,SUM(listened_ms),SUM(qualified)
        FROM listening_sessions GROUP BY local_day,source_id,track_id''');
      await tx.execute('''INSERT INTO listening_hourly
        SELECT local_day,local_hour,source_id,SUM(listened_ms)
        FROM listening_sessions GROUP BY local_day,local_hour,source_id''');
    }
    await tx.insert('settings', {
      'key': 'listening_report_since',
      'value': localDay(DateTime.now()),
    });
    // Preserve a previous decision to stop collecting listening behavior.
    await tx.execute('''INSERT OR IGNORE INTO settings(key,value)
      SELECT 'listening_recording_enabled',value FROM settings
      WHERE key='recommendation_personalization_enabled' ''');
  }

  static Future<void> checkpoint(
    DatabaseExecutor tx, {
    required String sessionId,
    required TrackRef track,
    required int updatedAt,
    required Map<String, int> slices,
    required bool qualified,
    required String countDay,
  }) async {
    final rows = await tx.query(
      'listening_report_checkpoints',
      where: 'session_id=?',
      whereArgs: [sessionId],
      limit: 1,
    );
    final prior = rows.isEmpty ? null : rows.first;
    final old = prior == null
        ? <String, dynamic>{}
        : jsonDecode(prior['slices_json'] as String) as Map<String, dynamic>;
    for (final entry in slices.entries) {
      final delta = max(
        0,
        entry.value - ((old[entry.key] as num?)?.toInt() ?? 0),
      );
      if (delta == 0) continue;
      final parts = entry.key.split('/');
      await _daily(tx, parts[0], track, delta, 0);
      await tx.insert('listening_hourly', {
        'local_day': parts[0],
        'local_hour': int.parse(parts[1]),
        'source_id': track.sourceId,
        'listened_ms': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await tx.rawUpdate(
        '''UPDATE listening_hourly SET listened_ms=listened_ms+?
        WHERE local_day=? AND local_hour=? AND source_id=?''',
        [delta, parts[0], int.parse(parts[1]), track.sourceId],
      );
    }
    if (qualified && prior?['counted'] != 1) {
      await _daily(tx, countDay, track, 0, 1);
    }
    await tx.insert('listening_report_checkpoints', {
      'session_id': sessionId,
      'source_id': track.sourceId,
      'updated_at_ms': updatedAt,
      'slices_json': jsonEncode(slices),
      'counted': qualified || prior?['counted'] == 1 ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> _daily(
    DatabaseExecutor tx,
    String day,
    TrackRef track,
    int ms,
    int count,
  ) async {
    await tx.insert('listening_daily_tracks', {
      'local_day': day,
      'source_id': track.sourceId,
      'track_id': track.id,
      'listened_ms': 0,
      'play_count': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await tx.rawUpdate(
      '''UPDATE listening_daily_tracks SET
      listened_ms=listened_ms+?,play_count=play_count+?
      WHERE local_day=? AND source_id=? AND track_id=?''',
      [ms, count, day, track.sourceId, track.id],
    );
  }

  Future<void> clear() => database.db.transaction((tx) async {
    for (final table in [
      'listening_daily_tracks',
      'listening_hourly',
      'listening_report_checkpoints',
    ]) {
      await tx.delete(table);
    }
    await tx.update(
      'settings',
      {'value': localDay(DateTime.now())},
      where: 'key=?',
      whereArgs: ['listening_report_since'],
    );
  });

  Future<ListeningReport> load(
    ListeningRange range,
  ) => database.db.transaction((tx) async {
    final args = [localDay(range.start), localDay(range.end)];
    const filter = 'd.local_day>=? AND d.local_day<?';
    final totals = (await tx.rawQuery(
      '''SELECT COUNT(*) AS tracks,
      COALESCE(SUM(ms),0) AS ms,COALESCE(SUM(plays),0) AS plays FROM (
      SELECT source_id,track_id,SUM(listened_ms) AS ms,SUM(play_count) AS plays
      FROM listening_daily_tracks d WHERE $filter GROUP BY source_id,track_id)''',
      args,
    )).first;
    final ranking = await tx.rawQuery(
      '''SELECT d.source_id,d.track_id,
      SUM(d.listened_ms) AS report_ms,SUM(d.play_count) AS report_plays,
      t.*,s.enabled AS source_enabled FROM listening_daily_tracks d
      LEFT JOIN tracks t ON t.source_id=d.source_id AND t.id=d.track_id
      LEFT JOIN sources s ON s.id=d.source_id WHERE $filter
      GROUP BY d.source_id,d.track_id
      ORDER BY report_plays DESC,report_ms DESC,d.source_id,d.track_id LIMIT 10''',
      args,
    );
    final artists = await tx.rawQuery('''SELECT
      COALESCE(NULLIF(trim(t.artist),''),'未知歌手') AS name,
      SUM(d.listened_ms) AS ms,SUM(d.play_count) AS plays
      FROM listening_daily_tracks d LEFT JOIN tracks t
      ON t.source_id=d.source_id AND t.id=d.track_id WHERE $filter
      GROUP BY lower(COALESCE(NULLIF(trim(t.artist),''),'未知歌手'))
      ORDER BY plays DESC,ms DESC,name LIMIT 5''', args);
    final hour = range.period == ListeningPeriod.day;
    final key = range.period == ListeningPeriod.year
        ? 'substr(local_day,1,7)'
        : 'local_day';
    final series = await tx.rawQuery(
      hour
          ? '''SELECT local_hour AS bucket,SUM(listened_ms) AS ms FROM listening_hourly
        WHERE local_day>=? AND local_day<? GROUP BY local_hour'''
          : '''SELECT $key AS bucket,SUM(listened_ms) AS ms FROM listening_daily_tracks
        WHERE local_day>=? AND local_day<? GROUP BY $key''',
      args,
    );
    final values = {
      for (final row in series)
        row['bucket'].toString(): (row['ms'] as num).toInt(),
    };
    final buckets = <ListeningBucket>[];
    if (hour) {
      for (var h = 0; h < 24; h++) {
        buckets.add(ListeningBucket('$h', values['$h'] ?? 0));
      }
    } else if (range.period == ListeningPeriod.year) {
      for (var m = 1; m <= 12; m++) {
        final day = localDay(DateTime(range.start.year, m));
        buckets.add(ListeningBucket('$m', values[day.substring(0, 7)] ?? 0));
      }
    } else {
      for (
        var day = range.start;
        day.isBefore(range.end);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        buckets.add(ListeningBucket('${day.day}', values[localDay(day)] ?? 0));
      }
    }
    return ListeningReport(
      range: range,
      trackCount: (totals['tracks'] as num).toInt(),
      plays: (totals['plays'] as num).toInt(),
      listenedMs: (totals['ms'] as num).toInt(),
      buckets: buckets,
      tracks: [
        for (final row in ranking)
          ListeningRank(
            title: row['title'] as String? ?? '已不可用歌曲',
            artist: row['artist'] as String? ?? '未知歌手',
            plays: (row['report_plays'] as num).toInt(),
            listenedMs: (row['report_ms'] as num).toInt(),
            track: row['id'] == null ? null : Track.fromRow(row),
            playable: row['source_enabled'] == 1 && row['missing'] == 0,
          ),
      ],
      artists: [
        for (final row in artists)
          ListeningRank(
            title: row['name'] as String,
            artist: '',
            plays: (row['plays'] as num).toInt(),
            listenedMs: (row['ms'] as num).toInt(),
          ),
      ],
    );
  });
}
