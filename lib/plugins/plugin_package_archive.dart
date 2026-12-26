import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;

/// A ZIP container with stored entries only. Images are already compressed.
/// No extraction, expansion, ZIP64, encryption, data descriptors or OS paths.
const pluginPackageLimit = 16 * 1024 * 1024;
const pluginAssetLimit = 8 * 1024 * 1024;

bool isPluginAssetPath(String path) =>
    path.startsWith('assets/') && path.length <= 1024 &&
    !path.contains(RegExp(r'[\x00-\x1f\x7f\\:]')) &&
    path.split('/').every((part) => part.isNotEmpty && part != '.' && part != '..');

Map<String, Uint8List> readPluginArchive(Uint8List bytes) {
  Never invalid() => throw const FormatException('不支持或损坏的插件包（需要新版 ZIP 插件）');
  if (bytes.length < 22 || bytes.length > pluginPackageLimit) invalid();
  final data = ByteData.sublistView(bytes);
  int u16(int i) => data.getUint16(i, Endian.little);
  int u32(int i) => data.getUint32(i, Endian.little);
  final end = bytes.length - 22;
  if (u32(end) != 0x06054b50 || u16(end + 4) != 0 ||
      u16(end + 6) != 0 || u16(end + 8) != u16(end + 10) ||
      u16(end + 20) != 0) invalid();
  final count = u16(end + 10);
  final central = u32(end + 16);
  if (central + u32(end + 12) != end || central > end) invalid();

  final entries = <String, Uint8List>{};
  final ranges = <(int, int)>[];
  var cursor = central;
  for (var i = 0; i < count; i++) {
    if (cursor + 46 > end || u32(cursor) != 0x02014b50) invalid();
    final flags = u16(cursor + 8);
    final crc = u32(cursor + 16);
    final size = u32(cursor + 24);
    final nameSize = u16(cursor + 28);
    final extraSize = u16(cursor + 30);
    final commentSize = u16(cursor + 32);
    final local = u32(cursor + 42);
    final next = cursor + 46 + nameSize + extraSize + commentSize;
    // Reject symlinks and special Unix files as well as directory entries.
    final mode = u32(cursor + 38) >> 16;
    final fileType = mode & 0xf000;
    if ((flags & ~0x800) != 0 || u16(cursor + 10) != 0 ||
        u32(cursor + 20) != size || u16(cursor + 34) != 0 ||
        next > end || size > pluginAssetLimit ||
        (fileType != 0 && fileType != 0x8000) ||
        local + 30 > central || u32(local) != 0x04034b50) invalid();
    final name = utf8.decode(bytes.sublist(cursor + 46, cursor + 46 + nameSize));
    if ((name != 'manifest.json' && name != 'main.js' && !isPluginAssetPath(name)) ||
        entries.containsKey(name)) invalid();
    final localNameSize = u16(local + 26);
    final start = local + 30 + localNameSize + u16(local + 28);
    if (u16(local + 6) != flags || u16(local + 8) != 0 ||
        u32(local + 14) != crc || u32(local + 18) != size ||
        u32(local + 22) != size || localNameSize != nameSize ||
        start + size > central ||
        utf8.decode(bytes.sublist(local + 30, local + 30 + localNameSize)) != name) invalid();
    final content = Uint8List.sublistView(bytes, start, start + size);
    if (getCrc32(content) != crc) invalid();
    entries[name] = content;
    ranges.add((local, start + size));
    cursor = next;
  }
  if (cursor != end || !entries.containsKey('manifest.json') ||
      !entries.containsKey('main.js')) invalid();
  ranges.sort((a, b) => a.$1.compareTo(b.$1));
  var boundary = 0;
  for (final range in ranges) {
    if (range.$1 != boundary) invalid();
    boundary = range.$2;
  }
  if (boundary != central) invalid();
  return entries;
}
