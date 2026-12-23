import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../timeline/chord_widgets.dart';
import '../timeline/sheet_timeline.dart';
import 'practice_actions.dart';
import 'practice_buttons.dart';
import 'practice_header.dart';
import 'sheet_host.dart';
import 'split_pill.dart';

const _gap = 8.0;

class PracticeLayout extends StatelessWidget {
  const PracticeLayout({
    super.key,
    required this.actions,
    required this.video,
    required this.videoMinSide,
    required this.onBack,
  });

  static const _narrowestPanel = 340.0;
  static const _chordsOnlyWidth = 160.0;

  final PracticeActions actions;
  final Widget? video;
  final double videoMinSide;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final screen = constraints.biggest;
      return screen.width > screen.height
          ? _buildLandscape(screen)
          : _buildPortrait(screen);
    },
  );

  Widget _buildPortrait(Size screen) => Column(
    children: [
      _buildHeader(),
      if (video case final video?)
        _VideoBand(
          actions: actions,
          video: video,
          videoMinSide: videoMinSide,
          screen: screen,
        )
      else ...[
        SizedBox(height: 56, child: _FittedChords(actions: actions)),
        _PillRow(actions: actions),
      ],
      Expanded(child: _buildTimelinePanel()),
    ],
  );

  Widget _buildLandscape(Size screen) => Row(
    children: [
      SizedBox(
        width: _sideColumnWidth(screen),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              if (video case final video?)
                SizedBox(height: videoMinSide, child: video)
              else
                Expanded(child: _FittedChords(actions: actions)),
              Expanded(child: _StackedPills(actions: actions)),
            ],
          ),
        ),
      ),
      Expanded(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildTimelinePanel()),
          ],
        ),
      ),
    ],
  );

  Widget _buildHeader() => PracticeHeader(actions: actions, onBack: onBack);

  Widget _buildTimelinePanel() => SheetHost(
    navigatorKey: actions.sheetNavigator,
    child: _TimelineWithToolbar(actions: actions),
  );

  double _sideColumnWidth(Size screen) => max(
    video == null ? _chordsOnlyWidth : videoMinSide,
    min(screen.width * 0.36, screen.width - _narrowestPanel),
  );
}

class _VideoBand extends StatelessWidget {
  const _VideoBand({
    required this.actions,
    required this.video,
    required this.videoMinSide,
    required this.screen,
  });

  static const _chordHeight = 40.0;

  final PracticeActions actions;
  final Widget video;
  final double videoMinSide;
  final Size screen;

  @override
  Widget build(BuildContext context) {
    final pillsHeight = _StackedPills.heightFor(context);
    final height = max(
      videoMinSide,
      min(pillsHeight + _chordHeight, screen.height * 0.4),
    );
    return SizedBox(
      height: height,
      child: Row(
        children: [
          SizedBox(width: max(videoMinSide, screen.width * 0.54), child: video),
          Expanded(
            child: Column(
              children: [
                Expanded(child: _FittedChords(actions: actions)),
                SizedBox(
                  height: min(pillsHeight, height),
                  child: _StackedPills(actions: actions),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PillRow extends StatelessWidget {
  const _PillRow({required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _gap, vertical: 4),
    child: Row(
      children: [
        Expanded(child: MarkerPill(actions: actions)),
        const SizedBox(width: _gap),
        Expanded(child: LoopPill(actions: actions)),
      ],
    ),
  );
}

class _StackedPills extends StatelessWidget {
  const _StackedPills({required this.actions});

  static double heightFor(BuildContext context) =>
      2 * SplitPill.heightFor(context) + 3 * _gap;

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => _FillOrScroll(
    minHeight: heightFor(context),
    child: Padding(
      padding: const EdgeInsets.all(_gap),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          MarkerPill(actions: actions),
          LoopPill(actions: actions),
        ],
      ),
    ),
  );
}

class _TimelineWithToolbar extends StatelessWidget {
  const _TimelineWithToolbar({required this.actions});

  static const _toolbarHeight = 60.0;
  static const _minTimelineHeight = 160.0;

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final controller = actions.controller;
    return Stack(
      children: [
        Positioned.fill(
          bottom: _toolbarHeight,
          child: _FillOrScroll(
            minHeight: _minTimelineHeight,
            child: _Timeline(actions: actions),
          ),
        ),
        Positioned(
          left: 0,
          right: PlayButton.size + 2 * _gap,
          bottom: 0,
          height: _toolbarHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              AddMarkerButton(actions: actions),
              AddChordButton(actions: actions),
              SkipButton(controller: controller, forward: false),
              SkipButton(controller: controller, forward: true),
            ],
          ),
        ),
        Positioned(
          right: _gap,
          bottom: _gap,
          child: PlayButton(controller: controller),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final controller = actions.controller;
    if (controller.isLoading) return const _Loading();
    return SheetTimeline(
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
  }
}

class _FillOrScroll extends StatelessWidget {
  const _FillOrScroll({required this.minHeight, required this.child});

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

class _FittedChords extends StatelessWidget {
  const _FittedChords({required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: max(constraints.maxWidth, 160)),
          child: ChordDisplay(
            chords: actions.controller.chords,
            position: actions.controller.player.position,
          ),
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
