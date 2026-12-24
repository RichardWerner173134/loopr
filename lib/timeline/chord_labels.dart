import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'timeline_scene.dart';
import 'timeline_style.dart';

class ChordLabels {
  factory ChordLabels(TimelineScene scene, TimelineStyle style) {
    final indexes = [
      for (var i = 0; i < scene.chords.length; i++)
        if (scene.viewport.beginsHere(scene.chords[i].position)) i,
    ];
    final largest = scene.layout.chordFontSize / TimelineStyle.chordFontSize;
    late ChordLabels labels;
    for (final shrink in _shrinks) {
      labels = ChordLabels._(scene, style, indexes, largest * shrink);
      if (labels._isTidy) break;
    }
    return labels;
  }

  ChordLabels._(this._scene, this._style, this._indexes, this.scale) {
    _placeAfterEachOther();
    _pushBackFromRightEdge();
  }

  static const gap = 6.0;
  static const _shrinks = [1.0, 0.9, 0.8, 0.7, TimelineStyle.smallestShrink];
  static const _largestTidyShift = 20.0;
  static const _touchPadding = 8.0;

  final TimelineScene _scene;
  final TimelineStyle _style;
  final List<int> _indexes;
  final double scale;
  final _lefts = <int, double>{};

  double widthOf(int i) =>
      _style
          .layout(
            _scene.chords[i].chord.label,
            _style.chordStyle,
            _style.colors.onSurface,
          )
          .width *
      scale;

  double leftOf(int i) => _lefts[i] ?? _scene.chordX(i);
  double rightOf(int i) => leftOf(i) + widthOf(i);
  double? get firstLeft => _indexes.isEmpty ? null : leftOf(_indexes.first);

  bool get _isTidy => _indexes.every(
    (i) => (leftOf(i) - _scene.chordX(i)).abs() <= _largestTidyShift,
  );

  void _placeAfterEachOther() {
    var free = double.negativeInfinity;
    for (final i in _indexes) {
      _lefts[i] = math.max(_scene.chordX(i), free);
      free = rightOf(i) + gap;
    }
  }

  void _pushBackFromRightEdge() {
    var limit = _scene.viewport.width - 2;
    for (final i in _indexes.reversed) {
      if (rightOf(i) <= limit) break;
      _lefts[i] = limit - widthOf(i);
      limit = _lefts[i]! - gap;
    }
  }

  int? indexAt(Offset at) {
    final layout = _scene.layout;
    if (at.dy < layout.chordTouchTop || at.dy >= layout.lineTop) return null;
    int? nearest;
    var shortest = _touchPadding;
    for (final i in _indexes) {
      final distance = math.max(leftOf(i) - at.dx, at.dx - rightOf(i));
      if (distance > shortest) continue;
      shortest = distance;
      nearest = i;
    }
    return nearest;
  }
}
