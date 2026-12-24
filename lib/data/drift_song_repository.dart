import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/models.dart';
import 'database.dart';
import 'library_file.dart';
import 'song_repository.dart';

typedef _LibraryRows = ({
  List<FolderRow> folders,
  List<SongRow> songs,
  List<MarkerRow> markers,
  List<LoopRow> loops,
  List<ChordRow> chords,
});

class DriftSongRepository implements SongRepository {
  DriftSongRepository(QueryExecutor executor, {this._now = DateTime.now})
    : _db = LooprDatabase(executor);

  factory DriftSongRepository.open() =>
      DriftSongRepository(driftDatabase(name: 'loopr'));

  final LooprDatabase _db;
  final DateTime Function() _now;

  Future<void> close() => _db.close();

  @override
  Stream<List<Song>> watchSongs() {
    final query = _db.select(_db.songs)..orderBy(_latestFirst);
    return query.map(_toSong).watch();
  }

  static final _latestFirst = <OrderingTerm Function($SongsTable)>[
    (s) => OrderingTerm.desc(coalesce([s.lastOpenedAtMs, s.addedAtMs])),
    (s) => OrderingTerm.desc(s.id),
  ];

  @override
  Stream<List<Folder>> watchFolders() => _db
      .select(_db.folders)
      .map((row) => Folder(id: row.id, name: row.name, parentId: row.parentId))
      .watch();

  @override
  Future<int> addSong(Song song) {
    final (kind, uriOrVideoId) = _toColumns(song.source);
    return _db.transaction(() async {
      final existing = await _songFrom(uriOrVideoId);
      if (existing != null) return existing.id;
      return _db
          .into(_db.songs)
          .insert(
            SongsCompanion.insert(
              title: song.title,
              sourceKind: kind,
              uriOrVideoId: uriOrVideoId,
              addedAtMs: song.addedAt.millisecondsSinceEpoch,
              lastOpenedAtMs: Value(song.lastOpenedAt?.millisecondsSinceEpoch),
              artist: Value(song.artist),
              note: Value(song.note),
              folderId: Value(song.folderId),
            ),
          );
    });
  }

  static (SourceKind, String) _toColumns(MediaSource source) =>
      switch (source) {
        LocalSource(:final uri, hasVideo: true) => (SourceKind.videoFile, uri),
        LocalSource(:final uri) => (SourceKind.audioFile, uri),
        YouTubeSource(:final videoId) => (SourceKind.youtube, videoId),
      };

  Future<SongRow?> _songFrom(String uriOrVideoId) =>
      (_db.select(_db.songs)
            ..where((s) => s.uriOrVideoId.equals(uriOrVideoId))
            ..orderBy(_latestFirst)
            ..limit(1))
          .getSingleOrNull();

  @override
  Future<void> changeSource(int id, MediaSource source) {
    final (kind, uriOrVideoId) = _toColumns(source);
    return _updateSong(
      id,
      SongsCompanion(
        sourceKind: Value(kind),
        uriOrVideoId: Value(uriOrVideoId),
      ),
    );
  }

  @override
  Future<LibraryFile> exportLibrary() => _db.transaction(() async {
    final folders = {
      for (final folder in await _db.select(_db.folders).get())
        folder.id: folder,
    };
    List<String> pathOf(int? id) => switch (folders[id]) {
      final folder? => [...pathOf(folder.parentId), folder.name],
      null => const [],
    };
    final songs = await (_db.select(
      _db.songs,
    )..orderBy([(s) => OrderingTerm.asc(s.id)])).map(_toSong).get();
    return LibraryFile(
      folderPaths: [for (final id in folders.keys) pathOf(id)],
      songs: [
        for (final song in songs)
          PracticeSong(
            song: song,
            folderPath: pathOf(song.folderId),
            markers: await watchMarkers(song.id!).first,
            loops: await watchLoops(song.id!).first,
            chords: await watchChords(song.id!).first,
          ),
      ],
    );
  });

  @override
  Future<ImportResult> importLibrary(LibraryFile file) =>
      _db.transaction(() async {
        final newFolders = <int>{};
        final newSongs = <int>{};
        for (final path in file.folderPaths) {
          await _folderAt(path, newFolders);
        }
        var skipped = 0;
        for (final entry in file.songs) {
          if (await _songFrom(_toColumns(entry.song.source).$2) != null) {
            skipped++;
            continue;
          }
          newSongs.add(
            await _importSong(
              entry,
              await _folderAt(entry.folderPath, newFolders),
            ),
          );
        }
        final imported = LibraryItems(songIds: newSongs, folderIds: newFolders);
        return (
          added: newSongs.length,
          skipped: skipped,
          undo: () async {
            await deleteItems(imported);
          },
        );
      });

  Future<int?> _folderAt(List<String> path, Set<int> created) async {
    int? parentId;
    for (final name in path) {
      final parent = parentId;
      final existing =
          await (_db.select(_db.folders)
                ..where(
                  (f) =>
                      f.name.equals(name) &
                      (parent == null
                          ? f.parentId.isNull()
                          : f.parentId.equals(parent)),
                )
                ..limit(1))
              .getSingleOrNull();
      parentId = existing?.id ?? await createFolder(name, parentId: parent);
      if (existing == null) created.add(parentId);
    }
    return parentId;
  }

  Future<int> _importSong(PracticeSong entry, int? folderId) async {
    final song = entry.song;
    final songId = await addSong(
      Song(
        title: song.title,
        artist: song.artist,
        note: song.note,
        source: song.source,
        addedAt: _now(),
        folderId: folderId,
      ),
    );
    if (song.transposition case final transposition?) {
      await saveTransposition(songId, transposition);
    }
    final markerIds = <int?, int>{};
    for (final marker in entry.markers) {
      markerIds[marker.id] = await saveMarker(
        Marker(songId: songId, position: marker.position, name: marker.name),
      );
    }
    for (final loop in entry.loops) {
      await saveLoop(
        LoopRegion(
          songId: songId,
          start: loop.start,
          end: loop.end,
          startMarkerId: markerIds[loop.startMarkerId],
          endMarkerId: markerIds[loop.endMarkerId],
          name: loop.name,
        ),
      );
    }
    for (final chord in entry.chords) {
      await saveChord(
        ChordEvent(
          songId: songId,
          position: chord.position,
          chord: chord.chord,
        ),
      );
    }
    return songId;
  }

  @override
  Future<void> editSong(
    int id, {
    required String title,
    String? artist,
    String? note,
  }) => _updateSong(
    id,
    SongsCompanion(
      title: Value(title),
      artist: Value(artist),
      note: Value(note),
    ),
  );

  @override
  Future<void> markOpened(int id) => _updateSong(
    id,
    SongsCompanion(lastOpenedAtMs: Value(_now().millisecondsSinceEpoch)),
  );

  @override
  Future<void> saveTransposition(int songId, Transposition transposition) =>
      _updateSong(
        songId,
        SongsCompanion(
          writtenVersion: Value(transposition.written),
          shownVersion: Value(transposition.shown),
          transposeSemitones: Value(transposition.semitones),
        ),
      );

  Future<void> _updateSong(int id, SongsCompanion changes) =>
      (_db.update(_db.songs)..where((s) => s.id.equals(id))).write(changes);

  @override
  Future<int> createFolder(String name, {int? parentId}) => _db
      .into(_db.folders)
      .insert(FoldersCompanion.insert(name: name, parentId: Value(parentId)));

  @override
  Future<void> renameFolder(int id, String name) =>
      _updateFolder(id, FoldersCompanion(name: Value(name)));

  Future<void> _updateFolder(int id, FoldersCompanion changes) =>
      (_db.update(_db.folders)..where((f) => f.id.equals(id))).write(changes);

  @override
  Future<Undo> moveItems(LibraryItems items, {required int? toFolderId}) =>
      _db.transaction(() async {
        final before = await _rowsOf(items);
        if (before.folders.any((folder) => folder.id == toFolderId)) {
          throw ArgumentError.value(toFolderId, 'toFolderId', 'Inside itself');
        }
        final songs = before.songs.where((s) => items.songIds.contains(s.id));
        final folders = before.folders.where(
          (f) => items.folderIds.contains(f.id),
        );
        Future<void> place(
          int? Function(SongRow) songFolder,
          int? Function(FolderRow) folderParent,
        ) async {
          for (final song in songs) {
            await _updateSong(
              song.id,
              SongsCompanion(folderId: Value(songFolder(song))),
            );
          }
          for (final folder in folders) {
            await _updateFolder(
              folder.id,
              FoldersCompanion(parentId: Value(folderParent(folder))),
            );
          }
        }

        await place((_) => toFolderId, (_) => toFolderId);
        return () => _db.transaction(
          () => place((song) => song.folderId, (folder) => folder.parentId),
        );
      });

  @override
  Future<Undo> copyItems(
    LibraryItems items, {
    required int? toFolderId,
    required String Function(String name) nameBesideOriginal,
  }) => _db.transaction(() async {
    final original = await _rowsOf(items);
    String nameFor(String name, int? originalFolderId) =>
        originalFolderId == toFolderId ? nameBesideOriginal(name) : name;

    final folderCopies = <int, int>{};
    for (final folder in original.folders) {
      final isChosen = items.folderIds.contains(folder.id);
      folderCopies[folder.id] = await createFolder(
        isChosen ? nameFor(folder.name, folder.parentId) : folder.name,
        parentId: isChosen ? toFolderId : folderCopies[folder.parentId],
      );
    }
    final songCopies = <int, int>{};
    for (final song in original.songs) {
      final isChosen = items.songIds.contains(song.id);
      songCopies[song.id] = await _db
          .into(_db.songs)
          .insert(
            song
                .toCompanion(false)
                .copyWith(
                  id: const Value.absent(),
                  title: Value(
                    isChosen ? nameFor(song.title, song.folderId) : song.title,
                  ),
                  folderId: Value(
                    isChosen ? toFolderId : folderCopies[song.folderId],
                  ),
                ),
          );
    }
    await _copyPracticeData(original, songCopies);
    final copies = LibraryItems(
      songIds: songCopies.values.toSet(),
      folderIds: folderCopies.values.toSet(),
    );
    return () => deleteItems(copies);
  });

  Future<void> _copyPracticeData(
    _LibraryRows original,
    Map<int, int> songCopies,
  ) async {
    final markerCopies = <int, int>{};
    for (final marker in original.markers) {
      markerCopies[marker.id] = await _db
          .into(_db.markers)
          .insert(
            marker
                .toCompanion(false)
                .copyWith(
                  id: const Value.absent(),
                  songId: Value(songCopies[marker.songId]!),
                ),
          );
    }
    await _db.batch(
      (batch) => batch
        ..insertAll(_db.loops, [
          for (final loop in original.loops)
            loop
                .toCompanion(false)
                .copyWith(
                  id: const Value.absent(),
                  songId: Value(songCopies[loop.songId]!),
                  startMarkerId: Value(markerCopies[loop.startMarkerId]),
                  endMarkerId: Value(markerCopies[loop.endMarkerId]),
                ),
        ])
        ..insertAll(_db.chords, [
          for (final chord in original.chords)
            chord
                .toCompanion(false)
                .copyWith(
                  id: const Value.absent(),
                  songId: Value(songCopies[chord.songId]!),
                ),
        ]),
    );
  }

  @override
  Future<Undo> deleteItems(LibraryItems items) => _db.transaction(() async {
    final deleted = await _rowsOf(items);
    await (_db.delete(
      _db.songs,
    )..where((s) => s.id.isIn(deleted.songs.map((song) => song.id)))).go();
    await (_db.delete(_db.folders)
          ..where((f) => f.id.isIn(deleted.folders.map((folder) => folder.id))))
        .go();
    return () => _restore(deleted);
  });

  Future<void> _restore(_LibraryRows rows) => _db.batch(
    (batch) => batch
      ..insertAll(_db.folders, rows.folders)
      ..insertAll(_db.songs, rows.songs)
      ..insertAll(_db.markers, rows.markers)
      ..insertAll(_db.loops, rows.loops)
      ..insertAll(_db.chords, rows.chords),
  );

  Future<_LibraryRows> _rowsOf(LibraryItems items) async {
    final folders = await _withSubfolders(items.folderIds);
    final folderIds = folders.map((folder) => folder.id);
    final songs =
        await (_db.select(_db.songs)..where(
              (s) => s.id.isIn(items.songIds) | s.folderId.isIn(folderIds),
            ))
            .get();
    final songIds = songs.map((song) => song.id);
    return (
      folders: folders,
      songs: songs,
      markers: await (_db.select(
        _db.markers,
      )..where((m) => m.songId.isIn(songIds))).get(),
      loops: await (_db.select(
        _db.loops,
      )..where((l) => l.songId.isIn(songIds))).get(),
      chords: await (_db.select(
        _db.chords,
      )..where((c) => c.songId.isIn(songIds))).get(),
    );
  }

  Future<List<FolderRow>> _withSubfolders(Set<int> ids) async {
    final all = await _db.select(_db.folders).get();
    final parentsFirst = [...all.where((folder) => ids.contains(folder.id))];
    for (var i = 0; i < parentsFirst.length; i++) {
      parentsFirst.addAll(
        all.where((folder) => folder.parentId == parentsFirst[i].id),
      );
    }
    return parentsFirst;
  }

  @override
  Stream<List<Marker>> watchMarkers(int songId) {
    final query = _db.select(_db.markers)
      ..where((m) => m.songId.equals(songId))
      ..orderBy([
        (m) => OrderingTerm.asc(m.positionMs),
        (m) => OrderingTerm.asc(m.id),
      ]);
    return query.map(_toMarker).watch();
  }

  @override
  Future<int> saveMarker(Marker marker) => _insertOrUpdate(
    _db.markers,
    marker.id,
    MarkersCompanion(
      songId: Value(marker.songId),
      positionMs: Value(marker.position.inMilliseconds),
      name: Value(marker.name),
    ),
    (m) => m.id,
  );

  @override
  Future<void> deleteMarker(int id) => _db.transaction(() async {
    final marker = await _markerRow(id);
    if (marker == null) return;
    await _releaseLoopEdges(marker);
    await (_db.delete(_db.markers)..where((m) => m.id.equals(id))).go();
  });

  Future<MarkerRow?> _markerRow(int id) => (_db.select(
    _db.markers,
  )..where((m) => m.id.equals(id))).getSingleOrNull();

  Future<void> _releaseLoopEdges(MarkerRow marker) async {
    final lastPlace = Value(marker.positionMs);
    await (_db.update(
      _db.loops,
    )..where((l) => l.startMarkerId.equals(marker.id))).write(
      LoopsCompanion(startMs: lastPlace, startMarkerId: const Value(null)),
    );
    await (_db.update(
      _db.loops,
    )..where((l) => l.endMarkerId.equals(marker.id))).write(
      LoopsCompanion(endMs: lastPlace, endMarkerId: const Value(null)),
    );
  }

  @override
  Stream<List<LoopRegion>> watchLoops(int songId) {
    final startMarker = _db.alias(_db.markers, 'start_marker');
    final endMarker = _db.alias(_db.markers, 'end_marker');
    final query = _db.select(_db.loops).join([
      leftOuterJoin(
        startMarker,
        startMarker.id.equalsExp(_db.loops.startMarkerId),
      ),
      leftOuterJoin(endMarker, endMarker.id.equalsExp(_db.loops.endMarkerId)),
    ])..where(_db.loops.songId.equals(songId));
    return query
        .map(
          (row) => _toLoop(
            row.readTable(_db.loops),
            row.readTableOrNull(startMarker),
            row.readTableOrNull(endMarker),
          ),
        )
        .watch()
        .map((loops) => loops..sort(_byStartThenId));
  }

  static int _byStartThenId(LoopRegion a, LoopRegion b) {
    final byStart = a.start.compareTo(b.start);
    return byStart != 0 ? byStart : a.id!.compareTo(b.id!);
  }

  @override
  Future<int> saveLoop(LoopRegion loop) => _db.transaction(() async {
    final isFree = loop.startMarkerId == null && loop.endMarkerId == null;
    if (isFree && loop.start.inMilliseconds >= loop.end.inMilliseconds) {
      throw ArgumentError('A loop must start before it ends');
    }
    return _insertOrUpdate(
      _db.loops,
      loop.id,
      LoopsCompanion(
        songId: Value(loop.songId),
        startMs: Value(
          await _edgeMs(loop.songId, loop.startMarkerId, loop.start),
        ),
        endMs: Value(await _edgeMs(loop.songId, loop.endMarkerId, loop.end)),
        startMarkerId: Value(loop.startMarkerId),
        endMarkerId: Value(loop.endMarkerId),
        name: Value(loop.name),
      ),
      (l) => l.id,
    );
  });

  Future<int> _edgeMs(int songId, int? markerId, Duration freePosition) async {
    if (markerId == null) return freePosition.inMilliseconds;
    final marker = await _markerRow(markerId);
    if (marker == null || marker.songId != songId) {
      throw ArgumentError.value(markerId, 'markerId', 'Not in song $songId');
    }
    return marker.positionMs;
  }

  @override
  Future<void> deleteLoop(int id) =>
      (_db.delete(_db.loops)..where((l) => l.id.equals(id))).go();

  @override
  Stream<List<ChordEvent>> watchChords(int songId) {
    final query = _db.select(_db.chords)
      ..where((c) => c.songId.equals(songId))
      ..orderBy([
        (c) => OrderingTerm.asc(c.positionMs),
        (c) => OrderingTerm.asc(c.id),
      ]);
    return query.map(_toChord).watch();
  }

  @override
  Future<int> saveChord(ChordEvent chord) => _insertOrUpdate(
    _db.chords,
    chord.id,
    ChordsCompanion(
      songId: Value(chord.songId),
      positionMs: Value(chord.position.inMilliseconds),
      root: Value(chord.chord.root),
      quality: Value(chord.chord.quality),
    ),
    (c) => c.id,
  );

  @override
  Future<void> deleteChord(int id) =>
      (_db.delete(_db.chords)..where((c) => c.id.equals(id))).go();

  Future<int> _insertOrUpdate<T extends Table, R>(
    TableInfo<T, R> table,
    int? id,
    Insertable<R> values,
    Expression<int> Function(T) idColumn,
  ) async {
    if (id == null) return _db.into(table).insert(values);
    await (_db.update(
      table,
    )..where((t) => idColumn(t).equals(id))).write(values);
    return id;
  }

  static Song _toSong(SongRow row) => Song(
    id: row.id,
    title: row.title,
    source: switch (row.sourceKind) {
      SourceKind.audioFile => LocalSource(
        uri: row.uriOrVideoId,
        hasVideo: false,
      ),
      SourceKind.videoFile => LocalSource(
        uri: row.uriOrVideoId,
        hasVideo: true,
      ),
      SourceKind.youtube => YouTubeSource(row.uriOrVideoId),
    },
    addedAt: DateTime.fromMillisecondsSinceEpoch(row.addedAtMs),
    lastOpenedAt: switch (row.lastOpenedAtMs) {
      final ms? => DateTime.fromMillisecondsSinceEpoch(ms),
      null => null,
    },
    artist: row.artist,
    note: row.note,
    folderId: row.folderId,
    transposition: _toTransposition(row),
  );

  static Transposition? _toTransposition(SongRow row) =>
      switch ((row.writtenVersion, row.shownVersion, row.transposeSemitones)) {
        (final written?, final shown?, final semitones?) => Transposition(
          written: written,
          shown: shown,
          semitones: semitones,
        ),
        _ => null,
      };

  static Marker _toMarker(MarkerRow row) => Marker(
    id: row.id,
    songId: row.songId,
    position: Duration(milliseconds: row.positionMs),
    name: row.name,
  );

  static LoopRegion _toLoop(
    LoopRow row,
    MarkerRow? startMarker,
    MarkerRow? endMarker,
  ) {
    final start = (
      ms: startMarker?.positionMs ?? row.startMs,
      markerId: startMarker?.id,
    );
    final end = (
      ms: endMarker?.positionMs ?? row.endMs,
      markerId: endMarker?.id,
    );
    final (first, last) = start.ms <= end.ms ? (start, end) : (end, start);
    return LoopRegion(
      id: row.id,
      songId: row.songId,
      start: Duration(milliseconds: first.ms),
      end: Duration(milliseconds: last.ms),
      startMarkerId: first.markerId,
      endMarkerId: last.markerId,
      name: row.name,
    );
  }

  static ChordEvent _toChord(ChordRow row) => ChordEvent(
    id: row.id,
    songId: row.songId,
    position: Duration(milliseconds: row.positionMs),
    chord: ChordSymbol(row.root, row.quality),
  );
}
