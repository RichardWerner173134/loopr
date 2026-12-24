import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/data/drift_song_repository.dart';
import 'package:loopr/domain/models.dart';

const _audio = LocalSource(uri: 'content://media/1', hasVideo: false);
const _video = LocalSource(uri: 'content://media/2', hasVideo: true);
const _youTube = YouTubeSource('dQw4w9WgXcQ');

Song _song(String title, MediaSource source, {int addedAtMs = 1000}) => Song(
  title: title,
  source: source,
  addedAt: DateTime.fromMillisecondsSinceEpoch(addedAtMs),
);

void main() {
  late DriftSongRepository repository;
  late DateTime now;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    now = DateTime.fromMillisecondsSinceEpoch(5123);
    repository = DriftSongRepository(NativeDatabase.memory(), now: () => now);
  });
  tearDown(() => repository.close());

  Future<List<String>> titles() async => [
    for (final song in await repository.watchSongs().first) song.title,
  ];

  test('round-trips every source type with millisecond times', () async {
    for (final source in [_audio, _video, _youTube]) {
      await repository.addSong(_song('$source', source, addedAtMs: 1234));
    }
    final songs = await repository.watchSongs().first;
    expect(
      songs.map((s) => s.source),
      unorderedEquals([_audio, _video, _youTube]),
    );
    expect(songs.first.addedAt.millisecondsSinceEpoch, 1234);
    expect(songs.first.lastOpenedAt, isNull);
  });

  test('orders by most recently opened or added', () async {
    final a = await repository.addSong(_song('a', _audio, addedAtMs: 1000));
    await repository.addSong(_song('b', _video, addedAtMs: 2000));
    expect(await titles(), ['b', 'a']);
    await repository.markOpened(a);
    expect(await titles(), ['a', 'b']);
    await repository.addSong(_song('c', _youTube, addedAtMs: 9000));
    expect(await titles(), ['c', 'a', 'b']);
    final opened = (await repository.watchSongs().first)[1];
    expect(opened.lastOpenedAt, now);
  });

  test('adding a stored source returns its id and keeps its title', () async {
    final first = await repository.addSong(_song('first', _youTube));
    final again = await repository.addSong(_song('again', _youTube));
    expect(again, first);
    expect(await titles(), ['first']);
  });

  test('concurrent adds of one source store it once', () async {
    final ids = await Future.wait([
      repository.addSong(_song('a', _audio)),
      repository.addSong(_song('b', _audio)),
    ]);
    expect(ids.toSet(), hasLength(1));
    expect(await titles(), hasLength(1));
  });

  test('song stream emits on listen, add, rename and delete', () async {
    final songs = StreamIterator(
      repository.watchSongs().map((list) => list.map((s) => s.title).toList()),
    );
    Future<List<String>> nextTitles() async {
      await songs.moveNext();
      return songs.current;
    }

    expect(await nextTitles(), isEmpty);
    final id = await repository.addSong(_song('old', _audio));
    expect(await nextTitles(), ['old']);
    await repository.editSong(id, title: 'new');
    expect(await nextTitles(), ['new']);
    await repository.deleteItems(LibraryItems(songIds: {id}));
    expect(await nextTitles(), isEmpty);
    await songs.cancel();
  });

  test('a paused song stream delivers the latest state on resume', () async {
    var latest = <Song>[];
    final subscription = repository.watchSongs().listen((s) => latest = s);
    await pumpEventQueue();
    subscription.pause();
    await repository.addSong(_song('a', _audio));
    await pumpEventQueue();
    subscription.resume();
    await pumpEventQueue();
    expect(latest.map((s) => s.title), ['a']);
    await subscription.cancel();
  });

  group('annotations', () {
    late int songId;
    setUp(() async => songId = await repository.addSong(_song('a', _audio)));

    test('markers are sorted, updated and deleted', () async {
      Marker marker(int ms, [String? name]) => Marker(
        songId: songId,
        position: Duration(milliseconds: ms),
        name: name,
      );
      await repository.saveMarker(marker(2001));
      final id = await repository.saveMarker(marker(1501, 'Refrain'));
      var stored = await repository.watchMarkers(songId).first;
      expect(stored.map((m) => m.position.inMilliseconds), [1501, 2001]);
      expect(stored.first.name, 'Refrain');

      final moved = stored.first.copyWith(
        position: const Duration(seconds: 3),
        name: () => null,
      );
      expect(await repository.saveMarker(moved), id);
      stored = await repository.watchMarkers(songId).first;
      expect(stored.map((m) => m.position.inMilliseconds), [2001, 3000]);
      expect(stored.last.name, isNull);

      await repository.deleteMarker(id);
      expect(await repository.watchMarkers(songId).first, hasLength(1));
    });

    test('loops are sorted, updated and deleted', () async {
      LoopRegion loop(int start, int end) => LoopRegion(
        songId: songId,
        start: Duration(milliseconds: start),
        end: Duration(milliseconds: end),
      );
      await repository.saveLoop(loop(4000, 8000));
      final id = await repository.saveLoop(loop(1001, 9000));
      var stored = await repository.watchLoops(songId).first;
      expect(stored.map((l) => l.start.inMilliseconds), [1001, 4000]);

      await repository.saveLoop(
        stored.first.copyWith(
          end: const Duration(milliseconds: 2002),
          name: () => 'Solo',
        ),
      );
      stored = await repository.watchLoops(songId).first;
      expect(stored.first.id, id);
      expect(stored.first.end.inMilliseconds, 2002);
      expect(stored.first.name, 'Solo');

      await repository.deleteLoop(id);
      expect(await repository.watchLoops(songId).first, hasLength(1));
    });

    test('a loop must start before it ends', () {
      const second = Duration(seconds: 1);
      expect(
        repository.saveLoop(
          LoopRegion(songId: songId, start: second, end: second),
        ),
        throwsArgumentError,
      );
    });

    test(
      'chords keep every quality, are sorted, updated and deleted',
      () async {
        for (final quality in ChordQuality.values.reversed) {
          await repository.saveChord(
            ChordEvent(
              songId: songId,
              position: Duration(seconds: quality.index),
              chord: ChordSymbol('F#', quality),
            ),
          );
        }
        var stored = await repository.watchChords(songId).first;
        expect(stored.map((c) => c.chord.quality), ChordQuality.values);

        const changed = ChordSymbol('Bb', ChordQuality.sus4);
        await repository.saveChord(stored.first.copyWith(chord: changed));
        stored = await repository.watchChords(songId).first;
        expect(stored.first.chord, changed);

        await repository.deleteChord(stored.first.id!);
        expect(
          await repository.watchChords(songId).first,
          hasLength(ChordQuality.values.length - 1),
        );
      },
    );

    test('updating a deleted marker does not bring it back', () async {
      final id = await repository.saveMarker(
        Marker(songId: songId, position: Duration.zero),
      );
      final stored = (await repository.watchMarkers(songId).first).single;
      await repository.deleteMarker(id);
      await repository.saveMarker(stored);
      expect(await repository.watchMarkers(songId).first, isEmpty);
    });

    test('deleting a song cascades and notifies open streams', () async {
      final otherId = await repository.addSong(_song('b', _video));
      const start = Duration(seconds: 1);
      for (final id in [songId, otherId]) {
        await repository.saveMarker(Marker(songId: id, position: start));
        await repository.saveLoop(
          LoopRegion(songId: id, start: start, end: start * 2),
        );
        await repository.saveChord(
          ChordEvent(
            songId: id,
            position: start,
            chord: const ChordSymbol('C', ChordQuality.major),
          ),
        );
      }
      final emptied = Future.wait([
        repository.watchMarkers(songId).firstWhere((l) => l.isEmpty),
        repository.watchLoops(songId).firstWhere((l) => l.isEmpty),
        repository.watchChords(songId).firstWhere((l) => l.isEmpty),
      ]);
      await repository.deleteItems(LibraryItems(songIds: {songId}));
      await emptied.timeout(const Duration(seconds: 5));
      expect(await repository.watchMarkers(otherId).first, hasLength(1));
      expect(await repository.watchLoops(otherId).first, hasLength(1));
      expect(await repository.watchChords(otherId).first, hasLength(1));
    });
  });
}
