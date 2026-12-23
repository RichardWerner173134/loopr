import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../timeline/chord_widgets.dart';
import '../timeline/sheet_timeline.dart';
import 'control_bar.dart';
import 'practice_actions.dart';
import 'practice_header.dart';
import 'sheet_host.dart';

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
  static const _enoughForLists = 120.0;
  static const _enoughForSheets = 240.0;
  static const _comfortableTimeline = 280.0;

  final PracticeActions actions;
  final Widget? video;
  final double videoMinSide;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: actions.popupReach,
    builder: (context, _, _) => LayoutBuilder(
      builder: (context, constraints) {
        final screen = constraints.biggest;
        return screen.width > screen.height
            ? _buildLandscape(context, screen)
            : _buildPortrait(context, screen);
      },
    ),
  );

  Widget _buildPortrait(BuildContext context, Size screen) {
    final available =
        screen.height -
        PracticeHeader.heightFor(context) -
        _barSpace(context, screen.width);
    final media = _MediaSizes.portrait(
      screen,
      available: available - _comfortableTimeline,
      videoMinSide: video == null ? null : videoMinSide,
    );
    return Column(
      children: [
        _buildHeader(),
        SizedBox(
          height: media.height,
          child: Flex(
            direction: media.isSideBySide ? Axis.horizontal : Axis.vertical,
            children: [
              if (video case final video?)
                SizedBox.fromSize(size: media.video, child: video),
              Expanded(child: _FittedChords(actions: actions)),
            ],
          ),
        ),
        ..._buildTimelineAndBar(
          context,
          width: screen.width,
          timelineHeight: available - media.height,
        ),
      ],
    );
  }

  Widget _buildLandscape(BuildContext context, Size screen) {
    final barSpace = _barSpace(context, screen.width);
    final barSpansScreen =
        ControlBar.fitsOneRow(context, screen.width) &&
        screen.height - barSpace >= videoMinSide &&
        actions.popupReach.value == PopupReach.aboveBar;
    final panelWidth = screen.width - _sideColumnWidth(screen);
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _buildSideColumn(screen, clearOfNavigationBar: !barSpansScreen),
              Expanded(
                child: Column(
                  children: [
                    _buildHeader(),
                    if (barSpansScreen)
                      _buildHost(context, barSpace: barSpace)
                    else
                      ..._buildTimelineAndBar(
                        context,
                        width: panelWidth,
                        timelineHeight:
                            screen.height -
                            PracticeHeader.heightFor(context) -
                            _barSpace(context, panelWidth),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (barSpansScreen) ...[
          ControlBar(actions: actions),
          const _NavigationBarSpace(),
        ],
      ],
    );
  }

  List<Widget> _buildTimelineAndBar(
    BuildContext context, {
    required double width,
    required double timelineHeight,
  }) {
    final sheetsCoverBar = switch (actions.popupReach.value) {
      PopupReach.aboveBar => timelineHeight < _enoughForLists,
      PopupReach.overShortBar => timelineHeight < _enoughForSheets,
      PopupReach.overBar => true,
    };
    return [
      _buildHost(
        context,
        barSpace: sheetsCoverBar ? 0 : _barSpace(context, width),
        barWithin: sheetsCoverBar,
      ),
      if (!sheetsCoverBar) ...[
        ControlBar(actions: actions),
        const _NavigationBarSpace(),
      ],
    ];
  }

  Widget _buildHost(
    BuildContext context, {
    required double barSpace,
    bool barWithin = false,
  }) => Expanded(
    child: _AboveBar(
      barSpace: barSpace,
      child: SheetHost(
        navigatorKey: actions.sheetNavigator,
        child: Column(
          children: [
            Expanded(
              child: _FillOrScroll(
                minHeight: _Timeline.minHeight,
                child: _Timeline(actions: actions),
              ),
            ),
            if (barWithin) ControlBar(actions: actions),
          ],
        ),
      ),
    ),
  );

  Widget _buildSideColumn(Size screen, {required bool clearOfNavigationBar}) =>
      SizedBox(
        width: _sideColumnWidth(screen),
        child: SafeArea(
          top: false,
          bottom: clearOfNavigationBar,
          child: Column(
            children: [
              if (video case final video?)
                SizedBox(height: videoMinSide, child: video),
              Expanded(child: _FittedChords(actions: actions)),
            ],
          ),
        ),
      );

  Widget _buildHeader() => PracticeHeader(actions: actions, onBack: onBack);

  double _barSpace(BuildContext context, double width) =>
      ControlBar.heightFor(context, width) +
      MediaQuery.paddingOf(context).bottom;

  double _sideColumnWidth(Size screen) => max(
    video == null ? _chordsOnlyWidth : videoMinSide,
    min(screen.width * 0.36, screen.width - _narrowestPanel),
  );
}

class _MediaSizes {
  const _MediaSizes._({
    required this.video,
    required this.height,
    this.isSideBySide = false,
  });

  factory _MediaSizes.portrait(
    Size screen, {
    required double available,
    required double? videoMinSide,
  }) {
    if (videoMinSide == null) {
      final height = available >= _largeChords ? _largeChords : _smallChords;
      return _MediaSizes._(video: Size.zero, height: height);
    }
    final videoHeight = min(
      max(videoMinSide, screen.width * 9 / 16),
      available - _chordsBelowVideo,
    );
    if (videoHeight >= videoMinSide) {
      return _MediaSizes._(
        video: Size(screen.width, videoHeight),
        height: videoHeight + _chordsBelowVideo,
      );
    }
    return _MediaSizes._(
      video: Size(max(videoMinSide, screen.width * 0.54), videoMinSide),
      height: videoMinSide,
      isSideBySide: true,
    );
  }

  static const _largeChords = 72.0;
  static const _smallChords = 56.0;
  static const _chordsBelowVideo = 44.0;

  final Size video;
  final double height;
  final bool isSideBySide;
}

class _NavigationBarSpace extends StatelessWidget {
  const _NavigationBarSpace();

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: MediaQuery.paddingOf(context).bottom);
}

class _AboveBar extends StatelessWidget {
  const _AboveBar({required this.barSpace, required this.child});

  final double barSpace;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    double above(double bottom) => max(0, bottom - barSpace);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(bottom: above(media.padding.bottom)),
        viewPadding: media.viewPadding.copyWith(
          bottom: above(media.viewPadding.bottom),
        ),
        viewInsets: media.viewInsets.copyWith(
          bottom: above(media.viewInsets.bottom),
        ),
      ),
      child: child,
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.actions});

  static const minHeight = 160.0;

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final controller = actions.controller;
    if (controller.isLoading) return const _Loading();
    return SheetTimeline(
      controller: actions.timeline,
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
