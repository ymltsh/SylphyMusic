part of 'sources.dart';

typedef _FnMusicPage = ({int? total, List<Map<String, dynamic>> entries});
const _fnCompatibilityPageSize = 200;
const _fnMinLargeLibrary = 5000;

class _FnMusicPageCheck {
  _FnMusicPageCheck(this.scope, this.size, this.maxPages);

  final String scope;
  final int size;
  final int maxPages;
  int received = 0;
  int? expectedTotal;

  /// A short (or empty first) page only completes a known total. For older
  /// servers without a total, accept an empty terminal page after full pages.
  bool accept(_FnMusicPage page) {
    final (:total, :entries) = page;
    if (total != null && expectedTotal != null && total != expectedTotal) {
      throw StateError('飞牛音乐${scope}总数在读取中变化');
    }
    expectedTotal ??= total;
    if (total != null && total > size * maxPages) {
      throw StateError('飞牛音乐${scope}总数超出安全上限');
    }
    if (entries.isEmpty) {
      if (expectedTotal == received ||
          (expectedTotal == null && received > 0)) {
        return true;
      }
      throw StateError('飞牛音乐${scope}分页意外提前结束');
    }
    received += entries.length;
    if (expectedTotal == received) return true;
    if ((expectedTotal != null && received > expectedTotal!) ||
        entries.length < size) {
      throw StateError('飞牛音乐${scope}不完整');
    }
    return false;
  }
}

/// Read-only fnOS Music integration (the built-in /music application).
///
/// Accounts belong to the Music application, not necessarily to the NAS OS.
/// A source is isolated by sourceId and uses the same protected credential
/// vault, staging index, loopback playback proxy, and cache as other adapters.
class FnMusicAdapter extends MusicAdapter {
  FnMusicAdapter(super.profile, this.vault);

  final AuthVault vault;
  final StrictTransport transport = StrictTransport();

  Uri _url(String path, [Map<String, String>? query]) =>
      appendPath(profile, 'api/v1/$path', query);

  Future<Map<String, String>> _headers() async {
    final token = await vault.read(profile.id, 'token');
    return {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Cookie': 'music-token=$token',
    };
  }

  Future<dynamic> _api(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool public = false,
    Map<String, String>? operationHeaders,
  }) async {
    final response = await transport.request(
      method,
      _url(path, query),
      headers: public
          ? const {'Accept': 'application/json'}
          : operationHeaders ?? await _headers(),
      body: body,
      retrySafe: method == 'GET',
    );
    final envelope =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final code = (envelope['code'] as num?)?.toInt() ?? -1;
    if (code != 0) {
      if (code == 99999 || code == 120001) {
        throw const HttpFailure(401, '飞牛音乐登录已失效，请重新验证');
      }
      throw StateError(
        '飞牛音乐请求失败（$code：${envelope['msg']?.toString() ?? '未知错误'}）',
      );
    }
    return envelope['data'];
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map<String, dynamic> ? value : <String, dynamic>{};

  int _int(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Future<void> login(String password) async {
    final config = _map(await _api('GET', 'sys/config', public: true));
    final data = _map(
      await _api(
        'POST',
        'user/password-login',
        public: true,
        body: {
          'username': profile.username,
          'password': sha256.convert(utf8.encode(password)).toString(),
          'deviceId': profile.id.replaceAll('-', ''),
        },
      ),
    );
    final token = data['userToken']?.toString() ?? '';
    if (token.isEmpty) throw StateError('飞牛音乐未返回登录令牌');
    await vault.write(profile.id, 'token', token);
    final serverId = config['serverGUID']?.toString() ?? '';
    if (serverId.isNotEmpty) {
      await vault.write(profile.id, 'serverId', serverId);
    }
    final user = _map(data['user']);
    final userId = user['guid']?.toString() ?? '';
    if (userId.isNotEmpty) {
      await vault.write(profile.id, 'userId', userId);
    }
    await validateConnection();
  }

  @override
  Future<void> validateConnection() async {
    final info = _map(await _api('GET', 'sys/config', public: true));
    final serverId = await vault.read(profile.id, 'serverId');
    if (serverId != null &&
        serverId.isNotEmpty &&
        info['serverGUID']?.toString() != serverId) {
      throw StateError('飞牛音乐服务器身份已变化，请添加独立来源');
    }
    final raw = _map(await _api('GET', 'user/me'));
    final user = raw['user'] is Map<String, dynamic>
        ? raw['user'] as Map<String, dynamic>
        : raw;
    final userId = await vault.read(profile.id, 'userId');
    if (userId != null &&
        userId.isNotEmpty &&
        user['guid']?.toString() != userId) {
      throw StateError('飞牛音乐账号身份不匹配，请添加独立来源');
    }
  }

  Track _track(Map<String, dynamic> value) {
    final album = _map(value['album']);
    final audio = _map(value['audioSpec']);
    final artists = (value['artists'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((e) => e['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    final guid = value['guid']?.toString() ?? '';
    final durationSeconds = _int(value['duration'] ?? audio['duration']);
    return Track(
      ref: TrackRef(profile.id, guid),
      title: value['title']?.toString() ?? '未知标题',
      artist: artists.isEmpty ? '未知艺术家' : artists.join(' / '),
      album: album['name']?.toString() ?? '',
      albumArtist: artists.isEmpty ? '' : artists.first,
      durationMs: durationSeconds * 1000,
      coverId: value['coverId']?.toString() ?? '',
      year: _int(value['year']),
      disc: _int(value['discNo']),
      number: _int(value['trackNo']),
      addedAtMs: libraryAddedUnixSecondsMillis(value['createdAt']),
      missing:
          value['accessStatus'] == 3 ||
          value['accessStatus'] == '3' ||
          value['isAudioFileDeleted'] == true ||
          value['audioFileDeleted'] == true,
      remote: {
        'size': audio['size'],
        'changed': value['updatedAt'],
        'format': audio['format']?.toString().toUpperCase(),
        'bitrate': audio['bitrate'],
        'sampleRate': audio['sampleRate'],
        'bitDepth': audio['bitDepth'],
        'coverUpdatedAt': value['updatedAt'],
      },
    );
  }

  Future<_FnMusicPage> _page(
    String path,
    int page,
    int size,
    Map<String, String> headers, {
    String? playlistId,
  }) async {
    final data = await _api(
      'GET',
      path,
      query: {
        'page': '$page',
        'size': '$size',
        if (playlistId != null) 'playlistGUID': playlistId,
      },
      operationHeaders: headers,
    );
    if (data is! Map<String, dynamic> || data['list'] is! List) {
      throw StateError('飞牛音乐分页响应无效');
    }
    final rawEntries = data['list'] as List;
    final rawTotal = data['total'];
    final total = rawTotal == null ? null : int.tryParse(rawTotal.toString());
    // Some implementations expose playlist headers as one complete list.
    // Accept it only with an exact total; detail and track pages stay bounded.
    final completePlaylistList =
        path == 'playlist/list' && page == 1 && total == rawEntries.length;
    if ((rawTotal != null && (total == null || total < 0)) ||
        (rawEntries.length > size && !completePlaylistList) ||
        rawEntries.any((item) => item is! Map<String, dynamic>)) {
      throw StateError('飞牛音乐分页数据无效');
    }
    return (total: total, entries: rawEntries.cast<Map<String, dynamic>>());
  }

  Future<_FnMusicPage> _libraryPage(
    int page,
    int size,
    Map<String, String> headers,
  ) => _page('track/list', page, size, headers);

  bool _sameTrackIds(
    List<Map<String, dynamic>> actual,
    int offset,
    List<Map<String, dynamic>> reference,
  ) {
    if (reference.length != _fnCompatibilityPageSize ||
        actual.length < offset + reference.length) {
      return false;
    }
    for (var i = 0; i < reference.length; i++) {
      final guid = reference[i]['guid'];
      if (guid is! String ||
          guid.trim().isEmpty ||
          actual[offset + i]['guid'] != guid) {
        return false;
      }
    }
    return true;
  }

  /// A server may cap returned rows but still calculate the offset using the
  /// requested size (or change the sorting). Check both sides of the first
  /// large-page boundary against the established 200-row path before staging.
  /// This is evidence for this scan, not a persistent capability flag.
  Future<({int size, _FnMusicPage first, _FnMusicPage? second})>
  _chooseLibraryPageSize(
    _FnMusicPage baseline,
    Future<_FnMusicPage> Function(int page, int size) read,
  ) async {
    const small = _fnCompatibilityPageSize;
    final total = baseline.total;
    if (total != null &&
        total >= _fnMinLargeLibrary &&
        baseline.entries.length == small) {
      for (final size in [1000, 600]) {
        _FnMusicPage first;
        _FnMusicPage second;
        try {
          first = await read(1, size);
          if (first.total != total ||
              first.entries.length != size ||
              !_sameTrackIds(first.entries, 0, baseline.entries)) {
            continue;
          }
          second = await read(2, size);
          if (second.total != total || second.entries.length != size) continue;
        } on HttpFailure catch (error) {
          // A speculative GET with unsupported parameters may be rejected.
          // Never hide authentication, rate-limit, or transport failures.
          if (error.status == 400 || error.status == 422) continue;
          rethrow;
        }
        final boundary = size ~/ small;
        final before = await read(boundary, small);
        final after = await read(boundary + 1, small);
        if (before.total == total &&
            after.total == total &&
            _sameTrackIds(first.entries, size - small, before.entries) &&
            _sameTrackIds(second.entries, 0, after.entries)) {
          return (size: size, first: first, second: second);
        }
      }
    }
    // The untouched compatibility first page is the beginning of a fresh
    // fixed-size walk; no speculative large page has been staged.
    return (size: small, first: baseline, second: null);
  }

  @override
  Stream<List<Track>> libraryPagesWithBudget(Future<void> Function()? beforeRequest) =>
      libraryPages(beforeRequest: beforeRequest);

  @override
  Stream<List<Track>> libraryPages({
    Future<void> Function()? beforeRequest,
  }) async* {
    // Scoped to this scan; reauthentication or another source never shares it.
    final headers = await _headers();
    Future<_FnMusicPage> read(int page, int size) async {
      if (beforeRequest != null) await beforeRequest();
      return _libraryPage(page, size, headers);
    }

    var size = _fnCompatibilityPageSize;
    _FnMusicPage? verifiedSecond;
    Future<_FnMusicPage> prepare() async {
      final baseline = await read(1, _fnCompatibilityPageSize);
      final result = await _chooseLibraryPageSize(baseline, read);
      size = result.size;
      verifiedSecond = result.second;
      return result.first;
    }

    var pending = prepare();
    await pending; // Resolve the fixed stride before validating/staging pages.
    const maxPages = 100000;
    final check = _FnMusicPageCheck('曲目索引', size, maxPages);
    var previousIds = <String>{};
    for (var page = 1; page <= maxPages; page++) {
      final data = await pending;
      final done = check.accept(data);
      final entries = data.entries;
      if (entries.isEmpty) return;
      final ids = <String>{};
      for (final entry in entries) {
        final id = entry['guid'];
        if (id is! String ||
            id.trim().isEmpty ||
            !ids.add(id) ||
            previousIds.contains(id)) {
          throw StateError('飞牛音乐返回重复或无身份曲目，旧索引已保留');
        }
      }
      // The staging unique index catches non-adjacent duplicates without
      // retaining every song identity in Dart.
      previousIds = ids;
      if (!done) {
        if (page == maxPages) {
          throw StateError('飞牛音乐索引页数超出安全上限');
        }
        // One network lookahead, while retaining the old 200-song SQLite
        // staging batch so an enlarged response never enlarges write bursts.
        pending = verifiedSecond == null
            ? read(page + 1, size)
            : Future.value(verifiedSecond);
        verifiedSecond = null;
        pending.ignore();
      }
      const stagingBatch = _fnCompatibilityPageSize;
      for (var start = 0; start < entries.length; start += stagingBatch) {
        final end = min(start + stagingBatch, entries.length);
        yield [for (var i = start; i < end; i++) _track(entries[i])];
      }
      if (done) return;
    }
  }

  @override
  Future<List<Track>> fetchLibrary() async {
    final tracks = <Track>[];
    await for (final page in libraryPages()) {
      tracks.addAll(page);
    }
    return tracks;
  }

  /// Cloud playlists can be browsed, but server-side writes are deliberately
  /// disabled: the remote mutation API does not guarantee duplicate ordering.
  @override
  Future<List<RemotePlaylist>> fetchPlaylists() async {
    const size = _fnCompatibilityPageSize;
    final headers = await _headers();
    final result = <RemotePlaylist>[];
    final ids = <String>{};
    const maxPages = 10000;
    final check = _FnMusicPageCheck('歌单列表', size, maxPages);
    for (var page = 1; page <= maxPages; page++) {
      final data = await _page('playlist/list', page, size, headers);
      final done = check.accept(data);
      for (final entry in data.entries) {
        final guid = entry['guid'];
        if (guid is! String || guid.trim().isEmpty || !ids.add(guid)) {
          throw StateError('飞牛音乐歌单身份重复或丢失');
        }
        result.add(
          RemotePlaylist(
            id: guid,
            name: entry['name']?.toString() ?? '',
            tracks: const [],
            readonly: true,
          ),
        );
      }
      if (done) return result;
    }
    throw StateError('飞牛音乐歌单页数超出安全上限');
  }

  @override
  Future<RemotePlaylist> fetchPlaylist(String id) async {
    const size = _fnCompatibilityPageSize;
    final headers = await _headers();
    final tracks = <String>[];
    const maxPages = 10000;
    final check = _FnMusicPageCheck('歌单曲目', size, maxPages);
    for (var page = 1; page <= maxPages; page++) {
      final data = await _page(
        'track/playlist-detail/list',
        page,
        size,
        headers,
        playlistId: id,
      );
      final done = check.accept(data);
      for (final entry in data.entries) {
        final guid = entry['guid'];
        if (guid is! String || guid.trim().isEmpty) {
          throw StateError('飞牛音乐歌单存在无身份曲目');
        }
        // Repeated songs are legal even across pages. A track GUID is not a
        // playlist entry ID, so never deduplicate the detail sequence by GUID.
        tracks.add(TrackRef(profile.id, guid).key);
      }
      if (done) {
        return RemotePlaylist(id: id, name: '', tracks: tracks, readonly: true);
      }
    }
    throw StateError('飞牛音乐歌单曲目页数超出安全上限');
  }

  @override
  Future<RemotePlaylist> createPlaylist(String name) async =>
      throw UnsupportedError('暂未开放飞牛音乐云歌单写入');

  @override
  Future<void> mutatePlaylist(
    RemotePlaylist before,
    List<String> desired,
  ) async => throw UnsupportedError('暂未开放飞牛音乐云歌单写入');

  @override
  Future<void> deletePlaylist(String id) async =>
      throw UnsupportedError('暂未开放飞牛音乐云歌单写入');

  @override
  Future<Uri> mediaUrl(Track track) async {
    if (track.missing) throw StateError('飞牛音乐源文件已失效');
    return _url('track/stream', {'guid': track.ref.id});
  }

  @override
  Future<Map<String, String>> mediaHeaders() async {
    final token = await vault.read(profile.id, 'token');
    if (token == null || token.isEmpty) {
      throw const HttpFailure(401, '飞牛音乐登录已失效，请重新验证');
    }
    return {'Cookie': 'music-token=$token'};
  }

  @override
  Future<Uri?> coverUrl(Track track) async {
    if (track.coverId.isEmpty) return null;
    return _url('static/cover', {
      'coverId': track.coverId,
      'size': '800',
      if (_int(track.remote['coverUpdatedAt']) > 0)
        't': '${_int(track.remote['coverUpdatedAt'])}',
    });
  }

  @override
  Future<String?> lyrics(Track track) async {
    final data = _map(
      await _api('GET', 'lyric/list', query: {'trackGUID': track.ref.id}),
    );
    final entries = (data['list'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (entries.isEmpty) return null;
    final preferred = data['preferred']?.toString();
    final lyric =
        entries.where((e) => e['guid']?.toString() == preferred).firstOrNull ??
        entries.first;
    final text = lyric['content'];
    return text is String ? validateLyricText(text) : null;
  }

  @override
  void close() => transport.close();
}
