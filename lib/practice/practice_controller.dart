import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/song_repository.dart';
import '../domain/models.dart';
import '../player/player_port.dart';
import 'optimistic_list.dart';
import 'pending_seek.dart';

enum LoopEdge { start, end }

enum StorageFailure { load, save }

class PracticeController extends ChangeNotifier {
  PracticeController({
    required this.song,
    required this._playerFactory,
    required this._repository,
    this.onStorageFailure,
  }) {
    _openPlayer();
    _watchSongData();
  }

  static const minLoopLength = Duration(milliseconds: 200);
  static const nudgeStep = Duration(milliseconds: 50);
  static const skipStep = Duration(seconds: 5);
  static const landingTimeout = Duration(milliseconds: 1500);
  static const seekTimeout = Duration(seconds: 5);
  static const _samePositionTolerance = Duration(milliseconds: 50);

  final Song song;
  final PlayerFactory _playerFactory;
  final SongRepository _repository;
  final void Function(StorageFailure failure)? onStorageFailure;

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
  int? _activeLoopId;
  Duration? _pendingLoopStart;

  PlayerPort get player => _player;
  PlayerSnapshot get snapshot => _player.state.value;
  Duration get duration => snapshot.duration;
  List<Marker> get markers => _markers.values;
  List<LoopRegion> get loops => _loops.values;
  List<ChordEvent> get chords => _chords.values;
  LoopRegion? get activeLoop => loopById(_activeLoopId);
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

  LoopRegion? loopById(int? id) => id == null ? null : _loops.byId(id);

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
      return _seekTo(
        activeLoop?.start ?? Duration.zero,
        resumeAfterwards: true,
      );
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
    return _seekTo(target);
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
      _activeLoopId = null;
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

  Future<void> activateLoop(int id) async {
    final loop = loopById(id);
    if (loop == null) return;
    _activeLoopId = id;
    _pendingLoopStart = null;
    notifyListeners();
    if (!_isInside(loop, currentPosition)) await _seekTo(loop.start);
  }

  void deactivateLoop() {
    _activeLoopId = null;
    notifyListeners();
  }

  Future<void> toggleLoop(int id) async =>
      id == _activeLoopId ? deactivateLoop() : await activateLoop(id);

  Future<void> updateLoop(LoopRegion loop) =>
      _update(_loops, loop.id!, _withValidLength(loop), _repository.saveLoop);

  Future<void> renameLoop(int id, String name) async {
    final loop = loopById(id);
    if (loop != null) {
      await updateLoop(loop.copyWith(name: () => _nameOrNull(name)));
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
    if (nudged.start != loop.start || nudged.end != loop.end) {
      await updateLoop(nudged);
    }
  }

  Future<void> deleteLoop(int id) {
    if (_activeLoopId == id) _activeLoopId = null;
    return _delete(_loops, id, _repository.deleteLoop);
  }

  Future<void> restoreLoop(LoopRegion loop, {required bool activate}) async {
    final id = await _insertLoop(loop);
    if (id != null && activate && !_disposed) await activateLoop(id);
  }

  Future<Marker?> addMarker() async {
    final position = currentPosition;
    return _nearest<Marker>(markers, position, (marker) => marker.position) ??
        await _insertMarker(Marker(songId: song.id!, position: position));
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

  Future<void> deleteMarker(int id) =>
      _delete(_markers, id, _repository.deleteMarker);

  Future<void> restoreMarker(Marker marker) => _insertMarker(marker);

  Future<void> addChord(Duration position, ChordSymbol symbol) async {
    final existing = _nearest<ChordEvent>(
      chords,
      position,
      (item) => item.position,
    );
    if (existing != null) return changeChord(existing.id!, symbol);
    await _insertChord(
      ChordEvent(songId: song.id!, position: position, chord: symbol),
    );
  }

  Future<void> moveChord(ChordEvent chord) => _update(
    _chords,
    chord.id!,
    chord.copyWith(position: _clampToSong(chord.position)),
    _repository.saveChord,
  );

  Future<void> changeChord(int id, ChordSymbol symbol) async {
    final chord = _chords.byId(id);
    if (chord == null) return;
    await _update(
      _chords,
      id,
      chord.copyWith(chord: symbol),
      _repository.saveChord,
    );
  }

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
    PlayerStatus.ended => activeLoop != null && !_pauseRequested,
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
    final loop = activeLoop;
    if (loop == null ||
        _pendingSeek != null ||
        snapshot.status != PlayerStatus.playing ||
        _player.position.value < loop.end) {
      return;
    }
    unawaited(_seekTo(loop.start));
  }

  void _restartLoopAfterSongEnd() {
    final loop = activeLoop;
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

  Future<void> _delete<T extends Object>(
    OptimisticList<T> list,
    int id,
    Future<void> Function(int id) delete,
  ) => _writeOptimistically(list, id, null, () => delete(id));

  Future<void> _writeOptimistically<T extends Object>(
    OptimisticList<T> list,
    int id,
    T? item,
    Future<void> Function() write,
  ) async {
    list.override(id, item);
    notifyListeners();
    final succeeded = await _write(write);
    succeeded ? list.commit(id, item) : list.discardOverride(id, item);
    _notifyUnlessDisposed();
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
