import 'dart:async';
import 'package:flutter/foundation.dart';
import 'plugin_host.dart';
import 'plugin_manager.dart';

typedef RootArgs = Map<String, Object?>;
typedef RootOriginal = Future<Object?> Function(RootArgs);

class RootMethod {
  RootMethod(this.parameters, this.type, this.original, {this.accept});
  final Map<String, Object> parameters;
  final String type;
  final RootOriginal original;
  final bool Function(Object?)? accept;

  bool valid(RootArgs a) =>
      a.length == parameters.length &&
      parameters.entries.every((p) {
        final value = a[p.key];
        return switch (p.value) {
          'String' => value is String,
          'bool' => value is bool,
          'int' => value is int,
          List values => values.contains(value),
          _ => false,
        };
      });
}

class _Grant {
  _Grant(this.session);
  final PluginSession session;
  final watches = <String, VoidCallback>{};
  late VoidCallback detach;
  void dispose() {
    detach();
    for (final stop in watches.values) {
      stop();
    }
    watches.clear();
  }
}

/// Only host-created adapters enter this registry. A grant is a revocable
/// capability bound to one live session, never a persisted registry bit.
class PluginRoot {
  PluginRoot(this.manager) {
    for (final op in ['discover', 'invoke', 'get', 'set', 'watch', 'unwatch']) {
      manager.host.register('root.$op', (call, args) async {
        final grant = _grants[call.session.id];
        if (grant == null || !identical(grant.session, call.session)) {
          throw const PluginException('permission_denied');
        }
        if (op == 'discover') {
          return {
            'methods': {
              for (final e in methods.entries)
                e.key: {
                  'parameters': e.value.parameters,
                  'returns': e.value.type,
                },
            },
            'state': {for (final key in readers.keys) key: writers[key]},
          };
        }
        final id = args['id'];
        if (id is! String) throw const PluginException('invalid_argument');
        if (op == 'invoke' || op == 'set') {
          final writer = writers[id];
          final method = methods[op == 'set' ? writer : id];
          if (method == null) throw const PluginException('unknown_method');
          final raw = op == 'set'
              ? {method.parameters.keys.single: args['value']}
              : args['args'] ?? <String, Object?>{};
          if (raw is! Map) throw const PluginException('invalid_argument');
          final a = raw.cast<String, Object?>();
          if (!method.valid(a)) throw const PluginException('invalid_argument');
          // Direct original call, never enqueue a callback to the caller.
          final result = await runZoned(
            () => method.original(a),
            zoneValues: {this: true},
          );
          call.checkActive();
          if (!_live(grant)) throw const PluginException('permission_denied');
          return result;
        }
        final read = readers[id];
        if (read == null) throw const PluginException('unknown_method');
        if (op == 'unwatch') {
          grant.watches.remove(id)?.call();
          return null;
        }
        if (op == 'watch' && !grant.watches.containsKey(id)) {
          final source = sources[id]!;
          if (!manager.hasHandler(call.session.id, 'hook', 'root.changed')) {
            throw const PluginException('handler_not_found');
          }
          var previous = read();
          late VoidCallback stop;
          void changed() {
            final next = read();
            if (next == previous ||
                (next is List &&
                    previous is List &&
                    listEquals(next, previous as List)))
              return;
            previous = next;
            unawaited(
              manager
                  .request(
                    call.session.id,
                    'hook',
                    'root.changed',
                    {'id': id, 'value': next},
                    stillValid: () =>
                        _live(grant) && identical(grant.watches[id], stop),
                  )
                  .then<void>((_) {}, onError: (Object _) {}),
            );
          }

          source.addListener(changed);
          stop = () => source.removeListener(changed);
          grant.watches[id] = stop;
        }
        return read();
      }, permission: 'host.root');
    }
    manager.host.rootAccess = (session) =>
        identical(_grants[session.id]?.session, session) && session.active;
  }

  final PluginManager manager;
  final methods = <String, RootMethod>{};
  final readers = <String, Object? Function()>{};
  final writers = <String, String>{};
  final sources = <String, Listenable>{};
  final _grants = <String, _Grant>{};
  bool _enabled = false;
  bool get enabled => _enabled;
  bool granted(String id) => _grants.containsKey(id);
  bool _live(_Grant g) =>
      g.session.active && identical(_grants[g.session.id], g);

  void enable(bool value) {
    _enabled = value;
    if (!value) {
      for (final id in _grants.keys.toList()) {
        revoke(id);
      }
    }
  }

  void grant(PluginSession session) {
    if (!_enabled ||
        !session.active ||
        !identical(session, manager.readySession(session.id))) {
      throw const PluginException('inactive_session');
    }
    revoke(session.id);
    final grant = _grants[session.id] = _Grant(session);
    grant.detach = session.onRevoke(() => revoke(session.id));
  }

  void revoke(String id) => _grants.remove(id)?.dispose();

  bool get active => _grants.isNotEmpty && Zone.current[this] != true;

  Future<Object?> intercept(String id, RootArgs input) {
    final method = methods[id]!;
    return runZoned(() async {
      final chain = _grants.values.toList();
      final clock = Stopwatch()..start();
      final used = <_Grant>{};
      var args = input;
      Object? value;
      Object? baseValue;
      var replaced = false;
      bool valid() => used.every(_live);
      for (final phase in ['before', 'replace', 'after']) {
        if (phase == 'after') {
          if (!valid()) {
            args = input;
            replaced = false;
            used.clear();
          }
          if (!replaced) value = await method.original(args);
          baseValue = value;
          used.clear();
        }
        for (final g in phase == 'after' ? chain.reversed : chain) {
          final plugin = g.session.id;
          final name = 'root.$phase.$id';
          final remaining = const Duration(milliseconds: 250) - clock.elapsed;
          if (remaining <= Duration.zero || !valid()) break;
          if (!_live(g) ||
              !manager.idle(plugin) ||
              !manager.hasHandler(plugin, 'hook', name))
            continue;
          var expired = false;
          try {
            final out = await manager
                .request(plugin, 'hook', name, {
                  'id': id,
                  'args': args,
                  if (phase == 'after') 'value': value,
                }, stillValid: () => !expired && _live(g))
                .timeout(remaining);
            if (!_live(g) || out == null) continue;
            if (out is! Map) throw const FormatException();
            if (phase == 'before') {
              final next = out['args'];
              if (next is! Map || !method.valid(next.cast<String, Object?>()))
                throw const FormatException();
              args = next.cast<String, Object?>();
            } else {
              if (phase == 'replace' && out['original'] == true) break;
              if (!out.containsKey('value') ||
                  !(method.accept?.call(out['value']) ??
                      (out['value'] == null))) {
                throw const FormatException();
              }
              value = out['value'];
              replaced = true;
            }
            used.add(g);
            if (phase == 'replace') break;
          } catch (_) {
            manager.diagnostics.add(plugin, 'warn', 'root_hook_rejected');
          } finally {
            expired = true;
          }
        }
      }
      return valid() ? value : baseValue;
    }, zoneValues: {this: true});
  }
}
