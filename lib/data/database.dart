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
  @ReferenceName('loopsStartingHere')
  IntColumn get startMarkerId => integer().nullable().references(
    Markers,
    #id,
    onDelete: KeyAction.setNull,
  )();
  @ReferenceName('loopsEndingHere')
  IntColumn get endMarkerId => integer().nullable().references(
    Markers,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get name => text().nullable()();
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, _) async {
      if (from < 2) await _letLoopsReferenceMarkers(migrator);
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _letLoopsReferenceMarkers(Migrator migrator) async {
    final existingColumns = await _columnNames(loops.actualTableName);
    await migrator.alterTable(
      TableMigration(
        loops,
        newColumns: [
          for (final column in [loops.startMarkerId, loops.endMarkerId])
            if (!existingColumns.contains(column.name)) column,
        ],
      ),
    );
  }

  Future<Set<String>> _columnNames(String table) async {
    final columns = await customSelect('PRAGMA table_info("$table")').get();
    return {for (final column in columns) column.read<String>('name')};
  }
}
