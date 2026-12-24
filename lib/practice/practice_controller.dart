import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/song_repository.dart';
import '../domain/chord_naming.dart';
import '../domain/models.dart';
import '../player/player_port.dart';
import 'optimistic_list.dart';
import 'loop_edges.dart';
import 'pending_seek.dart';

enum StorageFailure { load, save }

class DeletedMarker {
  const DeletedMarker({
    required this.marker,
    required this.boundEdges,
    required this.wasSelected,
  });

  final Marker marker;
  final List<(int loopId, LoopEdge edge)> boundEdges;
  final bool wasSelected;
}

class PracticeController extends ChangeNotifier {
  PracticeController({
    required this.song,
    required this._playerFactory,
    required this._repository,
    this.onStorageFailure,
    this.onLoopTooShort,
  }) {
    _openPlayer();
    _watchSongData();
  }

  static const nudgeStep = Duration(milliseconds: 50);
  static const skipStep = Duration(seconds: 5);
  static const landingTimeout = Duration(milliseconds: 1500);
  static const seekTimeout = Duration(seconds: 5);
  static const _samePositionTolerance = Duration(milliseconds: 50);

  final Song song;
  final PlayerFactory _playerFactory;
  final SongRepository _repository;
  final void Function(StorageFailure failure)? onStorageFailure;
  final VoidCallback? onLoopTooShort;

  final _markers = OptimisticList<Marker>(
    idOf: (marker) => marker.id,
    positionOf: (marker) => marker.position,
  );
  final _loops = OptimisticList<LoopRegion>(
    idOf: (loop) => loop.id,
    positionOf: (loop) => loop.start,
  );
  final _chords = OptimisticList<ChordEvent>(
    idOf: (chord) => chord.id,
    positionOf: (chord) => chord.position,
  );

  late PlayerPort _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Future<void> _lastWrite = Future.value();
  PlayerStatus _lastStatus = PlayerStatus.loading;
  PendingSeek? _pendingSeek;
  bool _pauseRequested = false;
  bool _wantsToPlay = false;
  bool _disposed = false;
  int? _selectedMarkerId;
  int? _selectedLoopId;
  bool _loopEnabled = false;
  Duration? _pendingLoopStart;
  LoopRegion? _passage;
  late Transposition? _transposition = song.transposition;
  (List<ChordEvent>, Transposition?, List<ChordEvent>)? _namedChords;

  PlayerPort get player => _player;
  PlayerSnapshot get snapshot => _player.state.value;
  Duration get duration => snapshot.duration;
  List<Marker> get markers => _markers.values;
  Marker? get selectedMarker =>
      markerById(_selectedMarkerId) ?? _markers.latest;
  List<LoopRegion> get loops =>
      _loops.values.map(_resolved).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  List<ChordEvent> get chords {
    final written = _chords.values;
    if (_namedChords case (final from, final transposition, final named)
        when identical(from, written) && transposition == _transposition) {
      return named;
    }
    final named = List<ChordEvent>.unmodifiable([
      for (final event in written)
        event.copyWith(chord: _nameIn(shownVersion, event.chord)),
    ]);
    _namedChords = (written, _transposition, named);
    return named;
  }

  ChordEvent? writtenChord(int id) => _chords.byId(id);

  ChordSymbol shownNameOf(ChordSymbol written) =>
      _nameIn(shownVersion, written);

  LoopRegion? get _repeated => _passage ?? activeLoop;
  bool get isRehearsing => _passage != null && _wantsToPlay;

  LoopRegion passageBetween(Duration from, Duration to) =>
      _withValidLength(LoopRegion(songId: song.id!, start: from, end: to));

  Future<void> rehearse(LoopRegion passage) async {
    _passage = passage;
    notifyListeners();
    final startsOutside = !_isInside(passage, currentPosition);
    if (!isPlaying) unawaited(play());
    if (startsOutside) await _seekTo(passage.start);
  }

  void stopRehearsing() {
    if (_passage == null) return;
    _passage = null;
    unawaited(pause());
    notifyListeners();
  }

  Transposition? get transposition => _transposition;
  int get semitones => _transposition?.semitones ?? 0;
  bool get isTransposed => semitones != 0 && _chords.values.isNotEmpty;
  ChordVersion get writtenVersion =>
      _transposition?.written ?? ChordVersion.original;
  ChordVersion get shownVersion =>
      _transposition?.shown ?? ChordVersion.original;

  ChordNaming get _writtenNaming =>
      ChordNaming.fitting([for (final event in _chords.values) event.chord]);

  ChordSymbol _shifted(ChordSymbol written, int semitones) => transposed(
    written,
    semitones,
    naming: _writtenNaming.shiftedBy(semitones),
  );

  ChordSymbol _nameIn(ChordVersion version, ChordSymbol written) =>
      _shifted(written, _transposition?.semitonesTo(version) ?? 0);

  ChordSymbol _asWritten(ChordSymbol symbol, ChordVersion version) =>
      transposed(
        symbol,
        -(_transposition?.semitonesTo(version) ?? 0),
        naming: _writtenNaming,
      );

  ChordSymbol? get firstWrittenChord => _chords.values.firstOrNull?.chord;

  ChordSymbol? firstChordShiftedBy(int semitones) {
    final first = firstWrittenChord;
    return first == null ? null : _shifted(first, semitones);
  }

  List<ChordSymbol> firstChordsIn(ChordVersion version) =>
      {for (final event in _chords.values) event.chord}
          .take(3)
          .map((chord) => _nameIn(version, chord))
          .toList();

  void showVersion(ChordVersion version) {
    final transposition = _transposition;
    if (transposition == null || transposition.shown == version) return;
    unawaited(_setTransposition(transposition.copyWith(shown: version)));
  }

  void setWrittenVersion(ChordVersion written) {
    final wasShowingWritten = shownVersion == writtenVersion;
    if (_transposition != null && written == writtenVersion) return;
    unawaited(
      _setTransposition(
        Transposition(
          written: written,
          shown: wasShowingWritten ? written : written.other,
          semitones: semitones,
        ),
      ),
    );
  }

  void transposeBy(int semitones) {
    final transposition = _transposition;
    if (transposition == null) return;
    unawaited(
      _setTransposition(
        transposition.copyWith(
          semitones: nearestShift(semitones),
          shown: transposition.written.other,
        ),
      ),
    );
  }

  Future<void> _setTransposition(Transposition changed) async {
    if (changed == _transposition) return;
    final before = _transposition;
    _transposition = changed;
    notifyListeners();
    final saved = await _write(
      () => _repository.saveTransposition(song.id!, changed),
    );
    if (saved || _transposition != changed) return;
    _transposition = before;
    _notifyUnlessDisposed();
  }

  LoopRegion? get selectedLoop {
    final loop = loopById(_selectedLoopId) ?? _loops.latest;
    return loop == null ? null : _resolved(loop);
  }

  LoopRegion? get activeLoop {
    final loop = _loopEnabled ? loopById(_selectedLoopId) : null;
    return loop == null || loop.isTooShort ? null : loop;
  }

  Duration? get pendingLoopStart => _pendingLoopStart;

  bool get isLoading => snapshot.status == PlayerStatus.loading;
  bool get isPlaying => _isActive(snapshot.status);

  bool get wantsToPlay => _wantsToPlay;

  Duration get currentPosition {
    final seek = _pendingSeek;
    if (seek != null && !seek.landed) return seek.target;
    if (snapshot.status == PlayerStatus.ended && duration > Duration.zero) {
      return duration;
    }
    return _player.position.value;
  }

  Marker? markerById(int? id) => id == null ? null : _markers.byId(id);

  LoopRegion? loopById(int? id) {
    final loop = id == null ? null : _loops.byId(id);
    return loop == null ? null : _resolved(loop);
  }

  LoopRegion _resolved(LoopRegion loop) => loop.resolvedWith(markerById);

  Future<void> retry() async {
    final failedPlayer = _player;
    final resumePosition = currentPosition;
    _detachPlayer();
    _openPlayer();
    if (resumePosition > Duration.zero) {
      unawaited(_player.seek(resumePosition));
    }
    notifyListeners();
    await failedPlayer.dispose();
  }

  Future<void> togglePlay() => isPlaying ? pause() : play();

  Future<void> play() async {
    _pauseRequested = false;
    _setWantsToPlay(true);
    if (snapshot.status == PlayerStatus.ended) {
      return _seekTo(_repeated?.start ?? Duration.zero, resumeAfterwards: true);
    }
    await _player.play();
  }

  Future<void> pause() async {
    _pauseRequested = true;
    _setWantsToPlay(false);
    _pendingSeek?.resumeAfterwards = false;
    await _player.pause();
  }

  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  Future<void> seekByUser(Duration position) {
    final target = _clampToSong(position);
    final loop = activeLoop;
    if (loop != null && !_isInside(loop, target)) deactivateLoop();
    final marker = markers.where((m) => m.position == target).firstOrNull;
    if (marker != null) selectMarker(marker.id!);
    return _seekTo(target);
  }

  void selectMarker(int id) {
    _selectedMarkerId = id;
    notifyListeners();
  }

  Future<void> returnToSongStart() => seekByUser(Duration.zero);

  Future<void> returnToSelectedMarker() async {
    final marker = selectedMarker;
    if (marker == null) return;
    selectMarker(marker.id!);
    await seekByUser(marker.position);
  }

  Future<void> skipBack() => _skip(-skipStep);

  Future<void> skipForward() => _skip(skipStep);

  Future<void> _skip(Duration offset) {
    final target = _clampToSong(currentPosition + offset);
    final loop = activeLoop;
    if (loop == null || _isInside(loop, target)) return _seekTo(target);
    return _seekTo(loop.start);
  }

  Future<void> tapLoopPoint() async {
    final position = currentPosition;
    final start = _pendingLoopStart;
    if (start == null) {
      _loopEnabled = false;
      _pendingLoopStart = position;
      notifyListeners();
      return;
    }
    _pendingLoopStart = null;
    notifyListeners();
    final id = await _insertLoop(_loopBetween(start, position));
    if (_disposed) return;
    if (id == null) {
      _pendingLoopStart = start;
      notifyListeners();
      return;
    }
    await activateLoop(id);
  }

  void cancelLoopStart() {
    _pendingLoopStart = null;
    notifyListeners();
  }

  Future<bool> createLoopFromMarkers(Marker first, Marker second) async {
    final loop = LoopRegion(
      songId: song.id!,
      start: first.position,
      end: second.position,
      startMarkerId: first.id,
      endMarkerId: second.id,
    ).inOrder;
    if (loop.isTooShort) {
      _reportLoopTooShort();
      return false;
    }
    final id = await _insertLoop(loop);
    if (id != null && !_disposed) await activateLoop(id);
    return id != null;
  }

  Future<void> activateLoop(int id) async {
    final loop = loopById(id);
    if (loop == null) return;
    _selectedLoopId = id;
    _loopEnabled = !loop.isTooShort;
    _pendingLoopStart = null;
    notifyListeners();
    if (loop.isTooShort) return _reportLoopTooShort();
    if (!_isInside(loop, currentPosition)) await _seekTo(loop.start);
  }

  void deactivateLoop() {
    _loopEnabled = false;
    notifyListeners();
  }

  Future<void> toggleSelectedLoop() async {
    final loop = selectedLoop;
    if (loop == null) return;
    activeLoop == null ? await activateLoop(loop.id!) : deactivateLoop();
  }

  Future<void> moveLoopEdges(LoopRegion changed) async {
    final current = loopById(changed.id);
    if (current == null || changed.isTooShort) return;
    var freeEdges = current;
    final writes = <Future<void>>[];
    for (final edge in LoopEdge.values) {
      final position = _clampToSong(changed.positionOf(edge));
      if (position == current.positionOf(edge)) continue;
      final marker = markerById(current.markerIdOf(edge));
      if (marker == null) {
        freeEdges = freeEdges.withFreeEdge(edge, position);
      } else {
        writes.add(moveMarker(marker.copyWith(position: position)));
      }
    }
    if (!identical(freeEdges, current)) writes.add(_saveLoop(freeEdges));
    await Future.wait(writes);
  }

  Future<bool> bindLoopEdge(int loopId, LoopEdge edge, Marker marker) async {
    final loop = loopById(loopId);
    if (loop == null) return false;
    final bound = loop.withBoundEdge(edge, marker).inOrder;
    if (bound.isTooShort) {
      _reportLoopTooShort();
      return false;
    }
    await _saveLoop(bound);
    return true;
  }

  Future<void> detachLoopEdge(int loopId, LoopEdge edge) async {
    final loop = loopById(loopId);
    if (loop?.markerIdOf(edge) == null) return;
    await _saveLoop(loop!.withFreeEdge(edge, loop.positionOf(edge)));
  }

  Future<void> _saveLoop(LoopRegion loop) =>
      _update(_loops, loop.id!, loop, _repository.saveLoop);

  Future<void> renameLoop(int id, String name) async {
    final loop = loopById(id);
    if (loop != null) {
      await _saveLoop(loop.copyWith(name: () => _nameOrNull(name)));
    }
  }

  Future<void> nudgeLoop(int id, LoopEdge edge, {required bool later}) async {
    final loop = loopById(id);
    if (loop == null) return;
    final step = later ? nudgeStep : -nudgeStep;
    final nudged = switch (edge) {
      LoopEdge.start => loop.copyWith(
        start: _clamp(
          loop.start + step,
          Duration.zero,
          loop.end - minLoopLength,
        ),
      ),
      LoopEdge.end => loop.copyWith(
        end: _clamp(
          loop.end + step,
          loop.start + minLoopLength,
          _songEndOr(loop.end + step),
        ),
      ),
    };
    await moveLoopEdges(nudged);
  }

  Future<void> deleteLoop(int id) {
    if (_selectedLoopId == id) {
      _selectedLoopId = null;
      _loopEnabled = false;
    }
    return _delete(_loops, id, _repository.deleteLoop);
  }

  Future<void> restoreLoop(LoopRegion loop, {required bool activate}) async {
    final id = await _insertLoop(_withoutMissingMarkers(loop));
    if (id != null && activate && !_disposed) await activateLoop(id);
  }

  LoopRegion _withoutMissingMarkers(LoopRegion loop) => LoopEdge.values
      .where((edge) => markerById(loop.markerIdOf(edge)) == null)
      .fold(
        loop,
        (loop, edge) => loop.withFreeEdge(edge, loop.positionOf(edge)),
      );

  Future<Marker?> addMarker() async {
    final position = currentPosition;
    final marker =
        _nearest<Marker>(markers, position, (marker) => marker.position) ??
        await _insertMarker(Marker(songId: song.id!, position: position));
    if (marker != null && !_disposed) selectMarker(marker.id!);
    return marker;
  }

  Future<void> moveMarker(Marker marker) => _update(
    _markers,
    marker.id!,
    marker.copyWith(position: _clampToSong(marker.position)),
    _repository.saveMarker,
  );

  Future<void> renameMarker(int id, String name) async {
    final marker = _markers.byId(id);
    if (marker == null) return;
    await _update(
      _markers,
      id,
      marker.copyWith(name: () => _nameOrNull(name)),
      _repository.saveMarker,
    );
  }

  DeletedMarker? markerForUndo(int id) {
    final marker = markerById(id);
    if (marker == null) return null;
    return DeletedMarker(
      marker: marker,
      wasSelected: selectedMarker?.id == id,
      boundEdges: [
        for (final loop in loops)
          for (final edge in LoopEdge.values)
            if (loop.markerIdOf(edge) == id) (loop.id!, edge),
      ],
    );
  }

  Future<void> deleteMarker(int id) async {
    final boundLoops = loops.where((loop) => loop.isBoundTo(id)).toList();
    for (final loop in boundLoops) {
      _loops.commit(loop.id!, loop.releasedFrom(id));
    }
    final deleted = await _delete(_markers, id, _repository.deleteMarker);
    if (deleted) return;
    for (final loop in boundLoops) {
      _loops.commit(loop.id!, loop);
    }
    _notifyUnlessDisposed();
  }

  Future<void> restoreMarker(DeletedMarker deleted) async {
    final marker = await _insertMarker(deleted.marker);
    if (marker == null) return;
    if (deleted.wasSelected && !_disposed) selectMarker(marker.id!);
    for (final (loopId, edge) in deleted.boundEdges) {
      final loop = loopById(loopId);
      if (loop == null || !_isStillAt(loop, edge, marker)) continue;
      await _saveLoop(loop.withBoundEdge(edge, marker));
    }
  }

  bool _isStillAt(LoopRegion loop, LoopEdge edge, Marker marker) =>
      loop.markerIdOf(edge) == null &&
      loop.positionOf(edge).inMilliseconds == marker.position.inMilliseconds;

  Future<void> addChord(
    Duration position,
    ChordSymbol symbol, {
    ChordVersion? version,
  }) async {
    final namedIn = version ?? shownVersion;
    final existing = _nearest<ChordEvent>(
      chords,
      position,
      (item) => item.position,
    );
    if (existing != null) {
      return changeChord(existing.id!, symbol, version: namedIn);
    }
    await _insertChord(
      ChordEvent(
        songId: song.id!,
        position: position,
        chord: _asWritten(symbol, namedIn),
      ),
    );
  }

  Future<void> moveChord(ChordEvent moved) async {
    final chord = _chords.byId(moved.id);
    if (chord == null) return;
    await _update(
      _chords,
      chord.id!,
      chord.copyWith(position: _clampToSong(moved.position)),
      _repository.saveChord,
    );
  }

  Future<void> changeChord(
    int id,
    ChordSymbol symbol, {
    ChordVersion? version,
  }) async {
    final chord = _chords.byId(id);
    final namedIn = version ?? shownVersion;
    if (chord == null || _nameIn(namedIn, chord.chord) == symbol) return;
    await _update(
      _chords,
      id,
      chord.copyWith(chord: _asWritten(symbol, namedIn)),
      _repository.saveChord,
    );
  }

  Future<void> revertChord(ChordEvent written) =>
      _update(_chords, written.id!, written, _repository.saveChord);

  Future<void> deleteChord(int id) =>
      _delete(_chords, id, _repository.deleteChord);

  Future<void> restoreChord(ChordEvent chord) => _insertChord(chord);

  @override
  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _detachPlayer();
    unawaited(_player.dispose());
    super.dispose();
  }

  void _openPlayer() {
    _player = _playerFactory(song.source);
    _lastStatus = snapshot.status;
    _player.state.addListener(_onPlayerState);
    _player.position.addListener(_onPosition);
    unawaited(_player.load());
  }

  void _detachPlayer() {
    _clearPendingSeek();
    _player.state.removeListener(_onPlayerState);
    _player.position.removeListener(_onPosition);
  }

  void _watchSongData() {
    final id = song.id!;
    _watch(_repository.watchMarkers(id), _markers);
    _watch(_repository.watchLoops(id), _loops);
    _watch(_repository.watchChords(id), _chords);
  }

  void _watch<T extends Object>(
    Stream<List<T>> stream,
    OptimisticList<T> list,
  ) {
    _subscriptions.add(
      stream.listen((items) {
        list.replaceStored(items);
        _switchOffShortLoop();
        _notifyUnlessDisposed();
      }, onError: (Object _) => _reportFailure(StorageFailure.load)),
    );
  }

  void _setWantsToPlay(bool value) {
    if (value == _wantsToPlay) return;
    _wantsToPlay = value;
    notifyListeners();
  }

  bool _wantsToPlayAfter(PlayerStatus status) => switch (status) {
    PlayerStatus.playing ||
    PlayerStatus.buffering => _wantsToPlay || !_isActive(_lastStatus),
    PlayerStatus.paused =>
      _wantsToPlay && (_pendingSeek?.resumeAfterwards ?? false),
    PlayerStatus.ended => _repeated != null && !_pauseRequested,
    PlayerStatus.error => false,
    PlayerStatus.loading || PlayerStatus.ready => _wantsToPlay,
  };

  static bool _isActive(PlayerStatus status) =>
      status == PlayerStatus.playing || status == PlayerStatus.buffering;

  void _onPlayerState() {
    final status = snapshot.status;
    final changed = status != _lastStatus;
    if (changed) _wantsToPlay = _wantsToPlayAfter(status);
    _lastStatus = status;
    notifyListeners();
    if (!changed) return;
    if (status == PlayerStatus.playing) {
      _pauseRequested = false;
      _repeatLoopIfNeeded();
    }
    if (status == PlayerStatus.ended) _restartLoopAfterSongEnd();
  }

  void _onPosition() {
    final seek = _pendingSeek;
    if (seek != null) {
      seek.observe(_player.position.value);
      if (seek.settled) _clearPendingSeek();
    }
    _repeatLoopIfNeeded();
  }

  void _repeatLoopIfNeeded() {
    final loop = _repeated;
    if (loop == null ||
        _pendingSeek != null ||
        snapshot.status != PlayerStatus.playing ||
        _player.position.value < loop.end) {
      return;
    }
    unawaited(_seekTo(loop.start));
  }

  void _restartLoopAfterSongEnd() {
    final loop = _repeated;
    if (loop == null || _pauseRequested) return;
    final seek = _pendingSeek;
    if (seek == null || seek.completed) {
      unawaited(_seekTo(loop.start, resumeAfterwards: true));
    } else {
      seek
        ..songEndedMeanwhile = true
        ..resumeAfterwards = true;
    }
  }

  Future<void> _seekTo(Duration target, {bool resumeAfterwards = false}) async {
    final seek = PendingSeek(
      origin: _player.position.value,
      target: target,
      resumeAfterwards:
          resumeAfterwards || (_pendingSeek?.resumeAfterwards ?? false),
    );
    _clearPendingSeek();
    _pendingSeek = seek;
    _giveUpAfter(seek, seekTimeout);
    await _player.seek(target);
    if (_pendingSeek != seek) return;
    if (seek.songEndedMeanwhile && seek.resumeAfterwards) {
      return _seekTo(target, resumeAfterwards: true);
    }
    seek
      ..completed = true
      ..observe(_player.position.value);
    if (seek.settled) {
      _clearPendingSeek();
    } else {
      _giveUpAfter(seek, landingTimeout);
    }
    if (seek.resumeAfterwards) await _player.play();
    if (!_disposed) _repeatLoopIfNeeded();
  }

  void _giveUpAfter(PendingSeek seek, Duration timeout) {
    seek.timeout?.cancel();
    seek.timeout = Timer(timeout, () {
      if (_pendingSeek != seek) return;
      if (snapshot.status == PlayerStatus.buffering) {
        _giveUpAfter(seek, timeout);
        return;
      }
      _clearPendingSeek();
      _repeatLoopIfNeeded();
    });
  }

  void _clearPendingSeek() {
    _pendingSeek?.cancel();
    _pendingSeek = null;
  }

  Future<int?> _insertLoop(LoopRegion loop) => _insert(
    _loops,
    _repository.saveLoop,
    (id) => LoopRegion(
      id: id,
      songId: loop.songId,
      start: loop.start,
      end: loop.end,
      startMarkerId: loop.startMarkerId,
      endMarkerId: loop.endMarkerId,
      name: loop.name,
    ),
  );

  Future<Marker?> _insertMarker(Marker marker) async {
    final id = await _insert(
      _markers,
      _repository.saveMarker,
      (id) => Marker(
        id: id,
        songId: marker.songId,
        position: marker.position,
        name: marker.name,
      ),
    );
    return id == null ? null : _markers.byId(id);
  }

  Future<int?> _insertChord(ChordEvent chord) => _insert(
    _chords,
    _repository.saveChord,
    (id) => ChordEvent(
      id: id,
      songId: chord.songId,
      position: chord.position,
      chord: chord.chord,
    ),
  );

  Future<int?> _insert<T extends Object>(
    OptimisticList<T> list,
    Future<int> Function(T item) save,
    T Function(int? id) withId,
  ) async {
    int? id;
    await _write(() async => id = await save(withId(null)));
    final storedId = id;
    if (storedId != null) {
      list.commit(storedId, withId(storedId));
      _notifyUnlessDisposed();
    }
    return storedId;
  }

  Future<void> _update<T extends Object>(
    OptimisticList<T> list,
    int id,
    T item,
    Future<int> Function(T item) save,
  ) => _writeOptimistically(list, id, item, () => save(item));

  Future<bool> _delete<T extends Object>(
    OptimisticList<T> list,
    int id,
    Future<void> Function(int id) delete,
  ) => _writeOptimistically(list, id, null, () => delete(id));

  Future<bool> _writeOptimistically<T extends Object>(
    OptimisticList<T> list,
    int id,
    T? item,
    Future<void> Function() write,
  ) async {
    list.override(id, item);
    _switchOffShortLoop();
    _notifyUnlessDisposed();
    final succeeded = await _write(write);
    succeeded ? list.commit(id, item) : list.discardOverride(id, item);
    _notifyUnlessDisposed();
    return succeeded;
  }

  Future<bool> _write(Future<void> Function() write) {
    final result = _lastWrite.then((_) async {
      try {
        await write();
        return true;
      } catch (_) {
        _reportFailure(StorageFailure.save);
        return false;
      }
    });
    _lastWrite = result;
    return result;
  }

  void _switchOffShortLoop() {
    if (!_loopEnabled || !(loopById(_selectedLoopId)?.isTooShort ?? false)) {
      return;
    }
    _loopEnabled = false;
    _reportLoopTooShort();
  }

  void _reportLoopTooShort() {
    if (!_disposed) onLoopTooShort?.call();
  }

  void _reportFailure(StorageFailure failure) {
    if (!_disposed) onStorageFailure?.call(failure);
  }

  void _notifyUnlessDisposed() {
    if (!_disposed) notifyListeners();
  }

  LoopRegion _loopBetween(Duration first, Duration second) {
    final swapped = second < first;
    return _withValidLength(
      LoopRegion(
        songId: song.id!,
        start: swapped ? second : first,
        end: swapped ? first : second,
      ),
    );
  }

  LoopRegion _withValidLength(LoopRegion loop) {
    final start = _clampToSong(loop.start);
    final end = _clampToSong(loop.end);
    if (end - start >= minLoopLength) {
      return loop.copyWith(start: start, end: end);
    }
    final extendedEnd = _clampToSong(start + minLoopLength);
    return loop.copyWith(
      start: _clampToSong(extendedEnd - minLoopLength),
      end: extendedEnd,
    );
  }

  bool _isInside(LoopRegion loop, Duration position) =>
      position >= loop.start && position < loop.end;

  Duration _clampToSong(Duration position) =>
      _clamp(position, Duration.zero, _songEndOr(position));

  Duration _songEndOr(Duration fallback) =>
      duration > Duration.zero ? duration : fallback;

  Duration _clamp(Duration value, Duration min, Duration max) {
    if (value > max) value = max;
    return value < min ? min : value;
  }

  T? _nearest<T>(
    List<T> items,
    Duration position,
    Duration Function(T item) positionOf,
  ) => items
      .where(
        (item) => (positionOf(item) - position).abs() <= _samePositionTolerance,
      )
      .firstOrNull;

  String? _nameOrNull(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
