import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/data/drift_song_repository.dart';
import 'package:loopr/domain/models.dart';

void main() {
  test('opens a database last used by a newer app version', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final directory = Directory.systemTemp.createTempSync('loopr_schema');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/loopr.sqlite');

    final original = DriftSongRepository(NativeDatabase(file));
    final songId = await original.addSong(
      Song(
        title: 'Song',
        source: const YouTubeSource('dQw4w9WgXcQ'),
        addedAt: DateTime(2026),
      ),
    );
    await original.saveLoop(
      LoopRegion(
        songId: songId,
        start: const Duration(seconds: 1),
        end: const Duration(seconds: 2),
      ),
    );
    await original.close();

    final reopened = DriftSongRepository(
      NativeDatabase(
        file,
        setup: (database) {
          database.execute('ALTER TABLE loops ADD COLUMN start_marker_id INT');
          database.execute('ALTER TABLE loops ADD COLUMN end_marker_id INT');
          database.execute('PRAGMA user_version = 2');
        },
      ),
    );
    expect((await reopened.watchSongs().first).single.title, 'Song');
    final loop = (await reopened.watchLoops(songId).first).single;
    expect(loop.end, const Duration(seconds: 2));
    await reopened.saveLoop(loop.copyWith(end: const Duration(seconds: 3)));
    await reopened.close();
  });
}
