import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'timeline_formats.dart';
import 'timeline_geometry.dart';
import 'timeline_scene.dart';

class TimelineRowSemantics {
  const TimelineRowSemantics({
    required this.scene,
    required this.pendingLoopStart,
    required this.l10n,
    required this.onSeek,
    required this.onLongPress,
    required this.onLoopChanged,
  });

  final TimelineScene scene;
  final Duration? pendingLoopStart;
  final AppLocalizations l10n;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<TimelineTarget> onLongPress;
  final ValueChanged<LoopRegion> onLoopChanged;

  static const _accessibleLoopStep = Duration(milliseconds: 100);

  TimelineViewport get _viewport => scene.viewport;

  Iterable<CustomPainterSemantics> get nodes => [
    ..._chordSemantics(),
    ..._markerSemantics(),
    ..._loopSemantics(),
    ..._pendingLoopSemantics(),
  ];

  Iterable<CustomPainterSemantics> _chordSemantics() sync* {
    for (var i = 0; i < scene.chords.length; i++) {
      if (!_viewport.beginsHere(scene.chords[i].position)) continue;
      final chord = scene.chords[i];
      yield _itemSemantics(
        key: 'chord$i',
        rect: scene.chordTouchArea(i),
        label: l10n.timelineChordLabel(
          chord.chord.label,
          formatTime(chord.position),
        ),
        target: ChordTarget(chord),
      );
    }
  }

  Iterable<CustomPainterSemantics> _markerSemantics() sync* {
    for (final sign in scene.signs) {
      final marker = sign.marker;
      if (marker == null) continue;
      final name = marker.name ?? '';
      final time = formatTime(marker.position);
      yield _itemSemantics(
        key: 'marker${marker.id ?? marker.position}',
        rect: scene.signTouchArea(sign),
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
    for (final sign in scene.signs) {
      if (sign.target case LoopHandleTarget(:final loop, :final isStart)) {
        yield _loopHandleSemantics(
          loop,
          isStart: isStart,
          rect: scene.signTouchArea(sign),
        );
      }
    }
  }

  CustomPainterSemantics _loopHandleSemantics(
    LoopRegion loop, {
    required bool isStart,
    required Rect rect,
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
      rect: rect,
      properties: SemanticsProperties(
        label: _loopHandleLabel(loop, isStart: isStart),
        textDirection: TextDirection.ltr,
        slider: true,
        onTap: () => onSeek(edgeOf(loop)),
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
    if (pending == null || !_viewport.beginsHere(pending)) return;
    yield CustomPainterSemantics(
      key: const ValueKey('pendingLoop'),
      rect: _pendingTouchArea(pending),
      properties: SemanticsProperties(
        label: l10n.timelinePendingLoopLabel(formatTime(pending)),
        textDirection: TextDirection.ltr,
      ),
    );
  }

  Rect _pendingTouchArea(Duration pending) {
    final symbol = scene.layout.handleSymbol(
      _viewport.timeToX(pending),
      isStart: true,
    );
    return Rect.fromCenter(
      center: symbol.center,
      width: minTouchTarget,
      height: minTouchTarget,
    );
  }

  String _loopHandleLabel(LoopRegion loop, {required bool isStart}) {
    final label = isStart
        ? l10n.timelineLoopStartLabel
        : l10n.timelineLoopEndLabel;
    final isBound = (isStart ? loop.startMarkerId : loop.endMarkerId) != null;
    return isBound ? l10n.timelineBoundLoopEdgeLabel(label) : label;
  }
}
