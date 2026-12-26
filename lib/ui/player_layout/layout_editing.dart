import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/player_layout.dart';

class SnapResult {
  const SnapResult(this.frame, this.vertical, this.horizontal);
  final Rect frame;
  final List<double> vertical, horizontal;
}

/// Snaps a free-form widget to the visible 3×3 (9-cell) or 4×4 (16-cell)
/// canvas grid. Unlike the previous editor there are no regions: the whole
/// player is one canvas.
class PlayerSnapEngine {
  static const _threshold = 12.0;

  static SnapResult constrain(
    Rect proposed,
    Size canvas, {
    int divisions = 3,
    bool enabled = true,
    bool resize = false,
    bool square = false,
    double? aspectRatio,
    double minSize = 24,
    Size? minimum,
  }) {
    final grid = divisions == 4 ? 4 : 3;
    final ratio=square?1.0:aspectRatio;
    if(ratio!=null){
      final maxWidth=math.min(canvas.width,canvas.height*ratio);
      final minWidth=math.min(maxWidth,math.max(minimum?.width??minSize,(minimum?.height??minSize)*ratio));
      final left=proposed.left.clamp(0.0,math.max(0.0,canvas.width-minWidth)).toDouble();
      final top=proposed.top.clamp(0.0,math.max(0.0,canvas.height-minWidth/ratio)).toDouble();
      final available=math.max(minWidth,math.min(canvas.width-left,(canvas.height-top)*ratio));
      final width=proposed.width.clamp(minWidth,resize?available:maxWidth).toDouble();
      final height=width/ratio;
      final rect=Rect.fromLTWH(left.clamp(0.0,math.max(0.0,canvas.width-width)),
          top.clamp(0.0,math.max(0.0,canvas.height-height)),width,height);
      if(!enabled)return SnapResult(rect,const [],const []);
      return _snapRatio(rect,canvas,_anchors(canvas.width,grid),_anchors(canvas.height,grid),resize,minWidth,ratio);
    }
    final min = math.min(square ? (minimum?.width ?? minSize) : minSize, math.min(canvas.width, canvas.height));
    final minWidth = math.min(minimum?.width ?? min, canvas.width);
    final minHeight = math.min(minimum?.height ?? min, canvas.height);
    var rect = _clampRect(proposed, canvas, min, square);
    if (!square) {
      final width = math.max(minWidth, rect.width);
      final height = math.max(minHeight, rect.height);
      rect = Rect.fromLTWH(rect.left.clamp(0.0, canvas.width-width), rect.top.clamp(0.0,canvas.height-height),width,height);
    }
    if (!enabled) {
      return SnapResult(rect, const [], const []);
    }
    final xs = _anchors(canvas.width, grid);
    final ys = _anchors(canvas.height, grid);
    if (resize) {
      final x = _nearest(rect.right, xs);
      final y = _nearest(rect.bottom, ys);
      var width = rect.width;
      var height = rect.height;
      final guidesX = <double>[];
      final guidesY = <double>[];
      if (x != null) {
        width = (x - rect.left).clamp(math.min(minWidth,canvas.width-rect.left), canvas.width - rect.left);
        guidesX.add(x);
      }
      if (y != null) {
        height = (y - rect.top).clamp(math.min(minHeight,canvas.height-rect.top), canvas.height - rect.top);
        guidesY.add(y);
      }
      rect = Rect.fromLTWH(rect.left, rect.top, width, height);
      return SnapResult(rect, guidesX, guidesY);
    }
    final dx = _nearestAny([rect.left, rect.center.dx, rect.right], xs);
    final dy = _nearestAny([rect.top, rect.center.dy, rect.bottom], ys);
    var left = rect.left + (dx?.$1 ?? 0);
    var top = rect.top + (dy?.$1 ?? 0);
    left = left.clamp(0.0, math.max(0.0, canvas.width - rect.width));
    top = top.clamp(0.0, math.max(0.0, canvas.height - rect.height));
    return SnapResult(
      Rect.fromLTWH(left, top, rect.width, rect.height),
      dx == null ? const [] : [dx.$2],
      dy == null ? const [] : [dy.$2],
    );
  }

  static Rect _clampRect(Rect proposed, Size canvas, double min, bool square) {
    if (square) {
      final side = proposed.width
          .clamp(min, math.min(canvas.width, canvas.height))
          .toDouble();
      final left = proposed.left
          .clamp(0.0, math.max(0.0, canvas.width - side))
          .toDouble();
      final top = proposed.top
          .clamp(0.0, math.max(0.0, canvas.height - side))
          .toDouble();
      return Rect.fromLTWH(left, top, side, side);
    }
    final width = proposed.width.clamp(min, canvas.width).toDouble();
    final height = proposed.height.clamp(min, canvas.height).toDouble();
    return Rect.fromLTWH(
      proposed.left.clamp(0.0, math.max(0.0, canvas.width - width)),
      proposed.top.clamp(0.0, math.max(0.0, canvas.height - height)),
      width,
      height,
    );
  }

  static SnapResult _snapRatio(
    Rect rect,
    Size canvas,
    List<double> xs,
    List<double> ys,
    bool resize,
    double min,
    double ratio,
  ) {
    if (resize) {
      final right = _nearest(rect.right, xs);
      final bottom = _nearest(rect.bottom, ys);
      double? side;
      double? guideX;
      double? guideY;
      if (right != null) {
        side = right - rect.left;
        guideX = right;
      }
      if (bottom != null) {
        final candidate = (bottom - rect.top)*ratio;
        if (side == null ||
            (candidate - rect.width).abs() < (side - rect.width).abs()) {
          side = candidate;
          guideX = null;
          guideY = bottom;
        } else if ((candidate - side).abs() < .001) {
          guideY = bottom;
        }
      }
      final next = (side ?? rect.width)
          .clamp(
            min,
            math.max(min,math.min(canvas.width - rect.left, (canvas.height - rect.top)*ratio)),
          )
          .toDouble();
      return SnapResult(
        Rect.fromLTWH(rect.left, rect.top, next, next/ratio),
        guideX == null || (rect.left+next-guideX).abs()>.01 ? const [] : [guideX],
        guideY == null || (rect.top+next/ratio-guideY).abs()>.01 ? const [] : [guideY],
      );
    }
    final dx = _nearestAny([rect.left, rect.center.dx, rect.right], xs);
    final dy = _nearestAny([rect.top, rect.center.dy, rect.bottom], ys);
    var left = rect.left + (dx?.$1 ?? 0);
    var top = rect.top + (dy?.$1 ?? 0);
    left = left.clamp(0.0, math.max(0.0, canvas.width - rect.width));
    top = top.clamp(0.0, math.max(0.0, canvas.height - rect.height));
    return SnapResult(
      Rect.fromLTWH(left, top, rect.width, rect.height),
      dx == null ? const [] : [dx.$2],
      dy == null ? const [] : [dy.$2],
    );
  }

  static List<double> _anchors(double length, int divisions) {
    final values = <double>{
      for (var i = 0; i <= divisions; i++) length * i / divisions,
      length / 2,
    }.toList()..sort();
    return values;
  }

  static double? _nearest(double value, List<double> targets) {
    double? best;
    var distance = _threshold;
    for (final target in targets) {
      final delta = (target - value).abs();
      if (delta < distance) {
        distance = delta;
        best = target;
      }
    }
    return best;
  }

  static (double, double)? _nearestAny(
    List<double> anchors,
    List<double> targets,
  ) {
    (double, double)? best;
    var distance = _threshold;
    for (final anchor in anchors) {
      for (final target in targets) {
        final delta = (target - anchor).abs();
        if (delta < distance) {
          distance = delta;
          best = (target - anchor, target);
        }
      }
    }
    return best;
  }
}

class PlayerLayoutDraft extends ChangeNotifier {
  PlayerLayoutDraft(this.value) : baseline = value.encode();
  PlayerLayout value;
  String baseline;
  String? selectedId;
  final List<PlayerLayout> _undo = [], _redo = [];
  PlayerLayout? _gestureStart;
  bool get dirty => value.encode() != baseline;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  PlayerElement? get selected =>
      value.elements.where((e) => e.id == selectedId).firstOrNull;
  void select(String? id) {
    selectedId = id;
    notifyListeners();
  }

  void begin() {
    _gestureStart ??= value;
  }

  void commit() {
    final before = _gestureStart;
    _gestureStart = null;
    if (before != null && before.encode() != value.encode()) {
      _record(before);
      notifyListeners();
    }
  }

  void _record(PlayerLayout before) {
    _undo.add(before);
    if (_undo.length > 80) _undo.removeAt(0);
    _redo.clear();
  }

  void change(PlayerLayout next) {
    if (next.encode() == value.encode()) return;
    if (_gestureStart == null) _record(value);
    value = next;
    notifyListeners();
  }

  void update(PlayerElement next) => change(
    value.copyWith(
      elements: [
        for (final e in value.elements)
          if (e.id == next.id) next else e,
      ],
    ),
  );
  void remove() {
    final e = selected;
    if (e == null || e.locked) return;
    change(
      value.copyWith(
        elements: value.elements.where((v) => v.id != e.id).toList(),
      ),
    );
    select(null);
  }

  void moveLayer(int delta) {
    final e = selected;
    if (e == null || e.locked) return;
    final items = List<PlayerElement>.of(value.elements);
    final index = items.indexWhere((item) => item.id == e.id);
    final target = index + delta;
    if (target < 0 || target >= items.length) return;
    items.removeAt(index);
    items.insert(target,e);
    change(value.copyWith(elements:items));
  }

  void undo() {
    commit();
    if (!canUndo) return;
    _redo.add(value);
    value = _undo.removeLast();
    notifyListeners();
  }

  void redo() {
    commit();
    if (!canRedo) return;
    _undo.add(value);
    value = _redo.removeLast();
    notifyListeners();
  }
}
