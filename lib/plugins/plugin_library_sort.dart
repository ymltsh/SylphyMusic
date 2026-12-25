import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../data/library_catalog.dart';
import 'plugin_extension_points.dart';
import 'plugin_service.dart';

/// A selected provider produces keys, never a SQL expression or row order.
/// SQLite deduplicates names; only bounded batches enter the guest.
class PluginLibrarySort {
  PluginLibrarySort({
    required this.catalog,
    required this.plugins,
    required this.onChanged,
  });

  final LibraryCatalog catalog;
  final PluginService plugins;
  final void Function() onChanged;
  static const _point = PluginExtensionPoint.librarySortKey;
  Timer? _timer;
  Future<void>? _task;
  int _epoch = 0;
  bool _closed = false;
  bool _started = false;
  bool _hasSelection = false;

  static const _names = '''
    SELECT t.title AS name FROM tracks t JOIN sources s ON s.id=t.source_id
      WHERE t.missing=0 AND s.enabled=1 AND t.title IS NOT NULL
    UNION
    SELECT t.artist FROM tracks t JOIN sources s ON s.id=t.source_id
      WHERE t.missing=0 AND s.enabled=1 AND t.artist IS NOT NULL
    UNION
    SELECT a.name FROM track_artists a JOIN tracks t
      ON t.source_id=a.source_id AND t.id=a.id
      JOIN sources s ON s.id=t.source_id
      WHERE t.missing=0 AND s.enabled=1
    UNION
    SELECT t.album FROM tracks t JOIN sources s ON s.id=t.source_id
      WHERE t.missing=0 AND s.enabled=1 AND t.album IS NOT NULL
  ''';

  void start() {
    if (_started || _closed) return;
    _started = true;
    plugins.extensionRevision.addListener(_selectionChanged);
    refresh();
  }

  void _selectionChanged() => refresh();

  void _setNamespace(String? namespace, {bool notify = true}) {
    if (catalog.customSortNamespace == namespace) return;
    catalog.customSortNamespace = namespace;
    if (notify) onChanged();
  }

  void refresh({bool notify = true}) {
    if (!_started || _closed) return;
    final active = plugins.hasActiveExtension(_point);
    if (!active && !_hasSelection) return;
    _hasSelection = active;
    _epoch++;
    _timer?.cancel();
    _timer = null;
    // Revoke the old order immediately. Use default ordering until ready.
    _setNamespace(null, notify: notify);
    plugins.librarySortStatus.value = PluginLibrarySortProgress(
      active ? PluginLibrarySortStatus.preparing : PluginLibrarySortStatus.idle,
    );
    if (active) _schedule();
  }

  void _schedule() {
    if (_closed || !_hasSelection) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), _startWork);
  }

  void _startWork() {
    _timer = null;
    if (_closed || _task != null || !_hasSelection) return;
    final epoch = _epoch;
    _task = _build(epoch).catchError((Object _) {
      // A failed or malformed result leaves the native catalog usable.
    }).whenComplete(() {
      _task = null;
      if (_closed) return;
      if (_epoch != epoch) {
        _schedule();
      } else if (_hasSelection && catalog.customSortNamespace == null) {
        final progress = plugins.librarySortStatus.value;
        plugins.librarySortStatus.value = PluginLibrarySortProgress(
          PluginLibrarySortStatus.failed,
          completed: progress.completed,
          total: progress.total,
        );
      }
    });
  }

  Future<void> _build(int epoch) async {
    final selected = plugins.selectedExtension(_point);
    if (selected == null || !plugins.hasActiveExtension(_point)) return;
    final revision = plugins.extensionRevision.value;
    bool current() => !_closed && epoch == _epoch &&
        revision == plugins.extensionRevision.value &&
        plugins.hasActiveExtension(_point);

    final namespace = sha256.convert(utf8.encode(jsonEncode([
      selected.id, selected.digest, selected.values,
    ]))).toString();
    final db = catalog.db.db;
    // Derived cache only; no changes to tracks, identities or source snapshots.
    await db.execute('CREATE TABLE IF NOT EXISTS catalog_sort_keys('
        'provider TEXT NOT NULL,name TEXT NOT NULL,sort_key TEXT,'
        'PRIMARY KEY(provider,name))');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_catalog_sort_pending '
        'ON catalog_sort_keys(provider,name) WHERE sort_key IS NULL');
    if (!current()) return;
    await db.transaction((tx) async {
      if (!current()) return;
      await tx.rawDelete('DELETE FROM catalog_sort_keys WHERE provider<>?', [namespace]);
      await tx.rawDelete(
        'DELETE FROM catalog_sort_keys WHERE provider=? AND name NOT IN ($_names)',
        [namespace],
      );
      await tx.rawInsert(
        'INSERT OR IGNORE INTO catalog_sort_keys(provider,name) '
        'SELECT ?,name FROM ($_names)',
        [namespace],
      );
    });

    if (!current()) return;
    // One aggregate query per build, not per batch. Cached keys count as
    // completed; the in-memory counter advances only after durable writes.
    final counts = (await db.rawQuery(
      'SELECT COUNT(*) AS total,COUNT(sort_key) AS completed '
      'FROM catalog_sort_keys WHERE provider=?',
      [namespace],
    )).single;
    if (!current()) return;
    final total = counts['total'] as int;
    var completed = counts['completed'] as int;
    void report(PluginLibrarySortStatus status) {
      if (!current()) return;
      plugins.librarySortStatus.value = PluginLibrarySortProgress(
        status, completed: completed, total: total,
      );
    }
    report(PluginLibrarySortStatus.preparing);
    final updates = Stopwatch()..start();

    while (current()) {
      final rows = await db.rawQuery(
        'SELECT name FROM catalog_sort_keys WHERE provider=? '
        'AND sort_key IS NULL ORDER BY name LIMIT 64',
        [namespace],
      );
      if (!current()) return;
      if (rows.isEmpty) {
        _setNamespace(namespace);
        report(PluginLibrarySortStatus.ready);
        return;
      }
      final names = rows.map((row) => row['name'] as String).toList();
      final keys = await _keys(names, current);
      if (keys == null || !current()) return;
      await db.transaction((tx) async {
        if (!current()) return;
        final batch = tx.batch();
        for (var i = 0; i < names.length; i++) {
          batch.update(
            'catalog_sort_keys',
            {'sort_key': keys[i]},
            where: 'provider=? AND name=?',
            whereArgs: [namespace, names[i]],
          );
        }
        await batch.commit(noResult: true);
      });
      if (!current()) return;
      completed += names.length;
      // Coalesce repaint updates for large libraries, keeping final counts exact.
      if (updates.elapsedMilliseconds >= 150 || completed == total) {
        report(PluginLibrarySortStatus.preparing);
        updates.reset();
      }
    }
  }

  Future<List<String>?> _keys(
    List<String> names,
    bool Function() current,
  ) async {
    if (!current()) return null;
    // Leave headroom in the shared one-MiB JSON bridge budget.
    if (utf8.encode(jsonEncode({'names': names})).length > 512 * 1024) {
      if (names.length == 1) return [names.single.toLowerCase()];
      final middle = names.length ~/ 2;
      final first = await _keys(names.sublist(0, middle), current);
      if (first == null) return null;
      final last = await _keys(names.sublist(middle), current);
      return last == null ? null : [...first, ...last];
    }
    // A busy guest returns null. Retry briefly without holding a transaction.
    for (var attempt = 0; attempt < 3 && current(); attempt++) {
      final raw = await plugins.invokeSelectedExtension(_point, {'names': names});
      if (!current()) return null;
      if (raw is List && raw.length == names.length &&
          raw.every((value) => value is String)) {
        return raw.cast<String>();
      }
      if (attempt < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    return null;
  }

  Future<void> shutdown() async {
    _closed = true;
    _epoch++;
    _timer?.cancel();
    if (_started) plugins.extensionRevision.removeListener(_selectionChanged);
    _setNamespace(null, notify: false);
    plugins.librarySortStatus.value = const PluginLibrarySortProgress(
      PluginLibrarySortStatus.idle,
    );
    await _task;
  }
}
