import 'dart:convert';

import '../core/models.dart';
import '../services/sources.dart';
import 'plugin_host.dart';

String sourceProviderHandler(String id) => 'source.provider.' + id;
final _providerId = RegExp(r'^[A-Za-z0-9_.-]{1,64}$');
final _pluginId = RegExp(r'^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$');

Map<String, String> parseSourceProviders(Object? raw, Set<String> permissions) {
  if (raw == null) return const {};
  if (raw is! Map || raw.length > 8 ||
      (raw.isNotEmpty && !permissions.contains('sources.provide'))) {
    throw const FormatException('插件音源声明或权限无效');
  }
  final result = <String, String>{};
  for (final entry in raw.entries) {
    final id = entry.key, label = entry.value;
    if (id is! String || !_providerId.hasMatch(id) || label is! String ||
        label.trim().isEmpty || label.length > 80 ||
        label.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const FormatException('插件音源标识无效');
    }
    result[id] = label;
  }
  return Map.unmodifiable(result);
}

String sourceProviderBinding(String pluginId, String providerId) =>
    'sylphy-plugin:$pluginId/$providerId';

({String pluginId, String providerId}) parseSourceProviderBinding(String value) {
  final parts = value.startsWith('sylphy-plugin:')
      ? value.substring('sylphy-plugin:'.length).split('/') : <String>[];
  if (parts.length != 2 || parts.first.length > 96 ||
      !_pluginId.hasMatch(parts.first) || !_providerId.hasMatch(parts.last)) {
    throw const PluginException('invalid_source_provider');
  }
  return (pluginId: parts.first, providerId: parts.last);
}

typedef PluginSourceRequest = Future<Object?> Function(
  String operation, Map<String, Object?> arguments, bool Function() isCurrent,
);

/// Read-only adapter: host owns source UUID, indexing, caching and transport.
/// Guest supplies a stable library/account identity on every response.
class PluginSourceAdapter extends MusicAdapter {
  PluginSourceAdapter(super.profile, this._request, this._sessionActive);
  final PluginSourceRequest _request;
  final bool Function() _sessionActive;
  bool _closed = false;
  Map<String, String> _headers = const {};

  bool get _valid => !_closed && _sessionActive();
  @override
  void checkReadActive() => _check();

  void _check() {
    if (!_valid) throw const PluginException('source_provider_unavailable');
  }

  String _string(Object? value, int max, {bool empty = false}) {
    if (value is! String || value.length > max ||
        (!empty && value.trim().isEmpty) ||
        value.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const PluginException('invalid_source_result');
    }
    return value;
  }

  int _integer(Object? value, int max) {
    if (value == null) return 0;
    if (value is! int || value < 0 || value > max) {
      throw const PluginException('invalid_source_result');
    }
    return value;
  }

  Future<Map> _call(String operation, [Map<String, Object?> args = const {}]) async {
    _check();
    final raw = await _request(operation, args, () => _valid);
    _check();
    if (raw is! Map) throw const PluginException('invalid_source_result');
    final identity = _string(raw['identity'], 256);
    if (profile.remoteUserId.isNotEmpty && profile.remoteUserId != identity) {
      throw const PluginException('source_identity_changed');
    }
    return raw;
  }

  Future<String> validateIdentity() async =>
      _string((await _call('validate'))['identity'], 256);

  @override
  Future<void> login(String password) async => throw UnsupportedError('请在插件管理添加音源');

  @override
  Future<void> validateConnection() async { await validateIdentity(); }

  Track _track(Object? raw) {
    if (raw is! Map) throw const PluginException('invalid_source_result');
    String optional(String field, int max) => raw[field] == null ? '' : _string(raw[field], max, empty: true);
    return Track(
      ref: TrackRef(profile.id, _string(raw['id'], 1024)),
      title: _string(raw['title'], 1024),
      artist: optional('artist', 1024), album: optional('album', 1024),
      albumArtist: optional('albumArtist', 1024),
      durationMs: _integer(raw['durationMs'], 2147483647),
      year: _integer(raw['year'], 9999),
      disc: _integer(raw['disc'], 100000),
      number: _integer(raw['number'], 100000),
      coverId: optional('coverId', 1024),
      remote: {
        if (raw['size'] != null) 'size': _integer(raw['size'], 9007199254740991),
        if (raw['revision'] != null) 'etag': _string(raw['revision'], 256),
        if (raw['contentType'] != null) 'contentType': _string(raw['contentType'], 128),
      },
    );
  }

  @override
  Stream<List<Track>> libraryPages() async* {
    String? cursor;
    final seen = <String>{};
    for (var page = 0; page < 10000; page++) {
      final raw = await _call('library', {'cursor': cursor, 'limit': 100});
      final items = raw['items'];
      if (items is! List || items.length > 100 || !raw.containsKey('nextCursor')) {
        throw const PluginException('invalid_source_result');
      }
      final tracks = items.map(_track).toList();
      if (tracks.map((track) => track.ref.id).toSet().length != tracks.length) {
        throw const PluginException('duplicate_track_id');
      }
      final next = raw['nextCursor'];
      if (next != null) {
        final value = _string(next, 512);
        if (tracks.isEmpty || !seen.add(value)) throw const PluginException('invalid_source_cursor');
        cursor = value;
      }
      _check();
      yield tracks;
      _check();
      if (next == null) return;
    }
    throw const PluginException('source_page_limit');
  }

  @override
  Future<List<Track>> fetchLibrary() async {
    final tracks = <Track>[];
    await for (final page in libraryPages()) { tracks.addAll(page); }
    return tracks;
  }

  Map<String, Object?> _reference(Track track) {
    if (track.ref.sourceId != profile.id) throw const PluginException('source_identity_changed');
    return {'id': track.ref.id};
  }

  Future<Uri?> _url(String operation, Track track) async {
    _headers = const {};
    final raw = await _call(operation, _reference(track));
    final value = raw['url'];
    if (value == null && operation == 'cover') return null;
    final uri = Uri.tryParse(_string(value, 8192));
    if (uri == null || !['http','https'].contains(uri.scheme) ||
        !uri.hasAuthority || uri.host.isEmpty || uri.userInfo.isNotEmpty || uri.hasFragment) {
      throw const PluginException('invalid_media_url');
    }
    final headers = raw['headers'] ?? const {};
    if (headers is! Map || headers.length > 24) throw const PluginException('invalid_media_headers');
    final result = <String, String>{};
    var bytes = 0;
    for (final entry in headers.entries) {
      final name = _string(entry.key, 64), text = _string(entry.value, 4096, empty: true);
      final lower = name.toLowerCase();
      if (!RegExp(r'^[A-Za-z0-9-]+$').hasMatch(name) ||
          ['host','range','connection','content-length','transfer-encoding',
           'accept-encoding','proxy-authorization','proxy-connection','upgrade',
           'te','trailer','keep-alive','expect'].contains(lower) || result.containsKey(lower)) {
        throw const PluginException('invalid_media_headers');
      }
      bytes += utf8.encode(name).length + utf8.encode(text).length;
      if (bytes > 8192) throw const PluginException('invalid_media_headers');
      result[lower] = text;
    }
    _check();
    _headers = Map.unmodifiable(result);
    return uri;
  }

  @override
  Future<Uri> mediaUrl(Track track) async => (await _url('media', track))!;
  @override
  Future<Uri?> coverUrl(Track track) => _url('cover', track);
  @override
  Future<Map<String, String>> mediaHeaders() async { _check(); return _headers; }
  @override
  Future<String?> lyrics(Track track) async {
    final raw = await _call('lyrics', _reference(track));
    final text = raw['text'];
    if (text == null) return null;
    if (text is! String || utf8.encode(text).length > 96 * 1024) {
      throw const PluginException('invalid_source_result');
    }
    return text;
  }

  @override
  Future<List<RemotePlaylist>> fetchPlaylists() async => const [];
  @override
  Future<RemotePlaylist> fetchPlaylist(String id) async => throw UnsupportedError('插件音源仅支持本地歌单');
  @override
  Future<RemotePlaylist> createPlaylist(String name) async => throw UnsupportedError('插件音源仅支持本地歌单');
  @override
  Future<void> mutatePlaylist(RemotePlaylist before, List<String> desired) async => throw UnsupportedError('插件音源仅支持本地歌单');
  @override
  Future<void> deletePlaylist(String id) async => throw UnsupportedError('插件音源仅支持本地歌单');
  @override
  void close() { _closed = true; _headers = const {}; }
}
