import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'sheet_scroller.dart';
import 'timeline_input.dart';
import 'timeline_surface.dart';

class SheetTimeline extends StatelessWidget {
  const SheetTimeline({
    super.key,
    required this.duration,
    required this.position,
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
    this.isPlaying = false,
  });

  final bool isPlaying;
  final Duration duration;
  final ValueListenable<Duration> position;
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
    createScroller: SheetScroller.new,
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
