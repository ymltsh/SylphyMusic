import '../lib/services/audio_output_precision.dart';

void check(bool condition, String label) {
  if (!condition) throw StateError(label);
}

void main() {
  for (final rate in [44100, 48000, 96000, 192000]) {
    for (final codec in [
      'flac',
      'alac',
      'pcm_s16le',
      'pcm_s24le',
      'pcm_s32le',
      'pcm_f32le',
      'mp3',
      'aac',
    ]) {
      for (final depth in [16, 24, 32]) {
        final known16 = isKnown16BitLossless({
          'MediaStreams': [
            {'Type': 'Video', 'Codec': 'other'},
            {
              'Type': 'Audio',
              'Codec': codec,
              'BitDepth': depth,
              'SampleRate': rate,
            },
          ],
        });
        check(
          known16 ==
              (depth == 16 && ['flac', 'alac', 'pcm_s16le'].contains(codec)),
          '$codec/$depth/$rate',
        );
      }
    }
  }
  check(!isKnown16BitLossless({}), 'unknown depth');
  check(!isKnown16BitLossless({'format': 'flac'}), 'unknown FLAC depth');
  check(isKnown16BitLossless({'format': 'flac', 'bitDepth': 16}), 'known FLAC');
  check(
    AudioOutputPrecision.parse('high') == AudioOutputPrecision.high,
    'high',
  );
  check(
    AudioOutputPrecision.parse('compatible') == AudioOutputPrecision.compatible,
    'compatible',
  );
  check(
    AudioOutputPrecision.parse(null) == AudioOutputPrecision.auto,
    'default',
  );
  print(
    'Audio output metadata policy PASS (96 codec/depth/rate cases + defaults)',
  );
}
