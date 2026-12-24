import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/models.dart';
import 'timeline_geometry.dart';

class TimelineInput {
  const TimelineInput({
    required this.duration,
    required this.position,
    required this.isPlaying,
    required this.markers,
    required this.chords,
    required this.activeLoop,
    required this.pendingLoopStart,
    required this.onSeek,
    required this.onMarkerMoved,
    required this.onMarkerLongPress,
    required this.onLoopChanged,
    required this.onChordMoved,
    required this.onChordLongPress,
    this.onChordTap,
    this.opensEveryChord = false,
  });

  final Duration duration;
  final ValueListenable<Duration> position;
  final bool isPlaying;
  final List<Marker> markers;
  final List<ChordEvent> chords;
  final LoopRegion? activeLoop;
  final Duration? pendingLoopStart;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<Marker> onMarkerMoved;
  final ValueChanged<Marker> onMarkerLongPress;
  final ValueChanged<LoopRegion> onLoopChanged;
  final ValueChanged<ChordEvent> onChordMoved;
  final ValueChanged<ChordEvent> onChordLongPress;
  final ValueChanged<ChordEvent>? onChordTap;
  final bool opensEveryChord;

  LoopRegion? get loop => resolveBoundLoop(activeLoop, markers);

  TimelineTarget? currentVersionOf(TimelineTarget target) {
    switch (target) {
      case MarkerTarget(:final marker):
        for (final candidate in markers) {
          if (isSameMarker(marker, candidate)) return MarkerTarget(candidate);
        }
      case ChordTarget(:final chord):
        for (final candidate in chords) {
          if (isSameChord(chord, candidate)) return ChordTarget(candidate);
        }
      case LoopHandleTarget(:final isStart):
        final current = loop;
        if (current != null && current.id == target.loop.id) {
          return LoopHandleTarget(current, isStart: isStart);
        }
    }
    return null;
  }

  void reportMove(TimelineTarget target, Duration position) {
    switch (target) {
      case MarkerTarget(:final marker):
        onMarkerMoved(marker.copyWith(position: position));
      case ChordTarget(:final chord):
        onChordMoved(chord.copyWith(position: position));
      case LoopHandleTarget(:final loop, :final isStart):
        onLoopChanged(_withLoopEdge(loop, position, isStart: isStart));
    }
  }

  void reportLongPress(TimelineTarget target) {
    switch (currentVersionOf(target)) {
      case MarkerTarget(:final marker):
        onMarkerLongPress(marker);
      case ChordTarget(:final chord):
        onChordLongPress(chord);
      case LoopHandleTarget() || null:
        break;
    }
  }
}

double typicalChordSeconds(List<ChordEvent> chords) {
  final starts = [for (final chord in chords) chord.position.inMilliseconds]
    ..sort();
  final gaps = [
    for (var i = 1; i < starts.length; i++) starts[i] - starts[i - 1],
  ]..sort();
  return gaps.isEmpty
      ? double.infinity
      : math.max(0.1, gaps[gaps.length ~/ 2] / 1000);
}

class DragDraft {
  const DragDraft(this.target, this.position);

  final TimelineTarget target;
  final Duration position;

  bool moves(TimelineTarget other) => switch ((target, other)) {
    (MarkerTarget(marker: final a), MarkerTarget(marker: final b)) =>
      isSameMarker(a, b),
    (LoopHandleTarget(isStart: final a), LoopHandleTarget(isStart: final b)) =>
      a == b,
    _ => false,
  };

  List<Marker> applyToMarkers(List<Marker> markers) => switch (target) {
    MarkerTarget(marker: final dragged) => [
      for (final marker in markers)
        isSameMarker(dragged, marker)
            ? marker.copyWith(position: position)
            : marker,
    ],
    LoopHandleTarget(:final loop, :final isStart) => _moveBoundMarker(
      markers,
      isStart ? loop.startMarkerId : loop.endMarkerId,
    ),
    ChordTarget() => markers,
  };

  List<Marker> _moveBoundMarker(List<Marker> markers, int? id) => id == null
      ? markers
      : [
          for (final marker in markers)
            marker.id == id ? marker.copyWith(position: position) : marker,
        ];

  List<ChordEvent> applyToChords(List<ChordEvent> chords) => switch (target) {
    ChordTarget(chord: final dragged) => [
      for (final chord in chords)
        isSameChord(dragged, chord)
            ? chord.copyWith(position: position)
            : chord,
    ],
    _ => chords,
  };

  LoopRegion? applyToLoop(LoopRegion? loop) => switch (target) {
    LoopHandleTarget(loop: final dragged, :final isStart)
        when loop != null && loop.id == dragged.id =>
      _withLoopEdge(loop, position, isStart: isStart),
    _ => loop,
  };
}

LoopRegion _withLoopEdge(
  LoopRegion loop,
  Duration position, {
  required bool isStart,
}) => isStart ? loop.copyWith(start: position) : loop.copyWith(end: position);
