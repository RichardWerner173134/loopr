import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:loopr/data/library_file.dart';
import 'package:loopr/data/song_repository.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/player/player_port.dart';
import 'package:loopr/practice/loop_edges.dart';

Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);

Song localSong() => Song(
  id: 1,
  title: 'Testlied',
  source: const LocalSource(uri: 'content://song', hasVideo: false),
  addedAt: DateTime(2026),
);

Song youTubeSong() => Song(
  id: 1,
  title: 'Ein sehr langer Titel für ein Video mit vielen Wörtern',
  source: const YouTubeSource('abc'),
  addedAt: DateTime(2026),
);

class FakePlayer implements PlayerPort {
  FakePlayer({this.hasView = false, this.delaySeeks = false});

  static const viewKey = Key('playerView');

  final bool hasView;
  bool delaySeeks;
  List<double> speeds = const [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
  final List<Duration> seeks = [];
  final List<Completer<void>> openSeeks = [];
  int loads = 0;
  int plays = 0;
  int restartsFromZero = 0;
  int pauses = 0;
  bool disposed = false;

  @override
  final ValueNotifier<PlayerSnapshot> state = ValueNotifier(
    const PlayerSnapshot(),
  );
  @override
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);

  void emit(PlayerStatus status, {PlayerErrorKind? error, double? speed}) {
    state.value = PlayerSnapshot(
      status: status,
      duration: ms(60000),
      speed: speed ?? state.value.speed,
      availableSpeeds: speeds,
      error: error,
    );
  }

  void becomeReady() => emit(PlayerStatus.ready);

  void at(int milliseconds) => position.value = ms(milliseconds);

  Future<void> completeSeek({int? landingAt}) async {
    if (landingAt != null) at(landingAt);
    openSeeks.removeAt(0).complete();
    await Future<void>.value();
    await Future<void>.value();
  }

  @override
  Future<void> load() async => loads++;

  @override
  Future<void> play() async {
    plays++;
    if (state.value.status == PlayerStatus.ended) restartsFromZero++;
    emit(PlayerStatus.playing);
  }

  @override
  Future<void> pause() async {
    pauses++;
    if (state.value.status == PlayerStatus.playing) emit(PlayerStatus.paused);
  }

  @override
  Future<void> seek(Duration target) async {
    seeks.add(target);
    if (state.value.status == PlayerStatus.ended) emit(PlayerStatus.paused);
    if (delaySeeks) {
      final completer = Completer<void>();
      openSeeks.add(completer);
      return completer.future;
    }
    position.value = target;
  }

  @override
  Future<void> setSpeed(double speed) async =>
      emit(state.value.status, speed: speed);

  @override
  Widget? buildView(BuildContext context) => hasView
      ? ColoredBox(
          key: viewKey,
          color: const Color(0xFF000000),
          child: Semantics(
            container: true,
            label: 'video',
            child: const SizedBox.expand(),
          ),
        )
      : null;

  @override
  Future<void> dispose() async => disposed = true;
}

class FakeTable<T> {
  FakeTable(this.positionOf);

  final Duration Function(T item) positionOf;
  final Map<int, T> rows = {};
  final _changes = StreamController<void>.broadcast(sync: true);
  int _nextId = 1;

  List<T> get sorted =>
      rows.values.toList()
        ..sort((a, b) => positionOf(a).compareTo(positionOf(b)));

  Stream<List<T>> watch() async* {
    yield sorted;
    yield* _changes.stream.map((_) => sorted);
  }

  int save(int? id, T Function(int id) build) {
    final storedId = id ?? _nextId++;
    rows[storedId] = build(storedId);
    _changes.add(null);
    return storedId;
  }

  void notifyWatchers() => _changes.add(null);

  void delete(int id) {
    rows.remove(id);
    _changes.add(null);
  }
}

class FakeRepository implements SongRepository {
  final markers = FakeTable<Marker>((marker) => marker.position);
  final loops = FakeTable<LoopRegion>((loop) => loop.start);
  final chords = FakeTable<ChordEvent>((chord) => chord.position);
  bool failWrites = false;
  MediaSource? changedSource;

  @override
  Future<void> changeSource(int id, MediaSource source) async =>
      changedSource = source;
  @override
  Future<LibraryFile> exportLibrary() async => const LibraryFile(songs: []);
  @override
  Future<ImportResult> importLibrary(LibraryFile file) async =>
      (added: 0, skipped: 0, undo: () async {});

  LoopRegion _resolve(LoopRegion loop) =>
      loop.resolvedWith((id) => markers.rows[id]);

  List<LoopRegion> get resolvedLoops => loops.sorted.map(_resolve).toList();

  int addLoop(int start, int end) =>
      _storeLoop(LoopRegion(songId: 1, start: ms(start), end: ms(end)));

  int _storeLoop(LoopRegion loop) => loops.save(
    loop.id,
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

  void _failIfRequested() {
    if (failWrites) throw StateError('write failed');
  }

  @override
  Stream<List<Marker>> watchMarkers(int songId) => markers.watch();
  @override
  Stream<List<LoopRegion>> watchLoops(int songId) =>
      loops.watch().map((_) => resolvedLoops);
  @override
  Stream<List<ChordEvent>> watchChords(int songId) => chords.watch();

  @override
  Future<int> saveMarker(Marker marker) async {
    _failIfRequested();
    final id = markers.save(
      marker.id,
      (id) => Marker(
        id: id,
        songId: marker.songId,
        position: marker.position,
        name: marker.name,
      ),
    );
    loops.notifyWatchers();
    return id;
  }

  @override
  Future<int> saveLoop(LoopRegion loop) async {
    _failIfRequested();
    final isFree = loop.startMarkerId == null && loop.endMarkerId == null;
    if (isFree && loop.start.inMilliseconds >= loop.end.inMilliseconds) {
      throw ArgumentError('empty loop');
    }
    for (final id in [loop.startMarkerId, loop.endMarkerId].nonNulls) {
      if (!markers.rows.containsKey(id)) throw StateError('unknown marker');
    }
    return _storeLoop(loop);
  }

  final transpositions = <Transposition>[];

  @override
  Future<void> saveTransposition(int songId, Transposition changed) async {
    _failIfRequested();
    transpositions.add(changed);
  }

  @override
  Future<int> saveChord(ChordEvent chord) async {
    _failIfRequested();
    return chords.save(
      chord.id,
      (id) => ChordEvent(
        id: id,
        songId: chord.songId,
        position: chord.position,
        chord: chord.chord,
      ),
    );
  }

  @override
  Future<void> deleteMarker(int id) async {
    _failIfRequested();
    for (final loop in resolvedLoops.where((loop) => loop.isBoundTo(id))) {
      loops.rows[loop.id!] = loop.releasedFrom(id);
    }
    markers.delete(id);
    loops.notifyWatchers();
  }

  @override
  Future<void> deleteLoop(int id) async {
    _failIfRequested();
    loops.delete(id);
  }

  @override
  Future<void> deleteChord(int id) async {
    _failIfRequested();
    chords.delete(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
