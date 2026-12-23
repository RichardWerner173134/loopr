import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/models.dart';
import 'database.dart';
import 'song_repository.dart';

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
    final query = _db.select(_db.songs)
      ..orderBy([
        (s) => OrderingTerm.desc(coalesce([s.lastOpenedAtMs, s.addedAtMs])),
        (s) => OrderingTerm.desc(s.id),
      ]);
    return query.map(_toSong).watch();
  }

  @override
  Future<int> addSong(Song song) {
    final (kind, uriOrVideoId) = switch (song.source) {
      LocalSource(:final uri, hasVideo: true) => (SourceKind.videoFile, uri),
      LocalSource(:final uri) => (SourceKind.audioFile, uri),
      YouTubeSource(:final videoId) => (SourceKind.youtube, videoId),
    };
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.songs,
      )..where((s) => s.uriOrVideoId.equals(uriOrVideoId))).getSingleOrNull();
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
            ),
          );
    });
  }

  @override
  Future<void> renameSong(int id, String title) =>
      _updateSong(id, SongsCompanion(title: Value(title)));

  @override
  Future<void> markOpened(int id) => _updateSong(
    id,
    SongsCompanion(lastOpenedAtMs: Value(_now().millisecondsSinceEpoch)),
  );

  Future<void> _updateSong(int id, SongsCompanion changes) =>
      (_db.update(_db.songs)..where((s) => s.id.equals(id))).write(changes);

  @override
  Future<void> deleteSong(int id) =>
      (_db.delete(_db.songs)..where((s) => s.id.equals(id))).go();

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
  Future<void> deleteMarker(int id) =>
      (_db.delete(_db.markers)..where((m) => m.id.equals(id))).go();

  @override
  Stream<List<LoopRegion>> watchLoops(int songId) {
    final query = _db.select(_db.loops)
      ..where((l) => l.songId.equals(songId))
      ..orderBy([
        (l) => OrderingTerm.asc(l.startMs),
        (l) => OrderingTerm.asc(l.id),
      ]);
    return query.map(_toLoop).watch();
  }

  @override
  Future<int> saveLoop(LoopRegion loop) => _insertOrUpdate(
    _db.loops,
    loop.id,
    LoopsCompanion(
      songId: Value(loop.songId),
      startMs: Value(loop.start.inMilliseconds),
      endMs: Value(loop.end.inMilliseconds),
      name: Value(loop.name),
    ),
    (l) => l.id,
  );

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
  );

  static Marker _toMarker(MarkerRow row) => Marker(
    id: row.id,
    songId: row.songId,
    position: Duration(milliseconds: row.positionMs),
    name: row.name,
  );

  static LoopRegion _toLoop(LoopRow row) => LoopRegion(
    id: row.id,
    songId: row.songId,
    start: Duration(milliseconds: row.startMs),
    end: Duration(milliseconds: row.endMs),
    name: row.name,
  );

  static ChordEvent _toChord(ChordRow row) => ChordEvent(
    id: row.id,
    songId: row.songId,
    position: Duration(milliseconds: row.positionMs),
    chord: ChordSymbol(row.root, row.quality),
  );
}
