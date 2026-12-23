import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../timeline/chord_widgets.dart';
import '../timeline/practice_timeline.dart';
import '../timeline/sheet_timeline.dart';
import 'practice_actions.dart';
import 'practice_buttons.dart';
import 'practice_controller.dart';
import 'sheet_host.dart';
import 'split_pill.dart';

class PracticeParts {
  const PracticeParts({
    required this.actions,
    required this.header,
    required this.video,
    required this.videoMinSide,
  });

  static const _narrowestPanel = 340.0;

  final PracticeActions actions;
  final Widget header;
  final Widget? video;
  final double videoMinSide;

  PracticeController get controller => actions.controller;

  Widget get chords => ChordDisplay(
    chords: controller.chords,
    position: controller.player.position,
  );
  Widget get markerPill => MarkerPill(actions: actions);
  Widget get loopPill => LoopPill(actions: actions);
  Widget get addMarker => AddMarkerButton(actions: actions);
  Widget get addChord => AddChordButton(actions: actions);
  Widget get skipBack => SkipButton(controller: controller, forward: false);
  Widget get skipForward => SkipButton(controller: controller, forward: true);
  Widget play(double size) => PlayButton(controller: controller, size: size);

  Widget get pills => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Row(
      children: [
        Expanded(child: markerPill),
        const SizedBox(width: 8),
        Expanded(child: loopPill),
      ],
    ),
  );

  Widget get rowTimeline => controller.isLoading
      ? const _Loading()
      : PracticeTimeline(
          duration: controller.duration,
          position: controller.player.position,
          isPlaying: controller.wantsToPlay,
          markers: controller.markers,
          chords: controller.chords,
          activeLoop: controller.activeLoop,
          pendingLoopStart: controller.pendingLoopStart,
          onSeek: controller.seekByUser,
          onMarkerMoved: controller.moveMarker,
          onMarkerLongPress: actions.editMarker,
          onLoopChanged: controller.moveLoopEdges,
          onChordMoved: controller.moveChord,
          onChordLongPress: actions.editChord,
        );

  Widget get sheetTimeline => controller.isLoading
      ? const _Loading()
      : SheetTimeline(
          duration: controller.duration,
          position: controller.player.position,
          isPlaying: controller.wantsToPlay,
          markers: controller.markers,
          chords: controller.chords,
          activeLoop: controller.activeLoop,
          pendingLoopStart: controller.pendingLoopStart,
          onSeek: controller.seekByUser,
          onMarkerMoved: controller.moveMarker,
          onMarkerLongPress: actions.editMarker,
          onLoopChanged: controller.moveLoopEdges,
          onChordMoved: controller.moveChord,
          onChordLongPress: actions.editChord,
        );

  Widget hostSheets(Widget child) =>
      SheetHost(navigatorKey: actions.sheetNavigator, child: child);

  double flatVideoHeight(Size screen) =>
      max(videoMinSide, min(screen.width * 9 / 16, screen.height * 0.24));

  double sideColumnWidth(Size screen) => max(
    video == null ? 160 : videoMinSide,
    min(screen.width * 0.36, screen.width - _narrowestPanel),
  );
}

class FillOrScroll extends StatelessWidget {
  const FillOrScroll({super.key, required this.minHeight, required this.child});

  final double minHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxHeight >= minHeight
        ? child
        : SingleChildScrollView(
            child: SizedBox(height: minHeight, child: child),
          ),
  );
}

class TimelinePanel extends StatelessWidget {
  const TimelinePanel({
    super.key,
    required this.timeline,
    required this.pills,
    required this.bar,
  });

  static const _barHeight = 72.0;
  static const _minTimelineHeight = 100.0;

  final Widget timeline;
  final Widget pills;
  final Widget bar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final needed =
          SplitPill.heightFor(context) + 8 + _barHeight + _minTimelineHeight;
      final isRoomy = constraints.maxHeight >= needed;
      return Column(
        children: [
          Expanded(
            child: isRoomy
                ? timeline
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        pills,
                        SizedBox(height: 140, child: timeline),
                      ],
                    ),
                  ),
          ),
          if (isRoomy) pills,
          bar,
        ],
      );
    },
  );
}

class ChordsAboveTimeline extends StatelessWidget {
  const ChordsAboveTimeline({super.key, required this.parts});

  static const _minTimelineHeight = 100.0;
  static const _timelineHeightBesideChords = 140.0;
  static const _smallChordHeight = 44.0;
  static const _largeChordHeight = 72.0;

  final PracticeParts parts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final free = constraints.maxHeight - _timelineHeightBesideChords;
      final chordHeight = free >= 2 * _largeChordHeight
          ? _largeChordHeight
          : free >= _smallChordHeight
          ? _smallChordHeight
          : 0.0;
      return FillOrScroll(
        minHeight: _minTimelineHeight,
        child: Column(
          children: [
            if (chordHeight > 0) ChordStrip(parts: parts, height: chordHeight),
            Expanded(child: parts.rowTimeline),
          ],
        ),
      );
    },
  );
}

class ChordStrip extends StatelessWidget {
  const ChordStrip({super.key, required this.parts, required this.height});

  final PracticeParts parts;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: FittedChords(parts: parts),
  );
}

class FittedChords extends StatelessWidget {
  const FittedChords({super.key, required this.parts});

  final PracticeParts parts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: max(constraints.maxWidth, 160)),
          child: parts.chords,
        ),
      ),
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(AppLocalizations.of(context).practiceLoading),
        ],
      ),
    ),
  );
}
