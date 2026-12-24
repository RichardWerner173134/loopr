import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/data/drift_song_repository.dart';
import 'package:loopr/domain/models.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart';

const _versionOneSchema = '''
CREATE TABLE "songs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "title" TEXT NOT NULL, "source_kind" TEXT NOT NULL, "uri_or_video_id" TEXT NOT NULL UNIQUE, "added_at_ms" INTEGER NOT NULL, "last_opened_at_ms" INTEGER NULL);
CREATE TABLE "markers" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "song_id" INTEGER NOT NULL REFERENCES songs (id) ON DELETE CASCADE, "position_ms" INTEGER NOT NULL, "name" TEXT NULL);
CREATE TABLE "loops" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "song_id" INTEGER NOT NULL REFERENCES songs (id) ON DELETE CASCADE, "start_ms" INTEGER NOT NULL, "end_ms" INTEGER NOT NULL, "name" TEXT NULL, CHECK (start_ms < end_ms));
CREATE TABLE "chords" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "song_id" INTEGER NOT NULL REFERENCES songs (id) ON DELETE CASCADE, "position_ms" INTEGER NOT NULL, "root" TEXT NOT NULL, "quality" TEXT NOT NULL);
CREATE INDEX markers_by_song ON markers (song_id, position_ms);
CREATE INDEX loops_by_song ON loops (song_id, start_ms);
CREATE INDEX chords_by_song ON chords (song_id, position_ms);
''';

const _versionOneData = '''
INSERT INTO songs VALUES (3, 'Blues', 'audioFile', 'content://1', 1000, 5123), (7, 'Clip', 'youtube', 'dQw4w9WgXcQ', 2000, NULL);
INSERT INTO markers VALUES (4, 3, 1001, 'Refrain'), (9, 7, 2002, NULL);
INSERT INTO loops VALUES (5, 3, 1001, 4004, 'Solo'), (8, 7, 10, 20, NULL);
INSERT INTO chords VALUES (6, 3, 1500, 'F#', 'minor7');
''';

void main() {
  late Directory directory;
  late File file;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('loopr_migration');
    file = File('${directory.path}/loopr.sqlite');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  T onDatabase<T>(T Function(Database) action) {
    final database = sqlite3.open(file.path);
    try {
      return action(database);
    } finally {
      database.close();
    }
  }

  void createVersionOne() => onDatabase(
    (database) => database
      ..execute(_versionOneSchema)
      ..execute(_versionOneData)
      ..userVersion = 1,
  );

  Future<void> withRepository(
    Future<void> Function(DriftSongRepository) action,
  ) async {
    final repository = DriftSongRepository(NativeDatabase(file));
    try {
      await action(repository);
    } finally {
      await repository.close();
    }
  }

  Future<void> expectVersionOneData(DriftSongRepository repository) async {
    final songs = await repository.watchSongs().first;
    expect(songs.map((s) => (s.id, s.title)), [(3, 'Blues'), (7, 'Clip')]);
    expect(songs.first.lastOpenedAt!.millisecondsSinceEpoch, 5123);
    expect(songs.last.source, const YouTubeSource('dQw4w9WgXcQ'));

    final marker = (await repository.watchMarkers(3).first).single;
    expect(marker.id, 4);
    expect(marker.position.inMilliseconds, 1001);
    expect(marker.name, 'Refrain');

    final loop = (await repository.watchLoops(3).first).single;
    expect(loop.id, 5);
    expect(loop.start.inMilliseconds, 1001);
    expect(loop.end.inMilliseconds, 4004);
    expect(loop.name, 'Solo');
    expect((await repository.watchLoops(7).first).single.id, 8);

    final chord = (await repository.watchChords(3).first).single;
    expect(chord.chord, const ChordSymbol('F#', ChordQuality.minor7));
  }

  Future<void> bindLoopStart(DriftSongRepository repository) async {
    final loop = (await repository.watchLoops(3).first).single;
    await repository.saveLoop(loop.copyWith(startMarkerId: () => 4));
  }

  test('upgrading keeps all data and lets loops bind to markers', () async {
    createVersionOne();
    await withRepository((repository) async {
      await expectVersionOneData(repository);
      await bindLoopStart(repository);
      final marker = (await repository.watchMarkers(3).first).single;
      await repository.saveMarker(
        marker.copyWith(position: const Duration(seconds: 9)),
      );
      final loop = (await repository.watchLoops(3).first).single;
      expect(
        (loop.start.inMilliseconds, loop.end.inMilliseconds),
        (4004, 9000),
      );
      expect(loop.endMarkerId, 4);
    });
  });

  test('an upgraded file has the same schema as a new one', () async {
    Set<String> schema() => onDatabase(
      (database) => {
        for (final row in database.select(
          'SELECT sql FROM sqlite_master WHERE sql IS NOT NULL',
        ))
          row['sql'] as String,
      },
    );
    createVersionOne();
    await withRepository((r) => r.watchSongs().first);
    final upgraded = schema();
    expect(onDatabase((d) => d.userVersion), 4);
    expect(onDatabase((d) => d.select('PRAGMA foreign_key_check')), isEmpty);
    file.deleteSync();
    await withRepository((r) => r.watchSongs().first);
    expect(upgraded, schema());
  });

  test('upgrading again after an older app version keeps bindings', () async {
    createVersionOne();
    await withRepository(bindLoopStart);
    onDatabase((database) => database.userVersion = 1);
    await withRepository((repository) async {
      await expectVersionOneData(repository);
      final loop = (await repository.watchLoops(3).first).single;
      expect(loop.startMarkerId, 4);
    });
  });

  test('upgrading tolerates a single existing marker column', () async {
    createVersionOne();
    onDatabase(
      (database) => database.execute(
        'ALTER TABLE loops ADD COLUMN start_marker_id INTEGER NULL',
      ),
    );
    await withRepository(expectVersionOneData);
  });

  test('opening a file from a newer app version keeps its data', () async {
    createVersionOne();
    await withRepository((r) => r.watchSongs().first);
    onDatabase((database) => database.userVersion = 5);
    await withRepository(expectVersionOneData);
  });
}
