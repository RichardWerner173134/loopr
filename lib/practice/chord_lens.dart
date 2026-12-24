import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../timeline/text_painter_cache.dart';
import '../timeline/timeline_geometry.dart';
import '../timeline/timeline_style.dart';
import 'bar_colors.dart';
import 'chord_editing.dart';

class ChordLens extends StatefulWidget {
  const ChordLens({super.key, required this.editing});

  static const height = 116.0;

  final ChordEditing editing;

  @override
  State<ChordLens> createState() => _ChordLensState();
}

class _ChordLensState extends State<ChordLens> {
  static const _shownSeconds = 6.0;
  static const _calmShare = 0.3;
  static const _dragPrecision = 10;

  final _texts = TextPainterCache();
  int? _chordId;
  Duration _center = Duration.zero;
  Duration? _dragged;

  ChordEditing get _editing => widget.editing;

  @override
  void dispose() {
    _texts.clear();
    super.dispose();
  }

  void _keepInSight(ChordEvent chord) {
    final distance = (chord.position - _center).inMilliseconds.abs() / 1000;
    final isFar = distance > _shownSeconds * _calmShare;
    if (chord.id == _chordId && (_dragged != null || !isFar)) return;
    if (chord.id != _chordId) _dragged = null;
    _chordId = chord.id;
    _center = chord.position;
  }

  void _drag(double delta, double width) {
    final position = _dragged ?? _editing.chord?.position;
    if (position == null) return;
    final reach = Duration(milliseconds: (_shownSeconds * 480).round());
    final moved =
        position +
        Duration(
          microseconds:
              (delta / width * _shownSeconds * Duration.microsecondsPerSecond)
                  .round(),
        );
    final latest = clampTime(_center + reach, _editing.controller.duration);
    final earliest = clampTime(_center - reach, latest);
    setState(
      () => _dragged = moved < earliest
          ? earliest
          : moved > latest
          ? latest
          : moved,
    );
  }

  void _finishDrag() {
    final dragged = _dragged;
    if (dragged == null) return;
    final rounded =
        (dragged.inMilliseconds / _dragPrecision).round() * _dragPrecision;
    _editing.moveTo(Duration(milliseconds: rounded));
    setState(() => _dragged = null);
  }

  void _startDrag() {
    if (_editing.page != ChordPage.time) _editing.showPage(ChordPage.time);
    setState(() => _dragged = _editing.chord?.position);
  }

  void _selectAt(Offset at, _LensPainter painter) {
    final chord = painter.neighbourAt(at);
    if (chord != null) _editing.open(chord);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_editing, _editing.controller]),
    builder: (context, _) {
      final chord = _editing.chord;
      if (chord == null) return const SizedBox.shrink();
      _keepInSight(chord);
      return SizedBox(
        height: ChordLens.height,
        child: LayoutBuilder(
          builder: (context, constraints) =>
              _buildLens(context, chord, constraints.maxWidth),
        ),
      );
    },
  );

  Widget _buildLens(BuildContext context, ChordEvent chord, double width) {
    final controller = _editing.controller;
    final position = _dragged ?? chord.position;
    final painter = _LensPainter(
      chords: controller.chords,
      selected: chord,
      position: position,
      from: _center.inMicroseconds / 1e6 - _shownSeconds / 2,
      seconds: _shownSeconds,
      duration: controller.duration,
      passage: _dragged == null ? _editing.passage : null,
      playhead: controller.player.position,
      width: width,
      style: TimelineStyle(
        theme: Theme.of(context),
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
        l10n: AppLocalizations.of(context),
        texts: _texts,
      ),
      colors: BarColors.of(context),
    );
    return Semantics(
      label: AppLocalizations.of(context)
          .practiceChordLens(chord.chord.label, formatTime(position)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _selectAt(details.localPosition, painter),
        onHorizontalDragStart: (_) => _startDrag(),
        onHorizontalDragUpdate: (details) => _drag(details.delta.dx, width),
        onHorizontalDragEnd: (_) => _finishDrag(),
        onHorizontalDragCancel: () => setState(() => _dragged = null),
        child: CustomPaint(painter: painter, size: Size.infinite),
      ),
    );
  }
}

class _LensPainter extends CustomPainter {
  _LensPainter({
    required this.chords,
    required this.selected,
    required this.position,
    required this.from,
    required this.seconds,
    required this.duration,
    required this.passage,
    required this.playhead,
    required this.width,
    required this.style,
    required this.colors,
  }) : super(repaint: playhead);

  static const _flagTop = 6.0;
  static const _flagHeight = 34.0;
  static const _lineY = 72.0;
  static const _nameBaseline = 62.0;
  static const _nameScale = 0.72;
  static const _handle = Size(60, 34);
  static const _edgeReach = 88.0;

  final List<ChordEvent> chords;
  final ChordEvent selected;
  final Duration position;
  final double from;
  final double seconds;
  final Duration duration;
  final LoopRegion? passage;
  final ValueListenable<Duration> playhead;
  final double width;
  final TimelineStyle style;
  final BarColors colors;

  double _xOf(Duration time) =>
      (time.inMicroseconds / 1e6 - from) / seconds * width;

  bool _isShown(ChordEvent chord) {
    final x = _xOf(chord.position);
    return x >= 0 && x < width - 12;
  }

  Iterable<ChordEvent> get _others =>
      chords.where((chord) => chord.id != selected.id);

  ChordEvent? get _previousOutside =>
      _others.where((chord) => _xOf(chord.position) < 0).lastOrNull;

  ChordEvent? get _nextOutside =>
      _others.where((chord) => _xOf(chord.position) >= width - 12).firstOrNull;

  ChordEvent? neighbourAt(Offset at) {
    if (at.dy < _flagTop + _flagHeight + 4) {
      if (at.dx < _edgeReach) return _previousOutside;
      if (at.dx > width - _edgeReach) return _nextOutside;
    }
    return _others
        .where(_isShown)
        .where((chord) => _xOf(chord.position) - 8 <= at.dx)
        .where((chord) => at.dx - _xOf(chord.position) < 64)
        .lastOrNull;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = colors.pill);
    _paintRuler(canvas);
    _paintPassage(canvas);
    _paintNeighbours(canvas);
    _paintOutside(canvas);
    _paintPlayhead(canvas);
    _paintSelected(canvas);
  }

  void _paintRuler(Canvas canvas) {
    final paint = Paint()..color = style.lineColor;
    final start = math.max(0.0, _xOf(Duration.zero));
    final end = math.min(width, _xOf(duration));
    canvas.drawRect(Rect.fromLTRB(start, _lineY - 1, end, _lineY + 1), paint);
    for (var second = from.ceil(); second <= from + seconds; second++) {
      final time = Duration(seconds: second);
      if (time < Duration.zero || time > duration) continue;
      final x = _xOf(time);
      canvas.drawRect(Rect.fromLTWH(x - 1, _lineY, 2, 7), paint);
      style.paintText(
        canvas,
        formatTime(time),
        style.formerTimeStyle,
        style.mutedColor,
        Offset(x, _lineY + 26),
        alignment: 0.5,
      );
    }
  }

  void _paintPassage(Canvas canvas) {
    final passage = this.passage;
    if (passage == null) return;
    canvas.drawRect(
      Rect.fromLTRB(
        _xOf(passage.start),
        _lineY - 2.5,
        _xOf(passage.end),
        _lineY + 2.5,
      ),
      Paint()..color = colors.accent,
    );
  }

  void _paintNeighbours(Canvas canvas) {
    final shown = _others.where(_isShown).toList();
    for (final (index, chord) in shown.indexed) {
      final x = _xOf(chord.position);
      final end = index + 1 < shown.length
          ? _xOf(shown[index + 1].position)
          : width;
      canvas.drawRect(
        Rect.fromLTRB(x, _lineY - 9, x + 2, _lineY),
        Paint()..color = colors.text,
      );
      final label = chord.chord.label;
      final natural = style.layout(label, style.chordStyle, colors.text).width;
      style.paintText(
        canvas,
        label,
        style.chordStyle,
        colors.text,
        Offset(x, _nameBaseline),
        scale: math.min(_nameScale, math.max(0.4, (end - x - 5) / natural)),
      );
    }
  }

  void _paintOutside(Canvas canvas) {
    void paint(String text, double x, double alignment) => style.paintText(
      canvas,
      text,
      style.continuedChordStyle,
      style.mutedColor,
      Offset(x, _flagTop + 25),
      alignment: alignment,
      scale: 0.6,
    );
    if (_previousOutside case final chord?) {
      paint('‹ ${chord.chord.label}', 12, 0);
    }
    if (_nextOutside case final chord?) {
      paint('${chord.chord.label} ›', width - 12, 1);
    }
  }

  void _paintPlayhead(Canvas canvas) {
    final x = _xOf(playhead.value);
    canvas.drawRect(
      Rect.fromLTRB(x - 1.5, _lineY - 26, x + 1.5, _lineY + 6),
      Paint()..color = style.nowColor,
    );
  }

  void _paintSelected(Canvas canvas) {
    final x = _xOf(position);
    final fill = Paint()..color = colors.active;
    final label = style.layout(
      selected.chord.label,
      style.chordStyle,
      colors.textOnActive,
    );
    const scale = 0.85;
    final flagWidth = label.width * scale + 20;
    final left = math.min(x - 1.5, width - flagWidth - 2);
    canvas
      ..drawRect(Rect.fromLTRB(x - 1.5, _flagTop + 10, x + 1.5, _lineY), fill)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, _flagTop, flagWidth, _flagHeight),
          const Radius.circular(9),
        ),
        fill,
      );
    style.paintText(
      canvas,
      selected.chord.label,
      style.chordStyle,
      colors.textOnActive,
      Offset(left + 10, _flagTop + 26),
      scale: scale,
    );
    _paintHandle(canvas, Offset(x, _lineY + _handle.height / 2 + 3), fill);
  }

  void _paintHandle(Canvas canvas, Offset center, Paint fill) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: _handle.width,
          height: _handle.height,
        ),
        const Radius.circular(17),
      ),
      fill,
    );
    final arrow = Paint()
      ..color = colors.textOnActive
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    for (final side in const [-1.0, 1.0]) {
      final tip = center.translate(14 * side, 0);
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx - 6 * side, tip.dy - 7)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(tip.dx - 6 * side, tip.dy + 7),
        arrow,
      );
    }
  }

  @override
  bool shouldRepaint(_LensPainter old) => true;
}
