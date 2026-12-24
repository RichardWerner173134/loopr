import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../app/toast.dart';
import '../timeline/chord_widgets.dart';
import '../timeline/sheet_timeline.dart';
import 'key_sheet.dart';
import 'loop_edges.dart';
import 'loop_sheets.dart';
import 'marker_sheets.dart';
import 'practice_controller.dart';
import 'practice_format.dart';
import 'practice_sheets.dart';
import 'speed_sheet.dart';

enum _PopupButton { speed, key, markers, loops, chord }

enum PlaceList { markers, loops }

enum PopupReach { aboveBar, overShortBar, overBar }

class PracticeActions {
  PracticeActions({
    required this.controller,
    required this.toasts,
    required this.sheetNavigator,
    required this.popups,
    required this.timeline,
  });

  final PracticeController controller;
  final ToastController toasts;
  final GlobalKey<NavigatorState> sheetNavigator;
  final PopupHost popups;
  final SheetTimelineController timeline;
  final openList = ValueNotifier<PlaceList?>(null);
  final popupReach = ValueNotifier(PopupReach.aboveBar);
  final timelineCover = ValueNotifier<double>(0);

  Object? _latestPopup;

  BuildContext get _context => sheetNavigator.currentContext!;
  bool get _isOpen => sheetNavigator.currentContext?.mounted ?? false;
  AppLocalizations get _l10n => AppLocalizations.of(_context);

  void dispose() {
    openList.dispose();
    popupReach.dispose();
    timelineCover.dispose();
  }

  Future<T?> _show<T>(
    Future<T?> Function(BuildContext context) open, {
    _PopupButton? button,
    PopupReach reach = PopupReach.overBar,
  }) {
    final popup = Object();
    return popups.show(
      _context,
      button: button,
      typedInputHint: _l10n.practiceInputOpen,
      onGone: () {
        if (_latestPopup == popup && _isOpen) {
          popupReach.value = PopupReach.aboveBar;
          timelineCover.value = 0;
        }
      },
      open: (context) {
        _latestPopup = popup;
        popupReach.value = reach;
        timelineCover.value = 0;
        return open(context);
      },
    );
  }

  Future<void> _showList(
    PlaceList list,
    _PopupButton button,
    Future<void> Function(BuildContext context) open,
  ) => _show(
    (context) async {
      openList.value = list;
      await open(context);
      if (openList.value == list && _isOpen) openList.value = null;
    },
    button: button,
    reach: PopupReach.aboveBar,
  );

  bool get _mayReturn => _isOpen && !popups.isOpen;

  Future<void> chooseSpeed() => _show(
    (context) => showSpeedSheet(context, controller: controller),
    button: _PopupButton.speed,
    reach: PopupReach.overShortBar,
  );

  Future<void> chooseKey() => _show(
    (context) => showKeySheet(
      context,
      controller: controller,
      coveredHeight: timelineCover,
    ),
    button: _PopupButton.key,
    reach: PopupReach.aboveBar,
  );

  Future<void> addMarker() async {
    final marker = await controller.addMarker();
    if (marker == null || !_isOpen) return;
    _showToast(
      _l10n.practiceMarkerAdded(formatTime(_l10n, marker.position)),
      actionLabel: _l10n.practiceMarkerName,
      onAction: () => renameMarker(marker),
    );
  }

  Future<void> openMarkers() => _showList(
    PlaceList.markers,
    _PopupButton.markers,
    (context) => showMarkerList(context, actions: this),
  );

  Future<void> editMarkerInList(Marker marker) async {
    final changed = await editMarker(marker);
    if (changed && _mayReturn) await openMarkers();
  }

  Future<void> editLoopInList(LoopRegion loop) async {
    final action = await _show(
      (context) => showEntryActions(
        context,
        title: loopLabel(_l10n, loop),
        editLabel: _l10n.practiceEdit,
      ),
      reach: PopupReach.overShortBar,
    );
    if (!_isOpen) return;
    switch (action) {
      case EntryAction.edit:
        await editLoop(loop);
      case EntryAction.delete:
        await deleteLoop(loop);
        if (_mayReturn) await openLoops();
      case null:
        return;
    }
  }

  Future<bool> renameMarker(Marker marker) async {
    if (!_isOpen) return false;
    final name = await _show(
      (context) => showNameSheet(
        context,
        title: _l10n.practiceMarkerNameTitle,
        initialName: marker.name,
      ),
    );
    if (name == null || !_isOpen) return false;
    await controller.renameMarker(marker.id!, name);
    return true;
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

  Future<bool> editMarker(Marker marker) async {
    final action = await _show(
      (context) => showEntryActions(
        context,
        title:
            marker.name ??
            _l10n.practiceMarkerAt(formatTime(_l10n, marker.position)),
        editLabel: _l10n.commonRename,
      ),
      reach: PopupReach.overShortBar,
    );
    if (!_isOpen) return false;
    switch (action) {
      case EntryAction.edit:
        return renameMarker(marker);
      case EntryAction.delete:
        await deleteMarker(marker);
        return true;
      case null:
        return false;
    }
  }

  Future<void> openLoops() => _showList(
    PlaceList.loops,
    _PopupButton.loops,
    (context) => showLoopList(context, actions: this),
  );

  Future<void> createLoopFromMarkers() async {
    final pair = await _show(
      (context) => showMarkerPairSheet(context, markers: controller.markers),
    );
    if (pair == null || !_isOpen) return;
    await controller.createLoopFromMarkers(pair.$1, pair.$2);
  }

  Future<void> editLoop(LoopRegion loop) => _show(
    (context) => showLoopEditor(context, actions: this, loopId: loop.id!),
  );

  Future<void> chooseLoopEdge(LoopRegion loop, LoopEdge edge) async {
    final choice = await _show(
      (context) => showEdgeReferenceSheet(
        context,
        loop: loop,
        edge: edge,
        markers: controller.markers,
      ),
    );
    if (choice == null || !_isOpen) return;
    final marker = choice.marker;
    marker == null
        ? await controller.detachLoopEdge(loop.id!, edge)
        : await controller.bindLoopEdge(loop.id!, edge, marker);
    if (_mayReturn) await editLoop(loop);
  }

  Future<void> renameLoop(LoopRegion loop) async {
    final name = await _show(
      (context) => showNameSheet(
        context,
        title: _l10n.practiceLoopNameTitle,
        initialName: loop.name,
      ),
    );
    if (name == null || !_isOpen) return;
    await controller.renameLoop(loop.id!, name);
    if (_mayReturn) await editLoop(loop);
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
    final version = controller.shownVersion;
    final symbol = await _pickChord(button: _PopupButton.chord);
    if (symbol != null && _isOpen) {
      await controller.addChord(position, symbol, version: version);
    }
  }

  Future<ChordSymbol?> _pickChord({
    ChordSymbol? initial,
    _PopupButton? button,
  }) => _show(
    (context) => showChordPicker(context, initial: initial),
    button: button,
  );

  Future<void> editChord(ChordEvent chord) async {
    final action = await _show(
      (context) => showEntryActions(
        context,
        title: _l10n.practiceChordAt(
          chord.chord.label,
          formatTime(_l10n, chord.position),
        ),
        editLabel: _l10n.practiceChordEdit,
      ),
      reach: PopupReach.overShortBar,
    );
    if (!_isOpen) return;
    switch (action) {
      case EntryAction.edit:
        final version = controller.shownVersion;
        final current = controller.chords
            .where((other) => other.id == chord.id)
            .firstOrNull;
        final symbol = await _pickChord(initial: (current ?? chord).chord);
        if (symbol != null && _isOpen) {
          await controller.changeChord(chord.id!, symbol, version: version);
        }
      case EntryAction.delete:
        final written = controller.writtenChord(chord.id!);
        if (written == null) return;
        _showUndo(
          _l10n.practiceChordDeleted(chord.chord.label),
          () => controller.restoreChord(written),
        );
        await controller.deleteChord(chord.id!);
      case null:
        return;
    }
  }

  void _showUndo(String text, VoidCallback undo) =>
      _showToast(text, actionLabel: _l10n.practiceUndo, onAction: undo);

  void _showToast(
    String text, {
    required String actionLabel,
    required VoidCallback onAction,
  }) => toasts.show(
    Toast(text, actionLabel: actionLabel, onAction: onAction),
    keepLonger: MediaQuery.accessibleNavigationOf(_context),
  );
}
