import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/models.dart';
import 'library_tree.dart';

final songsProvider = StreamProvider<List<Song>>(
  (ref) => ref.watch(songRepositoryProvider).watchSongs(),
);

final foldersProvider = StreamProvider<List<Folder>>(
  (ref) => ref.watch(songRepositoryProvider).watchFolders(),
);

final libraryProvider = Provider<AsyncValue<LibraryTree>>((ref) {
  final songs = ref.watch(songsProvider);
  final folders = ref.watch(foldersProvider);
  return switch ((songs, folders)) {
    (AsyncValue(value: final songs?), AsyncValue(value: final folders?)) =>
      AsyncData(LibraryTree(folders: folders, songs: songs)),
    (AsyncError(:final error, :final stackTrace), _) ||
    (
      _,
      AsyncError(:final error, :final stackTrace),
    ) => AsyncError(error, stackTrace),
    _ => const AsyncLoading(),
  };
});
