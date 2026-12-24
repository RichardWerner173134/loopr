import 'package:drift/drift.dart';

import '../domain/models.dart';

part 'database.g.dart';

enum SourceKind { audioFile, videoFile, youtube }

@DataClassName('FolderRow')
class Folders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get parentId => integer().nullable().references(
    Folders,
    #id,
    onDelete: KeyAction.cascade,
  )();
}

@DataClassName('SongRow')
class Songs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get sourceKind => textEnum<SourceKind>()();
  TextColumn get uriOrVideoId => text()();
  IntColumn get addedAtMs => integer()();
  IntColumn get lastOpenedAtMs => integer().nullable()();
  TextColumn get artist => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get folderId => integer().nullable().references(
    Folders,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get writtenVersion => textEnum<ChordVersion>().nullable()();
  TextColumn get shownVersion => textEnum<ChordVersion>().nullable()();
  IntColumn get transposeSemitones => integer().nullable()();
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

@DriftDatabase(tables: [Folders, Songs, Markers, Loops, Chords])
class LooprDatabase extends _$LooprDatabase {
  LooprDatabase(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, _) async {
      if (from < 2) await _letLoopsReferenceMarkers(migrator);
      if (from < 4) await _addFoldersAndSongDetails(migrator);
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _letLoopsReferenceMarkers(Migrator migrator) =>
      _rebuildWith(migrator, loops, [loops.startMarkerId, loops.endMarkerId]);

  Future<void> _addFoldersAndSongDetails(Migrator migrator) async {
    if ((await _columnNames(folders.actualTableName)).isEmpty) {
      await migrator.createTable(folders);
    }
    await _rebuildWith(migrator, songs, [
      songs.artist,
      songs.note,
      songs.folderId,
      songs.writtenVersion,
      songs.shownVersion,
      songs.transposeSemitones,
    ]);
  }

  Future<void> _rebuildWith(
    Migrator migrator,
    TableInfo table,
    List<GeneratedColumn> columns,
  ) async {
    final existing = await _columnNames(table.actualTableName);
    await migrator.alterTable(
      TableMigration(
        table,
        newColumns: [
          for (final column in columns)
            if (!existing.contains(column.name)) column,
        ],
      ),
    );
  }

  Future<Set<String>> _columnNames(String table) async {
    final columns = await customSelect('PRAGMA table_info("$table")').get();
    return {for (final column in columns) column.read<String>('name')};
  }
}
