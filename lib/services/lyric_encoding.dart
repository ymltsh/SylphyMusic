import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'gb18030_lyrics_data.dart';

/// Decode a raw lyric file. Never replace decoding failures with U+FFFD.
String decodeLyricBytes(List<int> bytes) {
  if (bytes.length > 1024 * 1024) {
    throw const FormatException('歌词文件不能超过 1 MiB');
  }
  String text;
  if (bytes.length >= 3 &&
      bytes[0] == 0xef &&
      bytes[1] == 0xbb &&
      bytes[2] == 0xbf) {
    text = utf8.decode(bytes.sublist(3));
  } else if (bytes.length >= 2 &&
      ((bytes[0] == 0xff && bytes[1] == 0xfe) ||
          (bytes[0] == 0xfe && bytes[1] == 0xff))) {
    text = _decodeUtf16(bytes, little: bytes[0] == 0xff);
  } else {
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      text = _decodeGb18030(bytes);
    }
  }
  return validateLyricText(text);
}

/// Keep Unicode supplied by JSON intact; don't guess a second encoding.
/// Invalid or previously replaced characters must not enter the cache.
String validateLyricText(String text) {
  for (final c in text.runes) {
    if ((c < 0x20 && c != 9 && c != 10 && c != 13) ||
        (c >= 0x7f && c <= 0x9f) ||
        (c >= 0xd800 && c <= 0xdfff) ||
        c == 0xfffd ||
        (c >= 0xfdd0 && c <= 0xfdef) ||
        (c & 0xffff) >= 0xfffe) {
      throw const FormatException('歌词包含无效字符');
    }
  }
  return text;
}

String _decodeUtf16(List<int> bytes, {required bool little}) {
  if (bytes.length.isOdd) throw const FormatException('歌词 UTF-16 字节不完整');
  int unit(int i) =>
      little ? bytes[i] | bytes[i + 1] << 8 : bytes[i] << 8 | bytes[i + 1];
  final out = StringBuffer();
  for (var i = 2; i < bytes.length; i += 2) {
    final c = unit(i);
    if (c >= 0xd800 && c <= 0xdbff) {
      if (i + 3 >= bytes.length) throw const FormatException('歌词 UTF-16 字符不完整');
      final low = unit(i + 2);
      if (low < 0xdc00 || low > 0xdfff) {
        throw const FormatException('歌词 UTF-16 字符无效');
      }
      out.writeCharCode(0x10000 + ((c - 0xd800) << 10) + low - 0xdc00);
      i += 2;
    } else {
      if (c >= 0xdc00 && c <= 0xdfff) {
        throw const FormatException('歌词 UTF-16 字符无效');
      }
      out.writeCharCode(c);
    }
  }
  return out.toString();
}

ByteData _table(String encoded) => ByteData.sublistView(
  Uint8List.fromList(zlib.decode(base64Decode(encoded))),
);
final _doubleByte = _table(gb18030LyricsDoubleByteData);
final _ranges = _table(gb18030LyricsRangeData);

int _fourByteScalar(int pointer) {
  var low = 0;
  var high = _ranges.lengthInBytes ~/ 12 - 1;
  while (low <= high) {
    final mid = (low + high) ~/ 2;
    final start = _ranges.getUint32(mid * 12, Endian.little);
    final end = _ranges.getUint32(mid * 12 + 4, Endian.little);
    if (pointer < start) {
      high = mid - 1;
    } else if (pointer > end) {
      low = mid + 1;
    } else {
      return _ranges.getUint32(mid * 12 + 8, Endian.little) + pointer - start;
    }
  }
  return 0;
}

String _decodeGb18030(List<int> bytes) {
  const failure = FormatException('无法识别歌词编码，请转换为 UTF-8');
  final out = StringBuffer();
  var hasCjk = false;
  for (var i = 0; i < bytes.length;) {
    final a = bytes[i++];
    if (a < 0x80) {
      out.writeCharCode(a);
      continue;
    }
    if (a < 0x81 || a > 0xfe || i == bytes.length) throw failure;
    final b = bytes[i++];
    int cp;
    if (b >= 0x30 && b <= 0x39) {
      if (i + 1 >= bytes.length) throw failure;
      final c = bytes[i++], d = bytes[i++];
      if (c < 0x81 || c > 0xfe || d < 0x30 || d > 0x39) throw failure;
      cp = _fourByteScalar(
        ((a - 0x81) * 10 + b - 0x30) * 1260 + (c - 0x81) * 10 + d - 0x30,
      );
    } else {
      if (b < 0x40 || b == 0x7f || b > 0xfe) throw failure;
      final index = (a - 0x81) * 190 + b - (b < 0x7f ? 0x40 : 0x41);
      cp = _doubleByte.getUint32(index * 4, Endian.little);
    }
    if (cp == 0) throw failure;
    if ((cp >= 0x3400 && cp <= 0x9fff) ||
        (cp >= 0xf900 && cp <= 0xfaff) ||
        (cp >= 0x20000 && cp <= 0x323af)) {
      hasCjk = true;
    }
    out.writeCharCode(cp);
  }
  // Without an encoding label these byte alphabets overlap. Don't reinterpret
  // a file with no Chinese-script evidence as GB18030.
  if (!hasCjk) throw failure;
  return out.toString();
}
