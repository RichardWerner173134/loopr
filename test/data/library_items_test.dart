import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/data/drift_song_repository.dart';
import 'package:loopr/data/song_repository.dart';
import 'package:loopr/domain/models.dart';

void main() {
  late DriftSongRepository repository;
  setUp(() => repository = DriftSongRepository(NativeDatabase.memory()));
  tearDown(() => repository.close());

  Future<int> addSong(String videoId, {int? folderId}) => repository.addSong(
    Song(
      title: videoId,
      source: YouTubeSource(videoId),
      addedAt: DateTime(2026),
      artist: 'Oasis',
      note: 'Kapo 2',
      folderId: folderId,
    ),
  );

  Future<List<Song>> songs() => repository.watchSongs().first;
  Future<List<Folder>> folders() => repository.watchFolders().first;

  Future<Set<String>> places() async {
    final names = {for (final folder in await folders()) folder.id: folder};
    String path(int? id) => switch (names[id]) {
      null => '',
      final folder => '${path(folder.parentId)}${folder.name}/',
    };
    return {
      for (final folder in names.values) path(folder.id),
      for (final song in await songs()) '${path(song.folderId)}${song.title}',
    };
  }

  Future<Undo> copy(LibraryItems items, int? to) => repository.copyItems(
    items,
    toFolderId: to,
    nameBesideOriginal: (name) => '$name (Kopie)',
  );

  Future<List<Object?>> practiceData(int songId) async {
    final markers = await repository.watchMarkers(songId).first;
    final loops = await repository.watchLoops(songId).first;
    final chords = await repository.watchChords(songId).first;
    final markerNames = {for (final marker in markers) marker.id: marker.name};
    return [
      for (final marker in markers) (marker.name, marker.position),
      for (final loop in loops)
        (loop.start, loop.end, markerNames[loop.startMarkerId], loop.name),
      for (final chord in chords) (chord.position, chord.chord),
    ];
  }

  Future<void> addPracticeData(int songId) async {
    final markerId = await repository.saveMarker(
      Marker(
        songId: songId,
        position: const Duration(seconds: 2),
        name: 'Refrain',
      ),
    );
    await repository.saveLoop(
      LoopRegion(
        songId: songId,
        start: const Duration(seconds: 2),
        end: const Duration(seconds: 5),
        startMarkerId: markerId,
        name: 'Solo',
      ),
    );
    await repository.saveChord(
      ChordEvent(
        songId: songId,
        position: const Duration(seconds: 1),
        chord: const ChordSymbol('A', ChordQuality.minor),
      ),
    );
  }

  late int guitar;
  late int fingerpicking;
  late int wonderwall;

  setUp(() async {
    guitar = await repository.createFolder('Gitarre');
    fingerpicking = await repository.createFolder(
      'Fingerpicking',
      parentId: guitar,
    );
    wonderwall = await addSong('wonderwall', folderId: fingerpicking);
    await addPracticeData(wonderwall);
  });

  const initial = {
    'Gitarre/',
    'Gitarre/Fingerpicking/',
    'Gitarre/Fingerpicking/wonderwall',
  };

  test('stores and edits artist and note', () async {
    var song = (await songs()).single;
    expect((song.artist, song.note), ('Oasis', 'Kapo 2'));
    await repository.editSong(wonderwall, title: 'Neu', artist: 'Ich');
    song = (await songs()).single;
    expect((song.title, song.artist, song.note), ('Neu', 'Ich', null));
    expect(song.folderId, fingerpicking);
  });

  test('moves songs and folders and undoes it', () async {
    final undo = await repository.moveItems(
      LibraryItems(songIds: {wonderwall}, folderIds: {fingerpicking}),
      toFolderId: null,
    );
    expect(await places(), {'Gitarre/', 'Fingerpicking/', 'wonderwall'});
    await undo();
    expect(await places(), initial);
  });

  test('a folder cannot move into itself or its subfolders', () async {
    for (final target in [guitar, fingerpicking]) {
      await expectLater(
        repository.moveItems(
          LibraryItems(folderIds: {guitar}),
          toFolderId: target,
        ),
        throwsArgumentError,
      );
    }
    expect(await places(), initial);
  });

  test('copies a song with independent practice data', () async {
    final undo = await copy(LibraryItems(songIds: {wonderwall}), guitar);
    final copied = (await songs()).firstWhere((s) => s.id != wonderwall);
    expect(copied.title, 'wonderwall');
    expect((copied.artist, copied.note), ('Oasis', 'Kapo 2'));
    final original = await practiceData(wonderwall);
    expect(await practiceData(copied.id!), original);

    final marker = (await repository.watchMarkers(copied.id!).first).single;
    await repository.saveMarker(marker.copyWith(position: Duration.zero));
    expect(await practiceData(wonderwall), original);

    await undo();
    expect(await places(), initial);
  });

  test('a copy beside its original gets another name', () async {
    await copy(LibraryItems(songIds: {wonderwall}), fingerpicking);
    await copy(LibraryItems(folderIds: {guitar}), null);
    expect(await places(), {
      ...initial,
      'Gitarre/Fingerpicking/wonderwall (Kopie)',
      'Gitarre (Kopie)/',
      'Gitarre (Kopie)/Fingerpicking/',
      'Gitarre (Kopie)/Fingerpicking/wonderwall',
      'Gitarre (Kopie)/Fingerpicking/wonderwall (Kopie)',
    });
  });

  test('a folder can be copied into itself once', () async {
    await copy(LibraryItems(folderIds: {guitar}), fingerpicking);
    expect(await places(), {
      ...initial,
      'Gitarre/Fingerpicking/Gitarre/',
      'Gitarre/Fingerpicking/Gitarre/Fingerpicking/',
      'Gitarre/Fingerpicking/Gitarre/Fingerpicking/wonderwall',
    });
  });

  test('adding a copied video again opens one of the copies', () async {
    await copy(LibraryItems(songIds: {wonderwall}), guitar);
    final ids = {for (final song in await songs()) song.id};
    expect(ids, contains(await addSong('wonderwall')));
    expect(await songs(), hasLength(2));
  });

  test('deletes a folder with its content and restores everything', () async {
    final before = await practiceData(wonderwall);
    final undo = await repository.deleteItems(
      LibraryItems(folderIds: {guitar}),
    );
    expect(await places(), isEmpty);
    expect(await practiceData(wonderwall), isEmpty);
    await undo();
    expect(await places(), initial);
    expect(await practiceData(wonderwall), before);
  });

  test('the key of a song is kept, copied and restored', () async {
    const transposition = Transposition(
      written: ChordVersion.mine,
      shown: ChordVersion.original,
      semitones: -3,
    );
    final id = await addSong('in C');
    Future<List<Song>> both() async => [
      ...(await songs()).where((song) => song.title.startsWith('in C')),
    ];
    expect((await both()).single.transposition, isNull);
    await repository.saveTransposition(id, transposition);
    await copy(LibraryItems(songIds: {id}), null);
    expect((await both()).map((song) => song.transposition), [
      transposition,
      transposition,
    ]);
    final undo = await repository.deleteItems(LibraryItems(songIds: {id}));
    await undo();
    expect(
      (await songs()).firstWhere((song) => song.id == id).transposition,
      transposition,
    );
  });
}
