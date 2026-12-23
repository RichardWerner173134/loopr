import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'text_painter_cache.dart';
import 'timeline_geometry.dart';

String formatPreciseTime(AppLocalizations l10n, Duration time, int digits) {
  final fraction = time.inMilliseconds
      .remainder(1000)
      .toString()
      .padLeft(3, '0')
      .substring(0, digits);
  return l10n.timelineTimePrecise(formatTime(time), fraction);
}

class TimelinePainter extends CustomPainter {
  TimelinePainter({
    required this._scene,
    required this.viewport,
    required this.texts,
    required this.pendingLoopStart,
    required this.dragged,
    required this.theme,
    required this.textScaler,
    required this.l10n,
    required this.onSeek,
    required this.onLongPress,
    required this.onLoopChanged,
  }) : super(repaint: viewport);

  TimelineScene _scene;
  final ValueListenable<TimelineViewport> viewport;
  final TextPainterCache texts;
  final Duration? pendingLoopStart;
  final TimelineTarget? dragged;
  final ThemeData theme;
  final TextScaler textScaler;
  final AppLocalizations l10n;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<TimelineTarget> onLongPress;
  final ValueChanged<LoopRegion> onLoopChanged;

  static const _gripRadius = 11.0;
  static const _minLabelledChipWidth = 20.0;
  static const _accessibleLoopStep = Duration(milliseconds: 100);

  TimelineScene get scene {
    if (_scene.viewport != viewport.value) {
      _scene = _scene.withViewport(viewport.value);
    }
    return _scene;
  }

  ColorScheme get _colors => theme.colorScheme;
  TimelineLayout get _layout => scene.layout;
  TimelineViewport get _viewport => viewport.value;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _paintChordLane(canvas, size);
    _paintLoopArea(canvas);
    _paintBar(canvas);
    _paintRuler(canvas, size);
    _paintMarkers(canvas, size);
    _paintLoopHandles(canvas);
  }

  void _paintChordLane(Canvas canvas, Size size) {
    final lane = Rect.fromLTRB(0, 2, size.width, _layout.chordLaneHeight - 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lane, const Radius.circular(8)),
      Paint()..color = _colors.surfaceContainerHigh,
    );
    for (var i = 0; i < scene.chords.length; i++) {
      final left = scene.chordX(i);
      final right = i + 1 < scene.chords.length
          ? scene.chordX(i + 1)
          : _viewport.timeToX(_viewport.duration);
      final isVisible =
          left <= size.width && (right >= 0 || left >= -minTouchTarget * 2);
      if (!isVisible) continue;
      canvas.drawRect(
        Rect.fromLTRB(left, lane.bottom - 4, right, lane.bottom),
        Paint()..color = _colors.secondaryContainer,
      );
      _paintChordChip(canvas, lane, i);
    }
  }

  void _paintChordChip(Canvas canvas, Rect lane, int i) {
    final left = scene.chordX(i);
    final width = scene.chordChipWidth(i);
    if (width < _minLabelledChipWidth) {
      canvas.drawRect(
        Rect.fromLTRB(left, lane.top + 8, left + 2, lane.bottom),
        Paint()..color = _colors.secondary,
      );
      return;
    }
    final isDragged = switch (dragged) {
      ChordTarget(:final chord) => isSameChord(chord, scene.chords[i]),
      _ => false,
    };
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, lane.top + 4, width, lane.height - 8),
        const Radius.circular(6),
      ),
      Paint()
        ..color = isDragged ? _colors.secondary : _colors.secondaryContainer,
    );
    _paintText(
      canvas,
      scene.chords[i].chord.label,
      Offset(left + 5, lane.center.dy),
      theme.textTheme.labelLarge,
      isDragged ? _colors.onSecondary : _colors.onSecondaryContainer,
      maxWidth: width - 8,
    );
  }

  void _paintLoopArea(Canvas canvas) {
    final loop = scene.loop;
    if (loop == null) return;
    canvas.drawRect(
      Rect.fromLTRB(
        _viewport.timeToX(loop.start),
        _layout.trackTop,
        _viewport.timeToX(loop.end),
        _layout.barY,
      ),
      Paint()..color = _colors.primary.withValues(alpha: 0.18),
    );
  }

  void _paintBar(Canvas canvas) {
    void paintSpan(Duration from, Duration to, Color color) => canvas.drawRRect(
      RRect.fromLTRBR(
        _viewport.timeToX(from),
        _layout.barY - 3,
        _viewport.timeToX(to),
        _layout.barY + 3,
        const Radius.circular(3),
      ),
      Paint()..color = color,
    );
    paintSpan(
      Duration.zero,
      _viewport.duration,
      _colors.surfaceContainerHighest,
    );
    final loop = scene.loop;
    if (loop != null) paintSpan(loop.start, loop.end, _colors.primary);
  }

  void _paintRuler(Canvas canvas, Size size) {
    final step = rulerStep(
      _viewport.pixelsPerMicrosecond,
      minGap: textScaler.scale(60),
    );
    final firstTick =
        _viewport.xToTime(0).inMicroseconds ~/ step.inMicroseconds;
    final lastVisible = _viewport.xToTime(size.width);
    final needsFraction = step < const Duration(seconds: 1);
    final tickPaint = Paint()..color = _colors.outline;
    for (var time = step * firstTick; time <= lastVisible; time += step) {
      final x = _viewport.timeToX(time);
      canvas.drawRect(
        Rect.fromLTWH(x - 0.5, _layout.barY + 5, 1, 5),
        tickPaint,
      );
      _paintText(
        canvas,
        needsFraction ? formatPreciseTime(l10n, time, 1) : formatTime(time),
        Offset(x, size.height - 7),
        theme.textTheme.labelSmall,
        _colors.onSurfaceVariant,
        isCentered: true,
      );
    }
  }

  void _paintMarkers(Canvas canvas, Size size) {
    for (var i = 0; i < scene.markers.length; i++) {
      final x = scene.markerX(i);
      if (x < -minTouchTarget * 2 || x > size.width) continue;
      _paintMarkerFlag(canvas, x);
      final name = scene.markers[i].name ?? '';
      final nameWidth = scene.markerLabelWidth(i) - 16;
      if (name.isEmpty || nameWidth < 16) continue;
      _paintText(
        canvas,
        name,
        Offset(x + 16, _layout.markerFlagY),
        theme.textTheme.labelMedium,
        _colors.onSurface,
        maxWidth: nameWidth,
      );
    }
  }

  void _paintMarkerFlag(Canvas canvas, double x) {
    final y = _layout.markerFlagY;
    final paint = Paint()..color = _colors.tertiary;
    canvas
      ..drawRect(Rect.fromLTRB(x - 1, y - 8, x + 1, _layout.barY), paint)
      ..drawPath(
        Path()
          ..moveTo(x, y - 8)
          ..lineTo(x + 13, y)
          ..lineTo(x, y + 8)
          ..close(),
        paint,
      );
  }

  void _paintLoopHandles(Canvas canvas) {
    final loop = scene.loop;
    if (loop != null) {
      _paintGrip(canvas, loop.start, isStart: true);
      _paintGrip(canvas, loop.end, isStart: false);
    }
    final pending = pendingLoopStart;
    if (pending != null) {
      _paintGrip(canvas, pending, isStart: true, isPending: true);
    }
  }

  void _paintGrip(
    Canvas canvas,
    Duration time, {
    required bool isStart,
    bool isPending = false,
  }) {
    final x = _viewport.timeToX(time);
    final direction = isStart ? -1 : 1;
    final center = Offset(
      x + direction * TimelineScene.gripOffset,
      _layout.barY,
    );
    final primary = Paint()..color = _colors.primary;
    canvas
      ..drawRect(
        Rect.fromLTRB(
          x - 1,
          _layout.trackTop,
          x + 1,
          _layout.barY + _gripRadius,
        ),
        primary,
      )
      ..drawCircle(center, _gripRadius, primary);
    if (isPending) {
      canvas.drawCircle(
        center,
        _gripRadius - 2,
        Paint()..color = _colors.surfaceContainerHigh,
      );
    }
    _paintText(
      canvas,
      isStart ? l10n.timelineLoopStart : l10n.timelineLoopEnd,
      center,
      theme.textTheme.labelMedium,
      isPending ? _colors.primary : _colors.onPrimary,
      isCentered: true,
    );
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset middleLeft,
    TextStyle? style,
    Color color, {
    double maxWidth = double.infinity,
    bool isCentered = false,
  }) {
    final painter = texts.layout(
      text,
      (style ?? const TextStyle()).copyWith(color: color),
      textScaler,
      maxWidth: maxWidth,
    );
    final shift = Offset(
      isCentered ? painter.width / 2 : 0,
      painter.height / 2,
    );
    painter.paint(canvas, middleLeft - shift);
  }

  @override
  bool shouldRepaint(TimelinePainter old) =>
      !_scene.hasSameContentAs(old._scene) ||
      viewport != old.viewport ||
      texts != old.texts ||
      pendingLoopStart != old.pendingLoopStart ||
      dragged != old.dragged ||
      theme != old.theme ||
      textScaler != old.textScaler ||
      l10n != old.l10n;

  @override
  bool shouldRebuildSemantics(TimelinePainter oldDelegate) => true;

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        for (final node in [
          ..._chordSemantics(),
          ..._markerSemantics(),
          ..._loopSemantics(),
          ..._pendingLoopSemantics(),
        ])
          if (node.rect.overlaps(Offset.zero & size))
            CustomPainterSemantics(
              key: node.key,
              rect: node.rect.intersect(Offset.zero & size),
              properties: node.properties,
            ),
      ];

  Iterable<CustomPainterSemantics> _chordSemantics() sync* {
    for (var i = 0; i < scene.chords.length; i++) {
      final chord = scene.chords[i];
      yield _itemSemantics(
        key: 'chord$i',
        rect: Rect.fromLTWH(
          scene.chordX(i),
          0,
          minTouchTarget,
          _layout.chordLaneHeight,
        ),
        label: l10n.timelineChordLabel(
          chord.chord.label,
          formatTime(chord.position),
        ),
        target: ChordTarget(chord),
      );
    }
  }

  Iterable<CustomPainterSemantics> _markerSemantics() sync* {
    for (var i = 0; i < scene.markers.length; i++) {
      final marker = scene.markers[i];
      final name = marker.name ?? '';
      final time = formatTime(marker.position);
      yield _itemSemantics(
        key: 'marker$i',
        rect: Rect.fromLTWH(
          scene.markerX(i) - minTouchTarget / 2,
          _layout.trackTop,
          minTouchTarget,
          minTouchTarget,
        ),
        label: name.isEmpty
            ? l10n.timelineMarkerUnnamedLabel(time)
            : l10n.timelineMarkerLabel(name, time),
        target: MarkerTarget(marker),
      );
    }
  }

  CustomPainterSemantics _itemSemantics({
    required String key,
    required Rect rect,
    required String label,
    required TimelineTarget target,
  }) => CustomPainterSemantics(
    key: ValueKey(key),
    rect: rect,
    properties: SemanticsProperties(
      label: label,
      button: true,
      textDirection: TextDirection.ltr,
      onTap: () => onSeek(target.position),
      onLongPress: () => onLongPress(target),
    ),
  );

  Iterable<CustomPainterSemantics> _loopSemantics() sync* {
    final loop = scene.loop;
    if (loop == null) return;
    yield _loopHandleSemantics(loop, isStart: true);
    yield _loopHandleSemantics(loop, isStart: false);
  }

  CustomPainterSemantics _loopHandleSemantics(
    LoopRegion loop, {
    required bool isStart,
  }) {
    Duration edgeOf(LoopRegion l) => isStart ? l.start : l.end;
    String valueOf(LoopRegion l) => formatPreciseTime(l10n, edgeOf(l), 1);
    LoopRegion movedBy(Duration delta) => moveLoopEdge(
      loop,
      edgeOf(loop) + delta,
      _viewport.duration,
      isStart: isStart,
    );
    final later = movedBy(_accessibleLoopStep);
    final earlier = movedBy(-_accessibleLoopStep);
    return CustomPainterSemantics(
      key: ValueKey(isStart ? 'loopStart' : 'loopEnd'),
      rect: _gripTouchRect(scene.gripX(loop, isStart: isStart)),
      properties: SemanticsProperties(
        label: isStart
            ? l10n.timelineLoopStartLabel
            : l10n.timelineLoopEndLabel,
        textDirection: TextDirection.ltr,
        slider: true,
        value: valueOf(loop),
        increasedValue: valueOf(later),
        decreasedValue: valueOf(earlier),
        onIncrease: () => onLoopChanged(later),
        onDecrease: () => onLoopChanged(earlier),
      ),
    );
  }

  Iterable<CustomPainterSemantics> _pendingLoopSemantics() sync* {
    final pending = pendingLoopStart;
    if (pending == null) return;
    yield CustomPainterSemantics(
      key: const ValueKey('pendingLoop'),
      rect: _gripTouchRect(
        _viewport.timeToX(pending) - TimelineScene.gripOffset,
      ),
      properties: SemanticsProperties(
        label: l10n.timelinePendingLoopLabel(formatTime(pending)),
        textDirection: TextDirection.ltr,
      ),
    );
  }

  Rect _gripTouchRect(double x) => Rect.fromCenter(
    center: Offset(x, _layout.barY),
    width: minTouchTarget,
    height: minTouchTarget,
  );
}

class PlayheadPainter extends CustomPainter {
  PlayheadPainter({
    required this.position,
    required this.viewport,
    required this.color,
    required this.outline,
  }) : super(repaint: Listenable.merge([position, viewport]));

  final ValueListenable<Duration> position;
  final ValueListenable<TimelineViewport> viewport;
  final Color color;
  final Color outline;

  static const _knobRadius = 6.0;
  static const _rulerLabelHeight = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final view = viewport.value;
    final x = view.timeToX(clampTime(position.value, view.duration));
    if (x < -_knobRadius || x > size.width + _knobRadius) return;
    final line = Rect.fromLTRB(
      x - 1.25,
      0,
      x + 1.25,
      size.height - _rulerLabelHeight,
    );
    canvas
      ..drawRect(line.inflate(1), Paint()..color = outline)
      ..drawRect(line, Paint()..color = color)
      ..drawPath(
        Path()
          ..moveTo(x - _knobRadius, 0)
          ..lineTo(x + _knobRadius, 0)
          ..lineTo(x, 8)
          ..close(),
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(PlayheadPainter old) =>
      position != old.position ||
      viewport != old.viewport ||
      color != old.color ||
      outline != old.outline;
}
