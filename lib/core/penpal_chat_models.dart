import 'penpal_song_reference.dart';

class PenpalChatMessage {
  const PenpalChatMessage({
    required this.role,
    required this.content,
    this.id,
    this.createdAtMs = 0,
    this.songReferences = const [],
  });

  final int? id;
  final String role;
  final String content;
  final int createdAtMs;
  final List<PenpalSongReference> songReferences;

  factory PenpalChatMessage.fromRow(Map<String, Object?> row) =>
      PenpalChatMessage(
        id: row['id'] as int,
        role: row['role'] as String,
        content: row['content'] as String,
        createdAtMs: row['created_at_ms'] as int,
        songReferences: PenpalSongReference.decode(row['song_references']),
      );
}
