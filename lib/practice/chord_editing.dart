import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/models.dart';
import 'practice_controller.dart';

enum ChordPage { name, time }

typedef ChordSnapshot = ({ChordSymbol chord, Duration position});

class ChordEditing extends ChangeNotifier {
  ChordEditing(this.controller);

  static const _onsetReach = Duration(seconds: 1);
  static const _longestPassage = Duration(seconds: 8);

  final PracticeController controller;
  int? _chordId;
  ChordEvent? _written;
  ChordPage _page = ChordPage.name;
  bool _resumesAfterwards = false;

  ChordPage get page => _page;
  bool get isOpen => chord != null;
  bool get isPassagePlaying => controller.isRehearsing;

  int get _index => _chordId == null
      ? -1
      : controller.chords.indexWhere((chord) => chord.id == _chordId);

  ChordEvent? get chord {
    final index = _index;
    return index < 0 ? null : controller.chords[index];
  }

  ChordEvent? neighbour(int offset) {
    final index = _index;
    final wanted = index + offset;
    return index < 0 || wanted < 0 || wanted >= controller.chords.length
        ? null
        : controller.chords[wanted];
  }

  ChordSnapshot? get before {
    final written = _written;
    final now = _chordId == null ? null : controller.writtenChord(_chordId!);
    if (written == null || now == null) return null;
    final isUnchanged =
        written.chord == now.chord && written.position == now.position;
    return isUnchanged
        ? null
        : (
            chord: controller.shownNameOf(written.chord),
            position: written.position,
          );
  }

  LoopRegion? get passage {
    final chord = this.chord;
    if (chord == null) return null;
    final start = chord.position;
    final (from, to) = switch (_page) {
      ChordPage.time => (start - _onsetReach, start + _onsetReach),
      ChordPage.name => (start, _endOfSounding(start)),
    };
    return controller.passageBetween(from, to);
  }

  Duration _endOfSounding(Duration start) {
    final latest = start + _longestPassage;
    final next = neighbour(1)?.position ?? latest;
    return next < latest ? next : latest;
  }

  void open(ChordEvent chord) {
    if (!isOpen) {
      _resumesAfterwards = controller.wantsToPlay;
      if (_resumesAfterwards) unawaited(controller.pause());
    }
    _select(chord);
  }

  void _select(ChordEvent chord) {
    if (chord.id != _chordId) _written = controller.writtenChord(chord.id!);
    _chordId = chord.id;
    _refresh();
  }

  void selectNeighbour(int offset) {
    final chord = neighbour(offset);
    if (chord != null) _select(chord);
  }

  void showPage(ChordPage page) {
    _page = page;
    _refresh();
  }

  void changeName(ChordSymbol name) {
    final chord = this.chord;
    if (chord == null) return;
    unawaited(controller.changeChord(chord.id!, name));
    _refresh();
  }

  void moveBy(Duration step) {
    final chord = this.chord;
    if (chord != null) moveTo(chord.position + step);
  }

  void moveTo(Duration position) {
    final chord = this.chord;
    if (chord == null) return;
    unawaited(controller.moveChord(chord.copyWith(position: position)));
    _refresh();
  }

  void revert() {
    final written = _written;
    if (written == null) return;
    unawaited(controller.revertChord(written));
    _refresh();
  }

  void togglePassage() {
    if (controller.isRehearsing) {
      controller.stopRehearsing();
    } else if (passage case final passage?) {
      unawaited(controller.rehearse(passage));
    }
    notifyListeners();
  }

  void _refresh() {
    if (controller.isRehearsing) {
      if (passage case final passage?) unawaited(controller.rehearse(passage));
    }
    notifyListeners();
  }

  void close() {
    if (_chordId == null) return;
    controller.stopRehearsing();
    if (_resumesAfterwards) unawaited(controller.play());
    _chordId = null;
    _written = null;
    _page = ChordPage.name;
    _resumesAfterwards = false;
    notifyListeners();
  }
}
