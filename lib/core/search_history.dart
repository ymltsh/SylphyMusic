import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'root_contract.dart';
import '../data/app_db.dart';

@rootModule
class SearchHistory extends _RecentHistory<String> {
  SearchHistory(this.db);

  final AppDb db;
  static const _settingsKey = 'music_search_history';
  static const maxEntries = 20;

  Future<void> initialize() async {
    final saved = await db.setting(_settingsKey);
    if (saved == null) return;
    try {
      final decoded = jsonDecode(saved);
      if (decoded is! List) return;
      final seen = <String>{};
      _entries = decoded
          .whereType<String>()
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty && seen.add(value.toLowerCase()))
          .take(maxEntries)
          .toList();
    } on FormatException {
      // Invalid history must not prevent the music library from opening.
    }
  }

  Future<void> remember(String value) {
    final query = value.trim();
    if (query.isEmpty) return Future.value();
    return _queue(() async {
      if (_entries.isNotEmpty && _entries.first == query) return;
      await _write(
        [
          query,
          ..._entries.where((entry) => !_matches(entry, query)),
        ].take(maxEntries).toList(),
      );
    });
  }

  @override
  bool _matches(String entry, String query) =>
      entry.toLowerCase() == query.toLowerCase();

  @override
  Future<void> _persist(List<String> entries) =>
      db.setSetting(_settingsKey, jsonEncode(entries));
}

/// Serialized writes publish a new snapshot only after persistence succeeds.
@rootBase
abstract class _RecentHistory<T> extends ChangeNotifier {
  List<T> _entries = [];
  List<T> get entries => List.unmodifiable(_entries);
  bool _closed = false;
  Future<void> _pending = Future.value();
  bool _matches(T entry, T query);
  Future<void> _persist(List<T> entries);

  Future<void> remove(T query) => _queue(
    () => _write(_entries.where((entry) => !_matches(entry, query)).toList()),
  );

  Future<void> clear() => _queue(() => _write([]));

  Future<void> _write(List<T> entries) async {
    await _persist(entries);
    _entries = entries;
    if (!_closed) notifyListeners();
  }

  Future<void> _queue(Future<void> Function() action) {
    if (_closed) return Future.value();
    final result = _pending.then((_) => action());
    _pending = result.catchError((Object _) {});
    return result;
  }

  Future<void> shutdown() async {
    _closed = true;
    await _pending;
    dispose();
  }
}
