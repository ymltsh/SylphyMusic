import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/appearance.dart' show LibraryViewPreferences;
import '../core/player_layout.dart' show PlayerLayout;
import 'plugin_host.dart';
import 'plugin_manager.dart';
import 'plugin_root_value.dart';
import 'plugin_root_models_generated.dart';
import 'plugin_root_music.dart';
import 'plugin_music_api.dart';
import 'plugin_playback_target.dart';
import '../core/models.dart';
import '../data/app_db.dart';
import '../data/library_catalog.dart';

typedef RootArgs = Map<String, Object?>;
typedef RootOriginal = Future<Object?> Function(RootArgs);
typedef _Continuation = Future<Object?> Function();

class RootMethod {
  RootMethod(this.parameters, this.type, this.original, {this.accept});
  final Map<String, RootParameter> parameters;
  final String type;
  final RootOriginal original;
  final bool Function(Object?)? accept;
  bool accepts(Object? value) =>
      accept?.call(value) ?? (type == 'void' && value == null);

  RootArgs decode(RootArgs wire) {
    try {
      if (!parameters.keys.toSet().containsAll(wire.keys))
        throw const FormatException();
      final args = <String, Object?>{};
      for (final e in parameters.entries) {
        if (!e.value.optional && !wire.containsKey(e.key))
          throw const FormatException();
        args[e.key] = e.value.decode(
          wire.containsKey(e.key) ? wire[e.key] : e.value.fallback,
        );
      }
      return args;
    } catch (_) {
      throw const PluginException('invalid_argument');
    }
  }
}

class _Frame {
  final pending = <VoidCallback>{};
  bool closed = false;
  void flush() {
    closed = true;
    for (final send in pending) {
      send();
    }
    pending.clear();
  }
}

// A handle names a live slot, never a mutable Dart reference in JSON.
// Weak references ensure a removed template is not kept alive by its reader.
class _Handle {
  _Handle(this.id, this.index, Object value) : target = WeakReference(value);
  final String id;
  final int? index;
  final WeakReference<Object> target;
}

class _Grant {
  _Grant(this.session);
  final PluginSession session;
  final watches = <String, VoidCallback>{};
  final refresh = <String, VoidCallback>{};
  final handles = <String, _Handle>{};
  final originals = <String, _Continuation>{};
  late VoidCallback detach;
  void dispose() {
    detach();
    for (final stop in watches.values) {
      stop();
    }
    watches.clear();
    refresh.clear();
    handles.clear();
    originals.clear();
  }
}

class PluginRoot {
  PluginRoot(this.manager) {
    for (final op in [
      'discover',
      'invoke',
      'original',
      'get',
      'set',
      'watch',
      'unwatch',
      'open',
      'snapshot',
      'release',
    ]) {
      manager.host.register('root.$op', (call, args) async {
        final grant = _grants[call.session.id];
        if (grant == null || !identical(grant.session, call.session)) {
          throw const PluginException('permission_denied');
        }
        final result = await _perform(op, grant, args, call);
        call.checkActive();
        if (!_live(grant)) throw const PluginException('permission_denied');
        return RootMusic.project(result);
      }, permission: 'host.root');
    }
    manager.host.rootAccess = (session) =>
        identical(_grants[session.id]?.session, session) && session.active;
  }

  final PluginManager manager;
  final methods = <String, RootMethod>{};
  final _readers = <String, Object? Function()>{};
  final _objects = <String, Object? Function()>{};
  final _schemas = <String, Object>{};
  final _writers = <String, String>{};
  final _sources = <String, Listenable>{};

  void bind<T>(
    String id,
    Listenable source,
    T Function() read,
    RootValue<T> type, {
    String? writer,
  }) {
    _readers[id] = () => type.encode(read());
    _objects[id] = read;
    _schemas[id] = type.schema;
    _sources[id] = source;
    if (writer != null) _writers[id] = writer;
  }

  Object? _at(String id, int? index) {
    final obj = _objects[id]?.call();
    if (index == null) return obj;
    return obj is List && index >= 0 && index < obj.length ? obj[index] : null;
  }

  Object _snapshot(_Grant grant, Object? key) {
    final handle = grant.handles[key];
    final obj = handle?.target.target;
    if (handle == null ||
        obj == null ||
        !identical(obj, _at(handle.id, handle.index))) {
      grant.handles.remove(key);
      throw const PluginException('stale_handle');
    }
    if (obj is PlayerLayout) return obj.toJson();
    return RootModels.libraryViewPreferencesCodec.encode(
      obj as LibraryViewPreferences,
    )!;
  }

  AppDb? musicDb;
  PluginPlaybackTarget? target;

  bool hooked(String id) =>
      active &&
      _grants.keys.any(
        (plugin) => const [
          'before',
          'replace',
          'after',
        ].any((phase) => manager.hasHandler(plugin, 'hook', 'root.$phase.$id')),
      );

  // Bind commands to the same target selected when the UI issued them.
  void Function() _guard(String id) {
    if (!id.startsWith('PluginPlaybackTarget.')) return () {};
    final player = target!;
    final epoch = player.targetEpoch, queue = player.queueEpoch;
    final tracks = player.snapshot.tracks;
    final indexed =
        id.endsWith('.jumpTo') ||
        id.endsWith('.removeAt') ||
        id.endsWith('.queueEntry');
    return () {
      if (epoch != player.targetEpoch ||
          player.switching ||
          indexed &&
              (player.remote
                  ? queue != player.queueEpoch
                  : !identical(tracks, player.snapshot.tracks))) {
        throw const PluginException('target_changed');
      }
    };
  }

  Future<void> _validate(
    String id,
    RootArgs decoded,
    void Function() check,
  ) async {
    final playable = id.startsWith('PluginPlaybackTarget.');
    if (!playable && !id.startsWith('LocalPlaylistActions.')) return;
    final refs = <TrackRef>[];
    for (final item in decoded.values) {
      if (item is TrackRef) refs.add(item);
      if (item is List<TrackRef>) refs.addAll(item);
    }
    if (playable && decoded.containsKey('start')) {
      final start = decoded['start'] as int;
      if (start < 0 || start >= refs.length)
        throw const PluginException('invalid_argument');
    }
    final index = decoded['index'];
    if (playable && index is int) {
      if (index < 0 || index >= target!.queueLength)
        throw const PluginException('invalid_argument');
    }
    if (refs.isNotEmpty)
      await validatePluginTracks(
        musicDb!,
        refs,
        playable: playable,
        checkActive: check,
      );
    check();
  }

  Future<Object?> _perform(
    String op,
    _Grant grant,
    RootArgs args,
    PluginCall call,
  ) async {
    if (op == 'discover') {
      return {
        'methods': {
          for (final e in methods.entries)
            e.key: {
              'parameters': {
                for (final p in e.value.parameters.entries)
                  p.key: p.value.schema,
              },
              'optional': {
                for (final p in e.value.parameters.entries)
                  if (p.value.optional) p.key: p.value.fallback,
              },
              'returns': e.value.type,
            },
        },
        'state': {for (final key in _readers.keys) key: _writers[key]},
        'stateTypes': _schemas,
      };
    }
    if (op == 'original') {
      final original = grant.originals[args['token']];
      if (original == null) throw const PluginException('expired_original');
      return original();
    }
    if (op == 'snapshot') return _snapshot(grant, args['handle']);
    if (op == 'release') return grant.handles.remove(args['handle']) != null;
    final id = args['id'];
    if (id is! String) throw const PluginException('invalid_argument');
    if (op == 'invoke' || op == 'set') {
      final method = methods[op == 'set' ? _writers[id] : id];
      if (method == null) throw const PluginException('unknown_method');
      final raw = op == 'set'
          ? {method.parameters.keys.single: args['value']}
          : args['args'] ?? <String, Object?>{};
      if (raw is! Map) throw const PluginException('invalid_argument');
      final wire = raw.cast<String, Object?>().map(
        (key, value) => MapEntry(
          key,
          value is Map && value.length == 1 && value.containsKey('rootHandle')
              ? _snapshot(grant, value['rootHandle'])
              : value,
        ),
      );
      final decoded = method.decode(wire);
      final methodId = op == 'set' ? _writers[id]! : id;
      final guard = _guard(methodId);
      void check() {
        call.checkActive();
        if (!_live(grant)) throw const PluginException('permission_denied');
        guard();
        if (methodId.startsWith('PluginPlaybackTarget.') &&
            target?.selectedPluginId == grant.session.id)
          throw const PluginException('busy');
      }

      check();
      await _validate(methodId, decoded, check);
      check();
      final result = await runZoned(
        () => method.original(decoded),
        zoneValues: {this: true},
      );
      _refreshWriters(op == 'set' ? _writers[id]! : id);
      return result;
    }
    final read = _readers[id];
    if (read == null) throw const PluginException('unknown_method');
    if (op == 'open') {
      final index = args['index'];
      if (index != null && index is! int)
        throw const PluginException('invalid_argument');
      final obj = _at(id, index as int?);
      if (obj == null ||
          (obj is! PlayerLayout && obj is! LibraryViewPreferences)) {
        throw const PluginException('invalid_argument');
      }
      grant.handles.removeWhere(
        (_, h) =>
            h.target.target == null ||
            !identical(h.target.target, _at(h.id, h.index)),
      );
      for (final entry in grant.handles.entries) {
        if (entry.value.id == id && entry.value.index == index)
          return entry.key;
      }
      final key = const Uuid().v4();
      grant.handles[key] = _Handle(id, index, obj);
      return key;
    }
    if (op == 'unwatch') {
      grant.watches.remove(id)?.call();
      return null;
    }
    if (op == 'watch' && !grant.watches.containsKey(id)) {
      final source = _sources[id]!;
      final plugin = grant.session.id;
      if (!manager.hasHandler(plugin, 'hook', 'root.changed'))
        throw const PluginException('handler_not_found');
      var previous = read();
      late VoidCallback stop;
      bool valid() => _live(grant) && identical(grant.watches[id], stop);
      void send() {
        if (!valid()) return;
        final next = read();
        if (const DeepCollectionEquality().equals(next, previous)) return;
        previous = next;
        unawaited(
          manager
              .request(plugin, 'hook', 'root.changed', {
                'id': id,
                'value': next,
              }, stillValid: valid)
              .then<void>((_) {}, onError: (Object _) {}),
        );
      }

      void changed() {
        final frame = Zone.current[this];
        if (frame is _Frame && !frame.closed) {
          frame.pending.add(send);
        } else {
          send();
        }
      }

      source.addListener(changed);
      grant.refresh[id] = changed;
      stop = () {
        source.removeListener(changed);
        grant.refresh.remove(id);
      };
      grant.watches[id] = stop;
    }
    return read();
  }

  // Some domain setters persist silently. Notify only their own subscribers.
  void _refreshWriters(String method) {
    for (final entry in _writers.entries) {
      if (entry.value != method) continue;
      for (final g in _grants.values) {
        g.refresh[entry.key]?.call();
      }
    }
  }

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

  bool get active =>
      _grants.isNotEmpty &&
      Zone.current[this] == null &&
      Zone.current[PluginCall] != true;

  Future<Object?> intercept(String id, RootArgs input, _Continuation native) {
    final frame = _Frame();
    return runZoned(() async {
      try {
        return await _chain(id, input, native);
      } finally {
        frame.flush();
      }
    }, zoneValues: {this: frame});
  }

  Future<Object?> _chain(
    String id,
    RootArgs input,
    _Continuation native,
  ) async {
    final method = methods[id]!;
    final guard = _guard(id);
    final chain = _grants.values
        .where(
          (g) =>
              !id.startsWith('PluginPlaybackTarget.') ||
              target?.selectedPluginId != g.session.id,
        )
        .toList();
    final clock = Stopwatch()..start();
    final used = <_Grant>{};
    bool valid() => used.every(_live);
    var args = input;
    RootArgs? decoded;
    Future<Object?>? started;
    Object? value;
    // Bind to the intercepted call's zone, even when resumed by the JS
    // transport. A timeout, invalid result or retry reuses the same Future.
    final original = Zone.current.bindCallback<Future<Object?>>(() {
      return started ??= Future<Object?>.sync(() {
        guard();
        if (!valid() || decoded == null) return native();
        return method.original(decoded!);
      });
    });

    Future<Map?> dispatch(_Grant g, String phase) async {
      final plugin = g.session.id;
      final name = 'root.$phase.$id';
      final remaining = const Duration(milliseconds: 250) - clock.elapsed;
      if (!_live(g) ||
          !valid() ||
          remaining <= Duration.zero ||
          !manager.hasHandler(plugin, 'hook', name))
        return null;
      final token = phase == 'replace' ? const Uuid().v4() : null;
      var expired = false;
      bool current() => !expired && _live(g) && valid();
      if (token != null) {
        g.originals[token] = () {
          if (!current()) throw const PluginException('expired_original');
          return original();
        };
      }
      try {
        final out = await manager
            .request(plugin, 'hook', name, {
              'id': id,
              'args': args,
              if (token != null) 'token': token,
              if (phase == 'after') 'value': RootMusic.project(value),
            }, stillValid: current)
            .timeout(remaining);
        if (!current() || out == null) return null;
        if (out is! Map) throw const FormatException();
        return out;
      } catch (_) {
        manager.diagnostics.add(plugin, 'warn', 'root_hook_rejected');
        return null;
      } finally {
        expired = true;
        if (token != null) g.originals.remove(token);
      }
    }

    for (final g in chain) {
      final out = await dispatch(g, 'before');
      if (out == null || !_live(g)) continue;
      try {
        final next = (out['args'] as Map).cast<String, Object?>();
        final candidate = method.decode(next);
        if (id == 'LibraryCatalog.page') {
          final q = candidate['query'] as CatalogQuery;
          final base = input['query'] as Map;
          if (candidate['limit'] != input['limit'] ||
              candidate['offset'] != input['offset'] ||
              q.view != base['view'] ||
              q.blocked != base['blocked'] ||
              q.sourceId != base['sourceId'] ||
              q.groupKind != base['groupKind'] ||
              q.groupKey != base['groupKey'] ||
              q.namedAlbumsOnly != base['namedAlbumsOnly'])
            throw const FormatException();
        }
        await _validate(id, candidate, () {
          guard();
          if (!_live(g) || !valid()) throw const PluginException('cancelled');
        });
        if (!_live(g) || !valid()) continue;
        decoded = candidate;
        args = next;
        used.add(g);
      } catch (_) {
        manager.diagnostics.add(g.session.id, 'warn', 'root_hook_rejected');
      }
    }
    _Grant? replacement;
    for (final g in chain) {
      final out = await dispatch(g, 'replace');
      if (out != null && _live(g)) {
        if (out['original'] == true) break;
        if (out.containsKey('value') && method.accepts(out['value'])) {
          replacement = g;
          value = out['value'];
          break;
        }
        manager.diagnostics.add(g.session.id, 'warn', 'root_hook_rejected');
      }
      if (started != null) break;
    }
    if (!valid() && started == null) {
      args = input;
      decoded = null;
      replacement = null;
    }
    // Native work has its own lifetime. A timed out guest must not cause
    // a duplicate write or turn a failed original into a successful call.
    clock.stop();
    if (started != null || replacement == null || !_live(replacement)) {
      final result = await original();
      _refreshWriters(id);
      if (replacement == null || !_live(replacement) || !valid())
        value = result;
    }
    clock.start();
    used.clear();
    final base = value;
    for (final g in chain.reversed) {
      final out = await dispatch(g, 'after');
      if (out == null || !_live(g)) continue;
      if (value is CatalogPage && out.containsKey('order')) {
        try {
          value = RootMusic.reorder(value, out['order']);
          used.add(g);
        } catch (_) {
          manager.diagnostics.add(g.session.id, 'warn', 'root_hook_rejected');
        }
      } else if (out.containsKey('value') && method.accepts(out['value'])) {
        value = out['value'];
        used.add(g);
      } else {
        manager.diagnostics.add(g.session.id, 'warn', 'root_hook_rejected');
      }
    }
    return valid() ? value : base;
  }
}
