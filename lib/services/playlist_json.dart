import 'dart:convert';
import 'dart:typed_data';

import '../core/models.dart';

class PlaylistJson {
  const PlaylistJson(this.name, this.tracks);

  static const _format = 'sylphy-music-playlist';
  static const _version = 1;
  static const _maxBytes = 16 * 1024 * 1024;

  final String name;
  final List<TrackRef> tracks;

  String get fileName {
    final safeName = name.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_');
    return '歌单-${String.fromCharCodes(safeName.runes.take(64))}.json';
  }

  Uint8List encode() {
    final bytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert({
        'format': _format,
        'version': _version,
        'name': name,
        'tracks': [
          for (final track in tracks)
            {'sourceId': track.sourceId, 'id': track.id},
        ],
      }),
    );
    _checkSize(bytes.length);
    return bytes;
  }

  static Future<PlaylistJson> read(Stream<List<int>> stream) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      _checkSize(bytes.length + chunk.length);
      bytes.add(chunk);
    }

    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes.takeBytes()));
    } on FormatException {
      throw const FormatException('无法读取歌单 JSON，请检查文件格式');
    }
    if (json is! Map<String, dynamic> ||
        json['format'] != _format ||
        json['version'] is! int ||
        json['version'] != _version) {
      throw const FormatException('请选择受支持的风灵音乐歌单 JSON');
    }
    final name = json['name'];
    final entries = json['tracks'];
    if (name is! String || name.trim().isEmpty || entries is! List) {
      throw const FormatException('歌单名称或曲目列表无效');
    }

    final tracks = <TrackRef>[];
    for (final entry in entries) {
      final source = entry is Map ? entry['sourceId'] : null;
      final id = entry is Map ? entry['id'] : null;
      if (source is! String || source.isEmpty || id is! String || id.isEmpty) {
        throw FormatException('第 ${tracks.length + 1} 个曲目引用无效');
      }
      tracks.add(TrackRef(source, id));
    }
    return PlaylistJson(name.trim(), tracks);
  }

  static void _checkSize(int size) {
    if (size > _maxBytes) {
      throw const FormatException('歌单 JSON 不能超过 16 MiB');
    }
  }
}
