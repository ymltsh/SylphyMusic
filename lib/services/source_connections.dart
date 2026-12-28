import '../core/models.dart';
import '../data/app_db.dart';
import 'sources.dart';

class SourceConnections {
  SourceConnections(
    this.db,
    this.factory, {
    required this.onDisabled,
    required this.onEnabled,
  });
  final AppDb db;
  final AdapterFactory factory;
  final Future<void> Function(SourceProfile) onDisabled, onEnabled;
  final Map<String, Future<void>> _pending = {};
  final Map<String, MusicAdapter> _validators = {};
  bool _stopped = false;

  SourceProfile _enabled(SourceProfile source, bool enabled) => SourceProfile(
    id: source.id,
    name: source.name,
    kind: source.kind,
    url: source.url,
    username: source.username,
    remoteUserId: source.remoteUserId,
    enabled: enabled,
    lastSync: source.lastSync,
    webdavBasePath: source.webdavBasePath,
    webdavMaxDepth: source.webdavMaxDepth,
  );

  /// Save local presentation settings without logging in, rotating credentials
  /// or disrupting playback. A WebDAV scope change alone needs remote access.
  Future<bool> saveWithCurrentLogin(
    SourceProfile original, {
    required String name,
    required String url,
    required String basePath,
    required int maxDepth,
    required Future<void> Function() beforeScopeChange,
  }) async {
    final current = await db.source(original.id);
    if (_stopped ||
        current == null ||
        url != current.url ||
        current.url != original.url ||
        current.kind != original.kind ||
        current.username != original.username ||
        current.remoteUserId != original.remoteUserId ||
        current.webdavBasePath != original.webdavBasePath ||
        current.webdavMaxDepth != original.webdavMaxDepth) {
      throw StateError('连接已更改，请重新打开编辑页；新地址不能沿用现有登录');
    }
    final scopeChanged =
        current.kind == SourceKind.webdav &&
        (basePath != current.webdavBasePath ||
            maxDepth != current.webdavMaxDepth);
    if (scopeChanged) {
      final adapter = factory.create(
        SourceProfile(
          id: current.id,
          name: current.name,
          kind: current.kind,
          url: current.url,
          username: current.username,
          webdavBasePath: basePath,
          webdavMaxDepth: maxDepth,
        ),
      );
      try {
        await adapter.validateConnection();
      } on HttpFailure catch (error) {
        if (error.status == 401)
          throw const HttpFailure(401, '登录已失效，请选择“重新登录”后再保存');
        rethrow;
      } finally {
        adapter.close();
      }
      await beforeScopeChange();
    }
    if (_stopped) throw StateError('来源连接服务已关闭');
    final affected = await db.db.update(
      'sources',
      {
        'name': name.trim(),
        if (scopeChanged) 'webdav_base_path': basePath,
        if (scopeChanged) 'webdav_max_depth': maxDepth,
      },
      where:
          'id=? AND kind=? AND url=? AND username=? AND remote_user_id=? '
          'AND webdav_base_path=? AND webdav_max_depth=?',
      whereArgs: [
        current.id,
        current.kind.name,
        current.url,
        current.username,
        current.remoteUserId,
        current.webdavBasePath,
        current.webdavMaxDepth,
      ],
    );
    if (affected != 1) throw StateError('来源已被更改或移除，请重新打开编辑页');
    return scopeChanged;
  }

  Future<void> toggle(String id) {
    if (_stopped) throw StateError('来源连接服务已关闭');
    final existing = _pending[id];
    if (existing != null) return existing;
    final future = _toggle(id);
    _pending[id] = future;
    return future.whenComplete(() => _pending.remove(id));
  }

  Future<void> _toggle(String id) async {
    final source = await db.source(id);
    if (_stopped) throw StateError('来源连接服务已关闭');
    if (source == null) throw StateError('来源已移除');
    if (source.enabled) {
      // Reject new work before closing existing connections.
      final disabled = _enabled(source, false);
      await db.putSource(disabled);
      await onDisabled(disabled);
      return;
    }
    if (source.kind != SourceKind.local) {
      final adapter = factory.create(source);
      _validators[id] = adapter;
      try {
        await adapter.validateConnection();
      } finally {
        adapter.close();
        _validators.remove(id);
      }
    }
    if (_stopped) throw StateError('来源连接服务已关闭');
    final current = await db.source(id);
    if (_stopped) throw StateError('来源连接服务已关闭');
    if (current == null ||
        current.url != source.url ||
        current.username != source.username ||
        current.kind != source.kind ||
        current.remoteUserId != source.remoteUserId ||
        current.webdavBasePath != source.webdavBasePath ||
        current.webdavMaxDepth != source.webdavMaxDepth) {
      throw StateError('来源连接已变更，请重新操作');
    }
    final enabled = _enabled(current, true);
    await db.putSource(enabled);
    await onEnabled(enabled);
  }

  Future<void> shutdown() async {
    _stopped = true;
    for (final adapter in _validators.values.toList()) {
      adapter.close();
    }
    await Future.wait(
      _pending.values.toList().map(
        (future) => future.catchError((Object _) {}),
      ),
    );
  }
}
