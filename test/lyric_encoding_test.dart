import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sylphy_music/services/lyric_encoding.dart';

void main() {
  test('UTF-8 and BOM preserve normal Unicode', () {
    const lyric = '[00:01.00]café 你好 🎵';
    expect(decodeLyricBytes(utf8.encode(lyric)), lyric);
    expect(decodeLyricBytes([0xef, 0xbb, 0xbf, ...utf8.encode(lyric)]), lyric);
    expect(validateLyricText('déjà vu – Español'), 'déjà vu – Español');
  });

  test('UTF-16 LE and BE with a valid surrogate pair', () {
    expect(
      decodeLyricBytes([0xff, 0xfe, 0x60, 0x4f, 0x3c, 0xd8, 0xb5, 0xdf]),
      '你🎵',
    );
    expect(
      decodeLyricBytes([0xfe, 0xff, 0x4f, 0x60, 0xd8, 0x3c, 0xdf, 0xb5]),
      '你🎵',
    );
  });

  test('GBK double byte and GB18030 supplementary four byte mapping', () {
    expect(decodeLyricBytes([0xc4, 0xe3, 0xba, 0xc3]), '你好');
    expect(
      decodeLyricBytes([0xc4, 0xe3, 0xba, 0xc3, 0x95, 0x32, 0x82, 0x36]),
      '你好𠀀',
    );
  });

  test('rejects malformed BOM payloads, controls and replacement markers', () {
    for (final bytes in <List<int>>[
      [0xef, 0xbb, 0xbf, 0xc4, 0xe3],
      [0xff, 0xfe, 0x41],
      [0xff, 0xfe, 0x3c, 0xd8],
      [0xfe, 0xff, 0xdc, 0x00],
      [0x81, 0x30, 0x81],
      [0xff],
      [0x41, 0],
      [0xef, 0xbf, 0xbd],
    ]) {
      expect(() => decodeLyricBytes(bytes), throwsFormatException);
    }
    expect(() => validateLyricText('歌�词'), throwsFormatException);
  });
}
