import '../domain/models.dart';

abstract interface class SongRepository {
  Stream<List<Song>> watchSongs();

  Future<int> addSong(Song song);
  Future<void> renameSong(int id, String title);
  Future<void> markOpened(int id);

  Future<void> deleteSong(int id);

  Stream<List<Marker>> watchMarkers(int songId);
  Future<int> saveMarker(Marker marker);
  Future<void> deleteMarker(int id);

  Stream<List<LoopRegion>> watchLoops(int songId);
  Future<int> saveLoop(LoopRegion loop);
  Future<void> deleteLoop(int id);

  Stream<List<ChordEvent>> watchChords(int songId);
  Future<int> saveChord(ChordEvent chord);
  Future<void> deleteChord(int id);
}
