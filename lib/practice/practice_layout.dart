import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/toast.dart';
import '../l10n/app_localizations.dart';
import '../timeline/chord_widgets.dart';
import '../timeline/sheet_timeline.dart';
import 'chord_editor_panel.dart';
import 'chord_lens.dart';
import 'control_bar.dart';
import 'edited_chord_display.dart';
import 'practice_actions.dart';
import 'practice_header.dart';
import 'sheet_host.dart';
import 'version_switch.dart';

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
  static const _chordsBelowVideo = 44.0;
  static const _smallestEditor = 120.0;

  final PracticeActions actions;
  final Widget? video;
  final double videoMinSide;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([actions.popupReach, actions.editing]),
    builder: (context, _) => LayoutBuilder(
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
      chordsBelowVideo: actions.controller.isTransposed
          ? VersionSwitch.height + 4
          : _chordsBelowVideo,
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
              Expanded(child: _ChordsAndVersion(actions: actions)),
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
        actions.popupReach.value == PopupReach.aboveBar &&
        !actions.editing.isOpen;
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
    if (actions.editing.isOpen) {
      final height = timelineHeight + _barSpace(context, width);
      return [
        _buildHost(context, barSpace: height),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: max(_smallestEditor, height - ChordLens.height),
          ),
          child: ChordEditorPanel(actions: actions),
        ),
      ];
    }
    final sheetsCoverBar = switch (actions.popupReach.value) {
      PopupReach.aboveBar => timelineHeight < _enoughForLists,
      PopupReach.overShortBar => timelineHeight < _enoughForSheets,
      PopupReach.overBar => true,
    };
    return [
      _buildHost(
        context,
        barSpace: sheetsCoverBar ? 0 : _barSpace(context, width),
        barHeightWithin: sheetsCoverBar
            ? ControlBar.heightFor(context, width)
            : 0,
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
    double barHeightWithin = 0,
  }) => Expanded(
    child: _AboveBar(
      barSpace: barSpace,
      child: ToastArea(
        toasts: actions.toasts,
        bottomInset: barHeightWithin,
        child: SheetHost(
          navigatorKey: actions.sheetNavigator,
          child: Column(
            children: [
              if (actions.editing.isOpen)
                Flexible(flex: 0, child: ChordLens(editing: actions.editing)),
              Expanded(
                key: const ValueKey('timeline'),
                child: _FillOrScroll(
                  minHeight: _Timeline.minHeight,
                  child: _Timeline(actions: actions),
                ),
              ),
              if (barHeightWithin > 0) ControlBar(actions: actions),
            ],
          ),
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
              Expanded(child: _ChordsAndVersion(actions: actions)),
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
    required double chordsBelowVideo,
  }) {
    if (videoMinSide == null) {
      final height = available >= _largeChords ? _largeChords : _smallChords;
      return _MediaSizes._(video: Size.zero, height: height);
    }
    final videoHeight = min(
      max(videoMinSide, screen.width * 9 / 16),
      available - chordsBelowVideo,
    );
    if (videoHeight >= videoMinSide) {
      return _MediaSizes._(
        video: Size(screen.width, videoHeight),
        height: videoHeight + chordsBelowVideo,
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
  static const _leastUncovered = 100.0;

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final controller = actions.controller;
    if (controller.isLoading) return const _Loading();
    return ValueListenableBuilder(
      valueListenable: actions.timelineCover,
      builder: (context, cover, timeline) => LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: EdgeInsets.only(
            bottom: min(cover, max(0, constraints.maxHeight - _leastUncovered)),
          ),
          child: timeline,
        ),
      ),
      child: SheetTimeline(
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
        onChordTap: actions.editChord,
        opensEveryChord: actions.editing.isOpen,
      ),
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

class _ChordsAndVersion extends StatelessWidget {
  const _ChordsAndVersion({required this.actions});

  static const _enoughForBothInOneRow = 300.0;

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) {
    final chords = _FittedChords(actions: actions);
    if (!actions.controller.isTransposed) return chords;
    final versions = VersionSwitch(controller: actions.controller);
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= _enoughForBothInOneRow
          ? Row(
              children: [
                Expanded(child: chords),
                versions,
                const SizedBox(width: 8),
              ],
            )
          : Column(
              children: [
                Expanded(child: chords),
                Padding(padding: const EdgeInsets.all(4), child: versions),
              ],
            ),
    );
  }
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
          child: actions.editing.isOpen
              ? EditedChordDisplay(editing: actions.editing)
              : ChordDisplay(
                  chords: actions.controller.chords,
                  position: actions.controller.player.position,
                  onEdit: actions.editChord,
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
