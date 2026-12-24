import '../domain/models.dart';

class LibraryTree {
  LibraryTree({required Iterable<Folder> folders, required this.songs})
    : _folders = {for (final folder in folders) folder.id: folder};

  final Map<int, Folder> _folders;
  final List<Song> songs;

  bool get hasFolders => _folders.isNotEmpty;
  bool get isEmpty => songs.isEmpty && !hasFolders;

  Folder? folder(int? id) => _folders[id];

  List<Folder> foldersIn(int? parentId) =>
      [..._folders.values.where((folder) => folder.parentId == parentId)]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<Song> songsIn(int? folderId) => [
    ...songs.where((song) => folder(song.folderId)?.id == folderId),
  ];

  List<Folder> pathTo(int? folderId) => switch (folder(folderId)) {
    null => const [],
    final folder => [...pathTo(folder.parentId), folder],
  };

  Set<int> withSubfolders(Set<int> folderIds) => {
    for (final id in folderIds) ...{
      id,
      ...withSubfolders({for (final child in foldersIn(id)) child.id}),
    },
  };

  int songCount(int folderId) {
    final folderIds = withSubfolders({folderId});
    return songs.where((song) => folderIds.contains(song.folderId)).length;
  }

  int? commonFolderOf(LibraryItems items) => items.songIds.isNotEmpty
      ? songs.firstWhere((song) => items.songIds.contains(song.id)).folderId
      : folder(items.folderIds.first)?.parentId;

  Song? withSource(MediaSource source) =>
      songs.where((song) => song.source == source).firstOrNull;

  List<Song> search(String query) {
    final words = searchWords(query);
    return [
      ...songs.where((song) {
        final text = '${song.title} ${song.artist ?? ''}'.toLowerCase();
        return words.every(text.contains);
      }),
    ];
  }
}

List<String> searchWords(String query) => [
  ...query.toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty),
];
