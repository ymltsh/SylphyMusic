import 'dart:convert';

import 'models.dart';

/// A snapshot of a song explicitly shared with a penpal.
class PenpalSongReference {
  const PenpalSongReference({
    required this.ref,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    required this.lyrics,
  });

  final TrackRef ref;
  final String title, artist, album, lyrics;
  final int durationMs;

  String get label => artist.isEmpty ? title : '$title · $artist';

  // Only these fields are sent to the model. The local identity can contain a
  // file path or source-specific ID and stays in the saved message.
  Map<String, Object> asContext() => {
    'title': title,
    if (artist.isNotEmpty) 'artist': artist,
    if (album.isNotEmpty) 'album': album,
    if (durationMs > 0) 'duration_ms': durationMs,
    if (lyrics.isNotEmpty) 'lyrics': lyrics,
  };

  static String encode(List<PenpalSongReference> songs) => jsonEncode([
    for (final song in songs)
      {
        'source_id': song.ref.sourceId,
        'track_id': song.ref.id,
        ...song.asContext(),
      },
  ]);

  static List<PenpalSongReference> decode(Object? value) {
    if (value is! String || value == '[]') return const [];
    try {
      final rows = jsonDecode(value);
      if (rows is! List) return const [];
      return List.unmodifiable([
        for (final row in rows)
          if (row case {
            'source_id': final String source,
            'track_id': final String id,
            'title': final String title,
          })
            PenpalSongReference(
              ref: TrackRef(source, id),
              title: title,
              artist: row['artist'] is String ? row['artist'] as String : '',
              album: row['album'] is String ? row['album'] as String : '',
              durationMs: row['duration_ms'] is int
                  ? row['duration_ms'] as int
                  : 0,
              lyrics: row['lyrics'] is String ? row['lyrics'] as String : '',
            ),
      ]);
    } on FormatException {
      return const [];
    }
  }

  static String journalEvidence(
    String message,
    List<PenpalSongReference> songs,
  ) => songs.isEmpty
      ? message
      : [
          if (message.isNotEmpty) message,
          '用户引用的歌曲：${songs.map((song) => song.label).join('、')}',
        ].join('\n');
}
