import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import 'sheet_timeline_controller.dart';
import 'timeline_input.dart';
import 'timeline_surface.dart';

export 'sheet_timeline_controller.dart' show SheetTimelineController;
export 'timeline_header.dart' show TimelinePositionLabel, TimelineZoomButton;

class SheetTimeline extends StatelessWidget {
  const SheetTimeline({
    super.key,
    required this.controller,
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
    this.onChordTap,
    this.opensEveryChord = false,
  });

  final SheetTimelineController controller;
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
  final ValueChanged<ChordEvent>? onChordTap;
  final bool opensEveryChord;

  @override
  Widget build(BuildContext context) => TimelineSurface(
    controller: controller,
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
      onChordTap: onChordTap,
      opensEveryChord: opensEveryChord,
    ),
  );
}
