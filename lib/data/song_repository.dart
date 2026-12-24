import '../domain/models.dart';
import 'library_file.dart';

typedef Undo = Future<void> Function();
typedef ImportResult = ({int added, int skipped, Undo undo});

abstract interface class SongRepository {
  Stream<List<Song>> watchSongs();
  Stream<List<Folder>> watchFolders();

  Future<int> addSong(Song song);
  Future<void> editSong(
    int id, {
    required String title,
    String? artist,
    String? note,
  });
  Future<void> changeSource(int id, MediaSource source);
  Future<void> markOpened(int id);
  Future<void> saveTransposition(int songId, Transposition transposition);

  Future<int> createFolder(String name, {int? parentId});
  Future<void> renameFolder(int id, String name);

  Future<Undo> moveItems(LibraryItems items, {required int? toFolderId});
  Future<Undo> copyItems(
    LibraryItems items, {
    required int? toFolderId,
    required String Function(String name) nameBesideOriginal,
  });
  Future<Undo> deleteItems(LibraryItems items);

  Future<LibraryFile> exportLibrary();
  Future<ImportResult> importLibrary(LibraryFile file);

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
