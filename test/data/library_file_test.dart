import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/data/drift_song_repository.dart';
import 'package:loopr/data/library_file.dart';
import 'package:loopr/domain/models.dart';

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  late DriftSongRepository source;
  late DriftSongRepository target;

  setUp(() {
    source = DriftSongRepository(NativeDatabase.memory());
    target = DriftSongRepository(NativeDatabase.memory());
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  Future<void> fillSource() async {
    final jazz = await source.createFolder('Jazz');
    final ballads = await source.createFolder('Balladen', parentId: jazz);
    await source.createFolder('Leer');
    final song = await source.addSong(
      Song(
        title: 'Misty',
        artist: 'Ella',
        note: 'langsam',
        source: const YouTubeSource('abc'),
        addedAt: DateTime(2026),
        folderId: ballads,
      ),
    );
    await source.addSong(
      Song(
        title: 'Aufnahme',
        source: const LocalSource(uri: 'content://1', hasVideo: true),
        addedAt: DateTime(2026),
      ),
    );
    await source.saveTransposition(
      song,
      const Transposition(
        written: ChordVersion.original,
        shown: ChordVersion.mine,
        semitones: 2,
      ),
    );
    final marker = await source.saveMarker(
      Marker(songId: song, position: ms(1000), name: 'A'),
    );
    await source.saveLoop(
      LoopRegion(
        songId: song,
        start: ms(1000),
        end: ms(4000),
        startMarkerId: marker,
        name: 'Anfang',
      ),
    );
    await source.saveChord(
      ChordEvent(
        songId: song,
        position: ms(1200),
        chord: const ChordSymbol('Bb', ChordQuality.major7),
      ),
    );
  }

  Future<LibraryFile> exported() async =>
      LibraryFile.decode((await source.exportLibrary()).encode());

  test('everything survives the way to another device', () async {
    await fillSource();
    final result = await target.importLibrary(await exported());
    expect((result.added, result.skipped), (2, 0));
    expect(
      (await target.exportLibrary()).encode(),
      (await source.exportLibrary()).encode(),
    );
    final songs = await target.watchSongs().first;
    final misty = songs.firstWhere((song) => song.title == 'Misty');
    final loop = (await target.watchLoops(misty.id!).first).single;
    final marker = (await target.watchMarkers(misty.id!).first).single;
    expect(loop.startMarkerId, marker.id);
    expect(misty.transposition!.semitones, 2);
  });

  test('importing twice adds nothing, undo leaves nothing', () async {
    await fillSource();
    final file = await exported();
    final first = await target.importLibrary(file);
    final second = await target.importLibrary(file);
    expect((second.added, second.skipped), (0, 2));
    expect(await target.watchFolders().first, hasLength(3));
    await first.undo();
    expect(await target.watchSongs().first, isEmpty);
    expect(await target.watchFolders().first, isEmpty);
  });

  test('a lost file gets a new source', () async {
    await fillSource();
    final song = (await source.watchSongs().first).firstWhere(
      (song) => song.title == 'Aufnahme',
    );
    const moved = LocalSource(uri: 'content://2', hasVideo: false);
    await source.changeSource(song.id!, moved);
    final changed = (await source.watchSongs().first).firstWhere(
      (other) => other.id == song.id,
    );
    expect(changed.source, moved);
  });

  for (final text in [
    '',
    'hallo',
    '[]',
    '{"format":"andere","version":1}',
    '{"format":"loopr","version":99}',
    '{"format":"loopr","version":1,"songs":[{"title":"x"}]}',
    '{"format":"loopr","version":1,"songs":[{"title":"x","youtube":"a",'
        '"chords":[{"at":0,"root":"H","quality":"major"}]}]}',
  ]) {
    test('refuses "$text"', () {
      expect(() => LibraryFile.decode(text), throwsFormatException);
    });
  }
}
