import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../timeline/chord_widgets.dart';
import '../timeline/practice_timeline.dart';
import 'practice_controller.dart';
import 'practice_controls.dart';
import 'practice_format.dart';
import 'practice_notice.dart';
import 'practice_sheets.dart';
import 'practice_status_strip.dart';

class PracticePanel extends StatelessWidget {
  const PracticePanel({
    super.key,
    required this.controller,
    required this.notices,
    required this.onBack,
  });

  static const _headerHeight = 48.0;
  static const _titleMinPanelHeight = 420.0;
  static const _minTimelineHeight = 80.0;
  static const _roomySongViewHeight = 280.0;

  final PracticeController controller;
  final PracticeNoticeController notices;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    body: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => LayoutBuilder(builder: _buildLayout),
      ),
    ),
  );

  Widget _buildLayout(BuildContext context, BoxConstraints constraints) {
    final singleRow =
        constraints.maxWidth >= PracticeControls.singleRowMinWidth;
    final showTitle = constraints.maxHeight >= _titleMinPanelHeight;
    final fixedHeight =
        (showTitle ? _headerHeight : 0) +
        PracticeStatusStrip.heightFor(context) +
        PracticeControls.heightFor(singleRow: singleRow);
    final strip = PracticeStatusStrip(
      controller: controller,
      notices: notices,
      onEditLoop: (loop) => _editLoop(context, loop),
    );
    final header = showTitle
        ? _buildHeader(context)
        : Row(
            children: [
              _buildBackButton(context),
              Expanded(child: strip),
            ],
          );
    final controls = _buildControls(context, singleRow: singleRow);
    if (constraints.maxHeight < fixedHeight + _minTimelineHeight) {
      return SingleChildScrollView(
        child: Column(
          children: [
            header,
            controls,
            if (showTitle) strip,
            _buildSongView(context, compact: true),
          ],
        ),
      );
    }
    return Column(
      children: [
        header,
        Expanded(
          child: LayoutBuilder(
            builder: (context, area) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: area.maxHeight),
                child: Center(
                  child: _buildSongView(
                    context,
                    compact: area.maxHeight < _roomySongViewHeight,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showTitle) strip,
        controls,
      ],
    );
  }

  Widget _buildHeader(BuildContext context) => SizedBox(
    height: _headerHeight,
    child: Row(
      children: [
        _buildBackButton(context),
        const SizedBox(width: 8),
        Expanded(
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.6,
            child: Text(
              controller.song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        const SizedBox(width: 12),
      ],
    ),
  );

  Widget _buildBackButton(BuildContext context) => IconButton(
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    tooltip: AppLocalizations.of(context).practiceBack,
    onPressed: onBack,
    icon: const BackButtonIcon(),
  );

  Widget _buildSongView(BuildContext context, {required bool compact}) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: compact
                  ? MediaQuery.textScalerOf(context).scale(44)
                  : double.infinity,
            ),
            child: ChordDisplay(
              chords: controller.chords,
              position: controller.player.position,
            ),
          ),
          SizedBox(
            height: compact ? 148 : 196,
            child: controller.isLoading
                ? null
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
                    onMarkerLongPress: (marker) => _editMarker(context, marker),
                    onLoopChanged: controller.updateLoop,
                    onChordMoved: controller.moveChord,
                    onChordLongPress: (chord) => _editChord(context, chord),
                  ),
          ),
        ],
      );

  Widget _buildControls(BuildContext context, {required bool singleRow}) =>
      PracticeControls(
        controller: controller,
        singleRow: singleRow,
        onSpeed: () => _chooseSpeed(context),
        onLoop: controller.activeLoop == null
            ? controller.tapLoopPoint
            : controller.deactivateLoop,
        onMarker: () => _addMarker(context),
        onChord: () => _addChord(context),
      );

  Future<void> _chooseSpeed(BuildContext context) async {
    final snapshot = controller.snapshot;
    final speed = await showSpeedSheet(
      context,
      speeds: snapshot.availableSpeeds,
      current: snapshot.speed,
    );
    if (speed != null && context.mounted) await controller.setSpeed(speed);
  }

  Future<void> _addMarker(BuildContext context) async {
    final marker = await controller.addMarker();
    if (marker == null || !context.mounted) return;
    final l10n = AppLocalizations.of(context);
    _showNotice(
      context,
      l10n.practiceMarkerAdded(formatTime(l10n, marker.position)),
      actionLabel: l10n.practiceMarkerName,
      onAction: () => _renameMarker(context, marker),
    );
  }

  Future<void> _editMarker(BuildContext context, Marker marker) async {
    final l10n = AppLocalizations.of(context);
    final action = await showEntryActions(
      context,
      title:
          marker.name ??
          l10n.practiceMarkerAt(formatTime(l10n, marker.position)),
      editLabel: l10n.commonRename,
    );
    if (!context.mounted) return;
    switch (action) {
      case EntryAction.edit:
        await _renameMarker(context, marker);
      case EntryAction.delete:
        _showUndo(
          context,
          l10n.practiceMarkerDeleted,
          () => controller.restoreMarker(marker),
        );
        await controller.deleteMarker(marker.id!);
      case null:
        return;
    }
  }

  Future<void> _renameMarker(BuildContext context, Marker marker) async {
    if (!context.mounted) return;
    final name = await showNameSheet(
      context,
      title: AppLocalizations.of(context).practiceMarkerNameTitle,
      initialName: marker.name,
    );
    if (name != null && context.mounted) {
      await controller.renameMarker(marker.id!, name);
    }
  }

  Future<void> _addChord(BuildContext context) async {
    final position = controller.currentPosition;
    final symbol = await showChordPicker(context);
    if (symbol != null && context.mounted) {
      await controller.addChord(position, symbol);
    }
  }

  Future<void> _editChord(BuildContext context, ChordEvent chord) async {
    final l10n = AppLocalizations.of(context);
    final action = await showEntryActions(
      context,
      title: l10n.practiceChordAt(
        chord.chord.label,
        formatTime(l10n, chord.position),
      ),
      editLabel: l10n.practiceChordEdit,
    );
    if (!context.mounted) return;
    switch (action) {
      case EntryAction.edit:
        final symbol = await showChordPicker(context, initial: chord.chord);
        if (symbol != null && context.mounted) {
          await controller.changeChord(chord.id!, symbol);
        }
      case EntryAction.delete:
        _showUndo(
          context,
          l10n.practiceChordDeleted(chord.chord.label),
          () => controller.restoreChord(chord),
        );
        await controller.deleteChord(chord.id!);
      case null:
        return;
    }
  }

  Future<void> _editLoop(BuildContext context, LoopRegion loop) async {
    final id = loop.id!;
    final action = await showLoopSheet(
      context,
      controller: controller,
      loopId: id,
    );
    if (!context.mounted) return;
    final current = controller.loopById(id);
    if (action == null || current == null) return;
    final l10n = AppLocalizations.of(context);
    switch (action) {
      case LoopAction.rename:
        final name = await showNameSheet(
          context,
          title: l10n.practiceLoopNameTitle,
          initialName: current.name,
        );
        if (name != null && context.mounted) {
          await controller.renameLoop(id, name);
        }
      case LoopAction.delete:
        final wasActive = controller.activeLoop?.id == id;
        _showUndo(
          context,
          l10n.practiceLoopDeleted,
          () => controller.restoreLoop(current, activate: wasActive),
        );
        await controller.deleteLoop(id);
    }
  }

  void _showUndo(BuildContext context, String text, VoidCallback undo) =>
      _showNotice(
        context,
        text,
        actionLabel: AppLocalizations.of(context).practiceUndo,
        onAction: undo,
      );

  void _showNotice(
    BuildContext context,
    String text, {
    required String actionLabel,
    required VoidCallback onAction,
  }) => notices.show(
    PracticeNotice(text, actionLabel: actionLabel, onAction: onAction),
    keepLonger: MediaQuery.accessibleNavigationOf(context),
  );
}
