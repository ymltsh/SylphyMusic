import 'dart:async';
import 'package:flutter/foundation.dart';
import 'plugin_host.dart';

/// A scoped invalidation is a hint, not a command or a rendered UI model.
class PluginUiUpdate {
  PluginUiUpdate(this.pluginId, this.session, Set<String> surfaces)
      : surfaces = Set.unmodifiable(surfaces);
  final String pluginId;
  final Object session;
  final Set<String> surfaces;
  bool matches(String plugin, Object? identity, String kind, String id) =>
      pluginId == plugin && identical(session, identity) &&
      surfaces.contains('$kind:$id');
}

class _Pending {
  _Pending(this.session);
  final Object session;
  final surfaces = <String>{};
  Timer? timer;
  void Function()? unregister;
}

/// Coalesce a bounded number of hints into at most two notifications per
/// second per session. No polling or provider invocation without a UI consumer.
class PluginUiInvalidations extends ChangeNotifier {
  PluginUiInvalidations({this.interval = const Duration(milliseconds: 500)});
  final Duration interval;
  final _pending = <PluginSession, _Pending>{};
  PluginUiUpdate? latest;
  bool _closed = false;

  void invalidate(PluginSession owner, Object session, String kind, String id) {
    if (_closed || !owner.active) throw const PluginException('cancelled');
    final pending = _pending.putIfAbsent(owner, () => _Pending(session));
    if (!identical(pending.session, session)) throw const PluginException('cancelled');
    if (pending.surfaces.length >= 32 && !pending.surfaces.contains('$kind:$id')) {
      throw const PluginException('busy');
    }
    pending.surfaces.add('$kind:$id');
    if (pending.timer != null) return;
    pending.unregister = owner.onRevoke(() => _remove(owner));
    pending.timer = Timer(interval, () {
      final entry = _pending[owner];
      if (!identical(entry, pending)) return;
      final update = PluginUiUpdate(owner.id, session, pending.surfaces);
      _remove(owner);
      if (_closed || !owner.active) return;
      latest = update;
      notifyListeners();
      // The signal must not retain a stopped runtime or replay to late views.
      latest = null;
    });
  }

  void _remove(PluginSession owner) {
    final pending = _pending.remove(owner);
    pending?.timer?.cancel();
    pending?.unregister?.call();
  }

  @override
  void dispose() {
    _closed = true;
    for (final owner in _pending.keys.toList()) { _remove(owner); }
    latest = null;
    super.dispose();
  }
}
