/// Android PCM output preference. Native playback owns persistence and
/// negotiation; this enum is the Flutter wire contract.
enum AudioOutputPrecision {
  auto,
  high,
  compatible;

  static AudioOutputPrecision parse(Object? value) =>
      values.firstWhere((mode) => mode.name == value, orElse: () => auto);
}

/// Positive evidence only: lossy or unknown audio must not be assumed to have
/// 16-bit integer decoder output.
bool isKnown16BitLossless(Map<String, dynamic> remote) {
  final streams = remote['MediaStreams'];
  final audio = streams is List
      ? streams.whereType<Map>().firstWhere(
          (stream) => stream['Type']?.toString().toLowerCase() == 'audio',
          orElse: () => const {},
        )
      : const {};
  final codec = (audio['Codec'] ?? remote['codec'] ?? '')
      .toString()
      .toLowerCase();
  final depth = int.tryParse(
    (audio['BitDepth'] ?? remote['bitDepth'] ?? '').toString(),
  );
  if (codec == 'pcm_s16le' || codec == 'pcm_s16be') {
    return depth == null || depth == 16;
  }
  final format = remote['format']?.toString().toLowerCase();
  return depth == 16 &&
      (codec == 'flac' ||
          codec == 'alac' ||
          (codec.isEmpty && format == 'flac'));
}
