import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:loopr/data/song_repository.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/player/player_port.dart';

class FakeSongRepository implements SongRepository {
  FakeSongRepository([List<Song> songs = const []]) : songs = [...songs];

  final List<Song> songs;
  final openedIds = <int>[];
  bool failWrites = false;
  final _changes = StreamController<void>.broadcast();

  void _changed() => _changes.add(null);

  void _failIfRequested() {
    if (failWrites) throw StateError('write failed');
  }

  void _replace(int id, Song Function(Song) change) {
    final index = songs.indexWhere((song) => song.id == id);
    songs[index] = change(songs[index]);
    _changed();
  }

  @override
  Stream<List<Song>> watchSongs() => Stream.multi((listener) {
    listener.add([...songs]);
    final subscription = _changes.stream.listen(
      (_) => listener.add([...songs]),
    );
    listener.onCancel = () {
      subscription.cancel();
    };
  });

  @override
  Future<int> addSong(Song song) async {
    _failIfRequested();
    for (final existing in songs) {
      if (existing.source == song.source) return existing.id!;
    }
    final id = songs.length + 1;
    songs.insert(
      0,
      Song(
        id: id,
        title: song.title,
        source: song.source,
        addedAt: song.addedAt,
      ),
    );
    _changed();
    return id;
  }

  @override
  Future<void> renameSong(int id, String title) async {
    _failIfRequested();
    _replace(
      id,
      (song) => Song(
        id: id,
        title: title,
        source: song.source,
        addedAt: song.addedAt,
      ),
    );
  }

  @override
  Future<void> markOpened(int id) async => openedIds.add(id);

  @override
  Future<void> deleteSong(int id) async {
    _failIfRequested();
    songs.removeWhere((song) => song.id == id);
    _changed();
  }

  @override
  Stream<List<Marker>> watchMarkers(int songId) => Stream.value(const []);
  @override
  Future<int> saveMarker(Marker marker) async => 1;
  @override
  Future<void> deleteMarker(int id) async {}
  @override
  Stream<List<LoopRegion>> watchLoops(int songId) => Stream.value(const []);
  @override
  Future<int> saveLoop(LoopRegion loop) async => 1;
  @override
  Future<void> deleteLoop(int id) async {}
  @override
  Stream<List<ChordEvent>> watchChords(int songId) => Stream.value(const []);
  @override
  Future<int> saveChord(ChordEvent chord) async => 1;
  @override
  Future<void> deleteChord(int id) async {}
}

class FakeMediaImport implements MediaImport {
  PickedMedia? pickedMedia;
  Object? pickError;
  Completer<PickedMedia?>? openPicker;
  int picks = 0;
  final shared = StreamController<String>();

  @override
  Future<PickedMedia?> pickFile() async {
    picks++;
    if (openPicker case final picker?) return picker.future;
    if (pickError case final error?) throw error;
    return pickedMedia;
  }

  @override
  Stream<String> get sharedText => shared.stream;
}

class FakePlayer implements PlayerPort {
  @override
  final state = ValueNotifier(
    const PlayerSnapshot(
      status: PlayerStatus.ready,
      duration: Duration(minutes: 3),
    ),
  );
  @override
  final position = ValueNotifier(Duration.zero);

  @override
  Future<void> load() async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Widget? buildView(BuildContext context) => null;
  @override
  Future<void> dispose() async {}
}
