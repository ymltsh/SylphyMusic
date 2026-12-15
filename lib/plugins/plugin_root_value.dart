import 'dart:convert';

import 'package:flutter/material.dart' show Color;

import '../core/appearance.dart';
import '../core/player_layout.dart';

/// Type checks apply both to plugin calls and hook edits. Only decoded
/// values reach the typed adapter. The wire format never carries a Dart object.
class RootValue<T> {
  const RootValue(this.schema, this.decode, this.encode);
  final Object schema;
  final T Function(Object?) decode;
  final Object? Function(T) encode;

  RootValue<T?> get nullable => RootValue<T?>(
    {'nullable': schema},
    (v) => v == null ? null : decode(v),
    (v) => v == null ? null : encode(v),
  );

  RootValue<List<T>> get list => RootValue<List<T>>(
    {'list': schema},
    (v) => (v as List).map(decode).toList(),
    (v) => v.map(encode).toList(),
  );

  RootValue<Map<String, T>> get map => RootValue<Map<String, T>>(
    {'map': schema},
    (v) => (v as Map).map((k, e) => MapEntry(k as String, decode(e))),
    (v) => v.map((k, e) => MapEntry(k, encode(e))),
  );

  static RootValue<T> scalar<T>(String name) =>
      RootValue<T>(name, (v) => v as T, (v) => v);
  static RootValue<T> enumeration<T extends Enum>(List<T> values) =>
      RootValue<T>(
        values.map((e) => e.name).toList(),
        (v) => values.byName(v as String),
        (v) => v.name,
      );

  static final integer = scalar<int>('int');
  static final boolean = scalar<bool>('bool');
  static final string = scalar<String>('String');
  static final decimal = RootValue<double>('double', (v) {
    final n = (v as num).toDouble();
    if (!n.isFinite) throw const FormatException();
    return n;
  }, (v) => v);
  static final color = RootValue<Color>('argb32', (v) {
    if (v is! int || v < 0 || v > 0xffffffff) throw const FormatException();
    return Color(v);
  }, (v) => v.toARGB32());
  static final layout = RootValue<PlayerLayout>(
    'PlayerLayout',
    (v) => PlayerLayout.decode(jsonEncode(v)),
    (v) => v.toJson(),
  );
  static final view = RootValue<LibraryViewPreferences>(
    'LibraryViewPreferences',
    (v) {
      if (v is! Map ||
          v.length != 5 ||
          v['view'] is! int ||
          !LibraryViewPreferences.sortOptions.contains(v['sort']))
        throw const FormatException();
      final index = v['view'] as int;
      if (index < 0 || index > 3) throw const FormatException();
      return LibraryViewPreferences(
        view: index,
        sort: v['sort'] as String,
        descending: v['descending'] as bool,
        songsByAdded: v['songsByAdded'] as bool,
        addedDescending: v['addedDescending'] as bool,
      );
    },
    (v) => jsonDecode(v.encode()),
  );
}

class RootParameter {
  RootParameter(
    RootValue<Object?> type, {
    this.optional = false,
    this.fallback,
    this.accept,
  }) : schema = type.schema,
       _decode = type.decode;
  final Object schema;
  final Object? Function(Object?) _decode;
  final bool optional;
  final Object? fallback;
  final bool Function(Object?)? accept;
  Object? decode(Object? value) {
    final result = _decode(value);
    if (accept != null && !accept!(result)) throw const FormatException();
    return result;
  }
}
