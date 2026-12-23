import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../timeline/chord_widgets.dart';
import 'loop_edges.dart';
import 'loop_sheets.dart';
import 'marker_sheets.dart';
import 'practice_controller.dart';
import 'practice_format.dart';
import 'practice_notice.dart';
import 'practice_sheets.dart';

class PracticeActions {
  const PracticeActions({
    required this.controller,
    required this.notices,
    required this.sheetNavigator,
  });

  final PracticeController controller;
  final PracticeNoticeController notices;
  final GlobalKey<NavigatorState> sheetNavigator;

  BuildContext get _context => sheetNavigator.currentContext!;
  bool get _isOpen => sheetNavigator.currentContext?.mounted ?? false;
  AppLocalizations get _l10n => AppLocalizations.of(_context);

  Future<void> chooseSpeed() async {
    final snapshot = controller.snapshot;
    final speed = await showSpeedSheet(
      _context,
      speeds: snapshot.availableSpeeds,
      current: snapshot.speed,
    );
    if (speed != null && _isOpen) await controller.setSpeed(speed);
  }

  Future<void> addMarker() async {
    final marker = await controller.addMarker();
    if (marker == null || !_isOpen) return;
    _showNotice(
      _l10n.practiceMarkerAdded(formatTime(_l10n, marker.position)),
      actionLabel: _l10n.practiceMarkerName,
      onAction: () => renameMarker(marker),
    );
  }

  Future<void> openMarkers() => showMarkerSheet(_context, actions: this);

  Future<void> renameMarker(Marker marker) async {
    if (!_isOpen) return;
    final name = await showNameSheet(
      _context,
      title: _l10n.practiceMarkerNameTitle,
      initialName: marker.name,
    );
    if (name != null && _isOpen) {
      await controller.renameMarker(marker.id!, name);
    }
  }

  Future<void> deleteMarker(Marker marker) async {
    final deleted = controller.markerForUndo(marker.id!);
    if (deleted == null) return;
    _showUndo(
      _l10n.practiceMarkerDeleted,
      () => controller.restoreMarker(deleted),
    );
    await controller.deleteMarker(marker.id!);
  }

  Future<void> editMarker(Marker marker) async {
    final action = await showEntryActions(
      _context,
      title:
          marker.name ??
          _l10n.practiceMarkerAt(formatTime(_l10n, marker.position)),
      editLabel: _l10n.commonRename,
    );
    if (!_isOpen) return;
    switch (action) {
      case EntryAction.edit:
        await renameMarker(marker);
      case EntryAction.delete:
        await deleteMarker(marker);
      case null:
        return;
    }
  }

  Future<void> openLoops() => showLoopSheet(_context, actions: this);

  Future<void> createLoopFromMarkers() async {
    final pair = await showMarkerPairSheet(
      _context,
      markers: controller.markers,
    );
    if (pair == null || !_isOpen) return;
    await controller.createLoopFromMarkers(pair.$1, pair.$2);
  }

  Future<void> editLoop(LoopRegion loop) =>
      showLoopEditor(_context, actions: this, loopId: loop.id!);

  Future<void> chooseLoopEdge(LoopRegion loop, LoopEdge edge) async {
    final choice = await showEdgeReferenceSheet(
      _context,
      loop: loop,
      edge: edge,
      markers: controller.markers,
    );
    if (choice == null || !_isOpen) return;
    final marker = choice.marker;
    marker == null
        ? await controller.detachLoopEdge(loop.id!, edge)
        : await controller.bindLoopEdge(loop.id!, edge, marker);
  }

  Future<void> renameLoop(LoopRegion loop) async {
    final name = await showNameSheet(
      _context,
      title: _l10n.practiceLoopNameTitle,
      initialName: loop.name,
    );
    if (name != null && _isOpen) await controller.renameLoop(loop.id!, name);
  }

  Future<void> deleteLoop(LoopRegion loop) async {
    final wasActive = controller.activeLoop?.id == loop.id;
    _showUndo(
      _l10n.practiceLoopDeleted,
      () => controller.restoreLoop(loop, activate: wasActive),
    );
    await controller.deleteLoop(loop.id!);
  }

  Future<void> addChord() async {
    final position = controller.currentPosition;
    final symbol = await _pickChord();
    if (symbol != null && _isOpen) await controller.addChord(position, symbol);
  }

  Future<ChordSymbol?> _pickChord({ChordSymbol? initial}) =>
      showChordPicker(_context, initial: initial);

  Future<void> editChord(ChordEvent chord) async {
    final action = await showEntryActions(
      _context,
      title: _l10n.practiceChordAt(
        chord.chord.label,
        formatTime(_l10n, chord.position),
      ),
      editLabel: _l10n.practiceChordEdit,
    );
    if (!_isOpen) return;
    switch (action) {
      case EntryAction.edit:
        final symbol = await _pickChord(initial: chord.chord);
        if (symbol != null && _isOpen) {
          await controller.changeChord(chord.id!, symbol);
        }
      case EntryAction.delete:
        _showUndo(
          _l10n.practiceChordDeleted(chord.chord.label),
          () => controller.restoreChord(chord),
        );
        await controller.deleteChord(chord.id!);
      case null:
        return;
    }
  }

  void _showUndo(String text, VoidCallback undo) =>
      _showNotice(text, actionLabel: _l10n.practiceUndo, onAction: undo);

  void _showNotice(
    String text, {
    required String actionLabel,
    required VoidCallback onAction,
  }) => notices.show(
    PracticeNotice(text, actionLabel: actionLabel, onAction: onAction),
    keepLonger: MediaQuery.accessibleNavigationOf(_context),
  );
}
