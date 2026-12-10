import 'dart:async';

typedef CoverRequestIsCurrent = bool Function();

/// One active operation at a time, with same-key requests sharing the result.
/// Work whose consumers have moved on won't start a decode or worker isolate.
class CoverWorkQueue<T> {
  final _pending = <String, _CoverWork<T>>{};
  _CoverWork<T>? _active;

  Future<T?> schedule(
    String key,
    CoverRequestIsCurrent isCurrent,
    Future<T?> Function() resolve,
  ) {
    if (!isCurrent()) return Future<T?>.value();
    _prune();
    final active = _active;
    if (active?.key == key) {
      active!.consumers.add(isCurrent);
      return active.result.future;
    }
    final work = _pending.putIfAbsent(key, () => _CoverWork(key, resolve));
    work.consumers.add(isCurrent);
    _startNext();
    return work.result.future;
  }

  void _prune() {
    _active?.prune();
    final expired = <String>[];
    for (final work in _pending.values) {
      work.prune();
      if (work.consumers.isEmpty) expired.add(work.key);
    }
    for (final key in expired) {
      _pending.remove(key)!.result.complete();
    }
  }

  void _startNext() {
    if (_active != null || _pending.isEmpty) return;
    _prune();
    if (_pending.isEmpty) return;
    final work = _pending.remove(_pending.keys.first)!;
    _active = work;
    unawaited(_execute(work));
  }

  Future<void> _execute(_CoverWork<T> work) async {
    try {
      work.result.complete(await work.resolve());
    } catch (_) {
      work.result.complete();
    } finally {
      _active = null;
      _startNext();
    }
  }
}

class _CoverWork<T> {
  _CoverWork(this.key, this.resolve);
  final String key;
  final Future<T?> Function() resolve;
  final result = Completer<T?>();
  final consumers = <CoverRequestIsCurrent>[];

  void prune() => consumers.removeWhere((isCurrent) => !isCurrent());
}
