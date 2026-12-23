import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'row_scroller.dart';
import 'timeline_input.dart';
import 'timeline_surface.dart';

class PracticeTimeline extends StatelessWidget {
  const PracticeTimeline({
    super.key,
    required this.duration,
    required this.position,
    required this.isPlaying,
    required this.markers,
    required this.chords,
    required this.activeLoop,
    required this.onSeek,
    required this.onMarkerMoved,
    required this.onMarkerLongPress,
    required this.onLoopChanged,
    required this.onChordMoved,
    required this.onChordLongPress,
    this.pendingLoopStart,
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

  @override
  Widget build(BuildContext context) => TimelineSurface(
    createScroller: RowScroller.new,
    data: TimelineInput(
      duration: duration,
      position: position,
      isPlaying: isPlaying,
      markers: markers,
      chords: chords,
      activeLoop: activeLoop,
      pendingLoopStart: pendingLoopStart,
      onSeek: onSeek,
      onMarkerMoved: onMarkerMoved,
      onMarkerLongPress: onMarkerLongPress,
      onLoopChanged: onLoopChanged,
      onChordMoved: onChordMoved,
      onChordLongPress: onChordLongPress,
    ),
  );
}
