import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'row_layout.dart';
import 'sign_painter.dart';
import 'timeline_formats.dart';
import 'timeline_geometry.dart';
import 'timeline_input.dart';
import 'timeline_scene.dart';
import 'timeline_style.dart';

class TimelineRowPainter {
  TimelineRowPainter({
    required this.canvas,
    required this.scene,
    required this.isOpeningLoop,
    required this.drag,
    required this.style,
  });

  static const _strengthWhileOpeningAnotherLoop = 0.4;
  static const _minTickGap = 90.0;
  static const _chordGap = 5.0;
  static const _hintInset = 12.0;

  final Canvas canvas;
  final TimelineScene scene;
  final bool isOpeningLoop;
  final DragDraft? drag;
  final TimelineStyle style;

  late final RowLayout _layout = scene.layout;
  late final TimelineViewport _viewport = scene.viewport;

  void paint() {
    _paintStartTime();
    _paintLine();
    _paintChords();
    final loop = scene.loop;
    final signs = SignPainter(
      canvas: canvas,
      layout: _layout,
      style: style,
      loopStrength: isOpeningLoop ? _strengthWhileOpeningAnotherLoop : 1,
    );
    if (loop != null && _viewport.overlaps(loop.start, loop.end)) {
      signs.paintRail(
        _viewport.leftOf(loop.start),
        _viewport.rightOf(loop.end),
      );
    }
    _paintSigns(signs);
  }

  void _paintStartTime() {
    final start = _viewport.span.from;
    style.paintText(
      canvas,
      start.inMilliseconds % 1000 == 0
          ? formatTime(start)
          : formatPreciseTime(style.l10n, start, 1),
      style.startTimeStyle(isCurrent: _layout.emphasis >= 0.5),
      Color.lerp(style.mutedColor, style.nowColor, _layout.emphasis)!,
      Offset(_viewport.left - 10, _layout.startTimeBaseline),
      alignment: 1,
      scale: _layout.startTimeFontSize / TimelineStyle.startTimeFontSize,
      maxWidth: _viewport.left - 14,
    );
  }

  void _paintLine() {
    final paint = Paint()..color = style.lineColor;
    canvas.drawRect(
      Rect.fromLTRB(
        _viewport.left,
        _layout.lineTop,
        _viewport.right,
        _layout.lineBottom,
      ),
      paint,
    );
    final step = rulerStep(_viewport.pixelsPerMicrosecond, minGap: _minTickGap);
    final first = _viewport.span.from.inMicroseconds ~/ step.inMicroseconds;
    for (
      var time = step * (first + 1);
      time < _viewport.span.to;
      time += step
    ) {
      canvas.drawRect(
        Rect.fromLTWH(_viewport.timeToX(time) - 1, _layout.lineBottom, 2, 4),
        paint,
      );
    }
  }

  void _paintChords() {
    if (scene.chords.isEmpty) {
      _paintEmptyHint();
      return;
    }
    _paintContinuedChord();
    for (var i = 0; i < scene.chords.length; i++) {
      if (_viewport.beginsHere(scene.chords[i].position)) _paintChord(i);
    }
  }

  void _paintEmptyHint() {
    if (_layout.largeOpacity == 0) return;
    style.paintText(
      canvas,
      style.l10n.timelineEmptyHint,
      style.hintStyle,
      style.mutedColor.withValues(alpha: _layout.largeOpacity),
      Offset(_viewport.left + _hintInset, _layout.chordBaseline),
      maxWidth: _viewport.width - _viewport.left - 2 * _hintInset,
    );
  }

  double get _chordScale => _layout.chordFontSize / TimelineStyle.chordFontSize;

  void _paintContinuedChord() {
    final previous = scene.chords.lastIndexWhere(
      (chord) => chord.position < _viewport.span.from,
    );
    if (previous < 0) return;
    final label = scene.chords[previous].chord.label;
    final painter = style.layout(
      label,
      style.continuedChordStyle,
      style.mutedColor,
    );
    final room = _chordEndX(previous) - _viewport.left - _chordGap;
    if (room < painter.width * _chordScale * _chordShrink) return;
    style.paintText(
      canvas,
      label,
      style.continuedChordStyle,
      style.mutedColor,
      Offset(_viewport.left, _layout.chordBaseline),
      scale: _chordScale * _chordShrink,
    );
  }

  void _paintChord(int i) {
    final x = scene.chordX(i);
    final color = style.colors.onSurface;
    canvas.drawRect(
      Rect.fromLTRB(
        x,
        _layout.lineTop - _layout.chordTickHeight,
        x + 2,
        _layout.lineTop,
      ),
      Paint()..color = color,
    );
    style.paintText(
      canvas,
      scene.chords[i].chord.label,
      style.chordStyle,
      color,
      Offset(x, _layout.chordBaseline),
      scale: _chordScale * _chordShrink,
      maxWidth: math.max(1, _chordRoom(i)),
    );
  }

  double _chordEndX(int i) => i + 1 < scene.chords.length
      ? math.min(scene.chordX(i + 1), _viewport.width)
      : _viewport.width;

  double _chordRoom(int i) => _chordEndX(i) - scene.chordX(i) - _chordGap;

  late final double _chordShrink = _findCommonChordShrink();

  double _findCommonChordShrink() {
    var shrink = 1.0;
    for (var i = 0; i < scene.chords.length; i++) {
      if (!_viewport.beginsHere(scene.chords[i].position)) continue;
      final width = style
          .layout(
            scene.chords[i].chord.label,
            style.chordStyle,
            style.colors.onSurface,
          )
          .width;
      final fitting = _chordRoom(i) / (width * _chordScale);
      if (fitting >= TimelineStyle.smallestShrink) {
        shrink = math.min(shrink, fitting);
      }
    }
    return shrink;
  }

  void _paintSigns(SignPainter painter) {
    final signs = scene.signs
        .where((sign) => !(drag?.moves(sign.target) ?? false))
        .toList();
    for (final sign in signs.where((sign) => sign.isHandle)) {
      painter.paint(sign);
    }
    for (final sign in signs.where((sign) => !sign.isHandle)) {
      painter.paint(sign);
    }
  }
}
