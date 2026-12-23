import 'package:drift/drift.dart';

import '../domain/models.dart';

part 'database.g.dart';

enum SourceKind { audioFile, videoFile, youtube }

@DataClassName('SongRow')
class Songs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get sourceKind => textEnum<SourceKind>()();
  TextColumn get uriOrVideoId => text().unique()();
  IntColumn get addedAtMs => integer()();
  IntColumn get lastOpenedAtMs => integer().nullable()();
}

@DataClassName('MarkerRow')
@TableIndex(name: 'markers_by_song', columns: {#songId, #positionMs})
class Markers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get positionMs => integer()();
  TextColumn get name => text().nullable()();
}

@DataClassName('LoopRow')
@TableIndex(name: 'loops_by_song', columns: {#songId, #startMs})
class Loops extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
  TextColumn get name => text().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (start_ms < end_ms)'];
}

@DataClassName('ChordRow')
@TableIndex(name: 'chords_by_song', columns: {#songId, #positionMs})
class Chords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get positionMs => integer()();
  TextColumn get root => text()();
  TextColumn get quality => textEnum<ChordQuality>()();
}

@DriftDatabase(tables: [Songs, Markers, Loops, Chords])
class LooprDatabase extends _$LooprDatabase {
  LooprDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, _, _) async {},
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
