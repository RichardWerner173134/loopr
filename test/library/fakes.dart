import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:loopr/data/library_file.dart';
import 'package:loopr/data/song_repository.dart';
import 'package:loopr/library/library_files.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/player/player_port.dart';

class FakeSongRepository implements SongRepository {
  FakeSongRepository([
    List<Song> songs = const [],
    List<Folder> folders = const [],
  ]) : songs = [...songs],
       folders = [...folders];

  final List<Song> songs;
  final List<Folder> folders;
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
  Stream<List<Song>> watchSongs() => _watch(songs);

  @override
  Stream<List<Folder>> watchFolders() => _watch(folders);

  Stream<List<T>> _watch<T>(List<T> rows) => Stream.multi((listener) {
    listener.add([...rows]);
    final subscription = _changes.stream.listen((_) => listener.add([...rows]));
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
        artist: song.artist,
        note: song.note,
        folderId: song.folderId,
      ),
    );
    _changed();
    return id;
  }

  @override
  Future<void> editSong(
    int id, {
    required String title,
    String? artist,
    String? note,
  }) async {
    _failIfRequested();
    _replace(
      id,
      (song) => Song(
        id: id,
        title: title,
        source: song.source,
        addedAt: song.addedAt,
        artist: artist,
        note: note,
        folderId: song.folderId,
      ),
    );
  }

  @override
  Future<void> markOpened(int id) async => openedIds.add(id);

  @override
  Future<int> createFolder(String name, {int? parentId}) async {
    _failIfRequested();
    final id = 100 + folders.length;
    folders.add(Folder(id: id, name: name, parentId: parentId));
    _changed();
    return id;
  }

  @override
  Future<void> renameFolder(int id, String name) async {
    final index = folders.indexWhere((folder) => folder.id == id);
    folders[index] = Folder(
      id: id,
      name: name,
      parentId: folders[index].parentId,
    );
    _changed();
  }

  Undo _undoable(void Function() change) {
    _failIfRequested();
    final (songsBefore, foldersBefore) = ([...songs], [...folders]);
    change();
    _changed();
    return () async {
      songs
        ..clear()
        ..addAll(songsBefore);
      folders
        ..clear()
        ..addAll(foldersBefore);
      _changed();
    };
  }

  Song _placed(Song song, int id, String title, int? folderId) => Song(
    id: id,
    title: title,
    source: song.source,
    addedAt: song.addedAt,
    artist: song.artist,
    note: song.note,
    folderId: folderId,
  );

  @override
  Future<Undo> moveItems(
    LibraryItems items, {
    required int? toFolderId,
  }) async => _undoable(() {
    for (final (index, song) in [...songs].indexed) {
      if (items.songIds.contains(song.id)) {
        songs[index] = _placed(song, song.id!, song.title, toFolderId);
      }
    }
    for (final (index, folder) in [...folders].indexed) {
      if (items.folderIds.contains(folder.id)) {
        folders[index] = Folder(
          id: folder.id,
          name: folder.name,
          parentId: toFolderId,
        );
      }
    }
  });

  @override
  Future<Undo> copyItems(
    LibraryItems items, {
    required int? toFolderId,
    required String Function(String name) nameBesideOriginal,
  }) async => _undoable(() {
    for (final song in [...songs]) {
      if (!items.songIds.contains(song.id)) continue;
      final title = song.folderId == toFolderId
          ? nameBesideOriginal(song.title)
          : song.title;
      songs.add(_placed(song, songs.length + 1, title, toFolderId));
    }
  });

  @override
  Future<Undo> deleteItems(LibraryItems items) async => _undoable(() {
    songs.removeWhere(
      (song) =>
          items.songIds.contains(song.id) ||
          items.folderIds.contains(song.folderId),
    );
    folders.removeWhere((folder) => items.folderIds.contains(folder.id));
  });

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
  Future<void> saveTransposition(int songId, Transposition changed) async {}
  @override
  Future<int> saveChord(ChordEvent chord) async => 1;
  @override
  Future<void> deleteChord(int id) async {}
  @override
  Future<void> changeSource(int id, MediaSource source) async {}
  @override
  Future<LibraryFile> exportLibrary() async =>
      LibraryFile(songs: [for (final song in songs) PracticeSong(song: song)]);

  @override
  Future<ImportResult> importLibrary(LibraryFile file) async {
    _failIfRequested();
    final before = songs.length;
    final added = <int>[];
    for (final entry in file.songs) {
      final id = await addSong(entry.song);
      if (songs.length > before + added.length) added.add(id);
    }
    return (
      added: added.length,
      skipped: file.songs.length - added.length,
      undo: () async {
        songs.removeWhere((song) => added.contains(song.id));
        _changed();
      },
    );
  }
}

class FakeLibraryFiles implements LibraryFiles {
  String? content;

  @override
  Future<bool> save(String name, String text) async {
    content = text;
    return true;
  }

  @override
  Future<String?> open() async => content;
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
