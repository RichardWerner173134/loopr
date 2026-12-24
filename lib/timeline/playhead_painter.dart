import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'chord_labels.dart';
import 'row_layout.dart';
import 'row_signs.dart';
import 'sheet_viewport.dart';
import 'sign_painter.dart';
import 'timeline_geometry.dart';
import 'timeline_scene.dart';
import 'timeline_style.dart';

class PlayheadPainter extends CustomPainter {
  PlayheadPainter({
    required this.position,
    required this.view,
    required this.content,
    required this.pendingLoopStart,
    required this.style,
    this.areChordsTappable = false,
  }) : super(repaint: Listenable.merge([position, view]));

  static const _lineWidth = 2.5;
  static const _maxGapToNextChord = 5.0;
  static const _boxRadius = 10.0;
  static const _labelInset = 9.0;
  static const _tightLabelInset = 6.0;
  static const _narrowLabelInset = 2.0;
  static const _smallestSoundingFontSize = 12.0;

  final ValueListenable<Duration> position;
  final ValueListenable<SheetViewport> view;
  final TimelineScene content;
  final Duration? pendingLoopStart;
  final TimelineStyle style;
  final bool areChordsTappable;

  List<ChordEvent> get chords => content.chords;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final time = clampTime(position.value, view.value.duration);
    final row = view.value.rowOf(time);
    final layout = RowLayout(row.viewport);
    final sounding = layout.emphasis == 0
        ? -1
        : chords.lastIndexWhere((chord) => chord.position <= time);
    final x = row.viewport.timeToX(time);
    canvas
      ..save()
      ..translate(0, row.top);
    if (sounding >= 0) _paintSoundingBox(canvas, row, layout, sounding, x);
    canvas.restore();
    _paintOpeningLoop(canvas, time);
    canvas
      ..save()
      ..translate(0, row.top);
    _paintLine(canvas, layout, x);
    if (sounding >= 0) _paintSoundingLabel(canvas, row, layout, sounding);
    _paintCurrentTime(canvas, row, layout, x, time);
    canvas.restore();
  }

  Rect _soundingBox(TimelineRow row, RowLayout layout, int index) {
    final viewport = row.viewport;
    final start = chords[index].position;
    final end = index + 1 < chords.length
        ? chords[index + 1].position
        : viewport.duration;
    final left = start < viewport.span.from
        ? viewport.left
        : viewport.timeToX(start);
    final right = end >= viewport.span.to
        ? viewport.right
        : viewport.timeToX(end);
    final gap = end >= viewport.span.to
        ? 0.0
        : math.min(_maxGapToNextChord, (right - left) * 0.2);
    final box = Rect.fromLTRB(
      left,
      layout.soundingTop,
      math.max(left + 1, right - gap),
      layout.soundingBottom,
    );
    return _fitsInside(box, layout, index)
        ? box
        : _aroundLabel(box, row, index);
  }

  double _soundingWidth(int index) => style
      .layout(
        chords[index].chord.label,
        style.soundingChordStyle,
        style.nowColor,
      )
      .width;

  bool _fitsInside(Rect box, RowLayout layout, int index) =>
      _soundingWidth(index) *
              layout.soundingFontSize *
              TimelineStyle.smallestShrink /
              TimelineStyle.soundingFontSize +
          2 * _tightLabelInset <=
      box.width;

  Rect _aroundLabel(Rect box, TimelineRow row, int index) {
    final scene = content.withViewport(row.viewport);
    if (!row.viewport.beginsHere(chords[index].position)) return box;
    final labels = ChordLabels(scene, style);
    return Rect.fromLTRB(
      math.min(box.left, labels.leftOf(index) - 2),
      box.top,
      math.max(box.right, labels.rightOf(index) + 2),
      box.bottom,
    );
  }

  void _paintSoundingBox(
    Canvas canvas,
    TimelineRow row,
    RowLayout layout,
    int index,
    double playheadX,
  ) {
    final box = _soundingBox(row, layout, index);
    final surface = style.colors.surface;
    Color appearing(Color color) =>
        Color.lerp(surface, color, layout.emphasis)!;
    _coverTickOfSoundingChord(canvas, box, layout, surface);
    final radius = math.min(_boxRadius, box.width / 2);
    final shape = RRect.fromRectAndRadius(box, Radius.circular(radius));
    canvas
      ..drawRRect(shape, Paint()..color = appearing(style.soundingColor))
      ..save()
      ..clipRRect(shape)
      ..drawRect(
        Rect.fromLTRB(box.left, box.top, playheadX, box.bottom),
        Paint()..color = appearing(style.soundingPlayedColor),
      )
      ..restore();
  }

  void _coverTickOfSoundingChord(
    Canvas canvas,
    Rect box,
    RowLayout layout,
    Color surface,
  ) => canvas.drawRect(
    Rect.fromLTRB(box.left - 1, box.top, box.left + 3, layout.railTop),
    Paint()..color = surface,
  );

  void _paintSoundingLabel(
    Canvas canvas,
    TimelineRow row,
    RowLayout layout,
    int index,
  ) {
    final box = _soundingBox(row, layout, index);
    final label = chords[index].chord.label;
    final color = Color.lerp(
      style.colors.onSurface,
      style.nowColor,
      layout.emphasis,
    )!;
    final width = style.layout(label, style.soundingChordStyle, color).width;
    final wanted = layout.soundingFontSize / TimelineStyle.soundingFontSize;
    final scale = math.min(wanted, (box.width - 2 * _narrowLabelInset) / width);
    if (scale <= 0 ||
        scale * TimelineStyle.soundingFontSize < _smallestSoundingFontSize) {
      return;
    }
    final inset = ((box.width - width * scale) / 2).clamp(
      _narrowLabelInset,
      _labelInset,
    );
    style.paintText(
      canvas,
      label,
      style.soundingChordStyle,
      color,
      Offset(box.left + inset * layout.emphasis, layout.chordBaseline),
      scale: scale,
    );
    if (areChordsTappable) {
      style.paintTappableHint(
        canvas,
        Offset(box.left + inset * layout.emphasis, layout.chordBaseline + 5),
        width * scale,
        opacity: layout.largeOpacity,
      );
    }
  }

  void _paintOpeningLoop(Canvas canvas, Duration time) {
    final start = pendingLoopStart;
    if (start == null) return;
    for (final row in view.value.visibleRows) {
      final viewport = row.viewport;
      final layout = RowLayout(viewport);
      final signs = SignPainter(canvas: canvas, layout: layout, style: style);
      canvas
        ..save()
        ..translate(0, row.top);
      if (viewport.overlaps(start, time)) {
        signs.paintRail(viewport.leftOf(start), viewport.rightOf(time));
      }
      if (viewport.beginsHere(start)) {
        signs.paint(_openingSign(viewport, layout, start));
      }
      canvas.restore();
    }
  }

  RowSign _openingSign(
    TimelineViewport viewport,
    RowLayout layout,
    Duration start,
  ) => RowSignArranger(
    viewport: viewport,
    layout: layout,
    measure: style.measureSign,
  ).arrangeOpeningLoop(start);

  void _paintLine(Canvas canvas, RowLayout layout, double x) => canvas.drawRect(
    Rect.fromLTRB(
      x - _lineWidth / 2,
      layout.playheadTop,
      x + _lineWidth / 2,
      layout.playheadBottom,
    ),
    Paint()..color = style.nowColor,
  );

  void _paintCurrentTime(
    Canvas canvas,
    TimelineRow row,
    RowLayout layout,
    double x,
    Duration time,
  ) {
    if (layout.largeOpacity == 0) return;
    final label = formatTime(time);
    final color = style.nowColor.withValues(alpha: layout.largeOpacity);
    final halfWidth =
        style.layout(label, style.currentTimeStyle, color).width / 2 + 2;
    style.paintText(
      canvas,
      label,
      style.currentTimeStyle,
      color,
      Offset(
        x.clamp(halfWidth, row.viewport.width - halfWidth),
        layout.currentTimeBaseline,
      ),
      alignment: 0.5,
    );
  }

  @override
  bool shouldRepaint(PlayheadPainter old) =>
      position != old.position ||
      view != old.view ||
      !content.hasSameContentAs(old.content) ||
      pendingLoopStart != old.pendingLoopStart ||
      style != old.style;
}
