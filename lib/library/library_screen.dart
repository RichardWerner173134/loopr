import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../app/providers.dart';
import '../app/toast.dart';
import '../data/library_file.dart';
import '../data/song_repository.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../player/youtube_url.dart';
import '../practice/bar_colors.dart';
import '../practice/practice_screen.dart';
import 'add_source_sheet.dart';
import 'destination_sheet.dart';
import 'folder_grid.dart';
import 'library_dialogs.dart';
import 'library_files.dart';
import 'library_header.dart';
import 'library_menu.dart';
import 'library_tree.dart';
import 'selection_bar.dart';
import 'song_form.dart';
import 'song_tile.dart';
import 'song_title.dart';
import 'songs_provider.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final StreamSubscription<String> _sharedText;
  final _query = TextEditingController();
  final _toasts = ToastController();
  final _searchFocus = FocusNode();
  bool _opening = false;
  int? _folderId;
  LibraryItems? _selection;

  LibraryTree get _tree =>
      ref.read(libraryProvider).value ??
      LibraryTree(folders: const [], songs: const []);

  int? get _currentFolderId => _tree.folder(_folderId)?.id;

  bool get _isSearching => searchWords(_query.text).isNotEmpty;

  PopupHost get _popups => ref.read(popupHostProvider);
  SongRepository get _repository => ref.read(songRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _sharedText = ref
        .read(mediaImportProvider)
        .sharedText
        .listen(_handleSharedText, onError: (_) => _showActionFailed());
  }

  @override
  void dispose() {
    _sharedText.cancel();
    _query.dispose();
    _toasts.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSharedText(String text) async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final videoId = parseYouTubeVideoId(text);
    if (videoId == null) {
      _toasts.show(Toast(AppLocalizations.of(context).librarySharedInvalid));
      return;
    }
    await _popups.waitForTypedInput(
      hint: AppLocalizations.of(context).librarySharedWaiting,
    );
    if (!mounted) return;
    _popups.close();
    _returnToLibrary();
    await _addYouTube(sharedVideoId: videoId);
  }

  void _returnToLibrary() {
    final libraryRoute = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == libraryRoute);
  }

  Future<void> _chooseSource() async {
    final source = await _popups.show(
      context,
      button: LibraryScreen,
      open: showAddSourceSheet,
    );
    if (!mounted) return;
    switch (source) {
      case AddSource.file:
        await _addFile();
      case AddSource.youTube:
        await _addYouTube();
      case AddSource.folder:
        await _reportingFailure(
          () => _createFolder(parentId: _currentFolderId),
        );
      case null:
        return;
    }
  }

  Future<void> _addFile() => _reportingFailure(() async {
    final media = await _popups.showSystemDialog(
      ref.read(mediaImportProvider).pickFile,
    );
    if (media == null || !mounted) return;
    final title = titleFromFileName(media.displayName);
    await _addAndOpen(
      details: (
        title: title.isEmpty
            ? AppLocalizations.of(context).libraryUntitled
            : title,
        artist: null,
        note: null,
      ),
      source: media.source,
      folderId: _currentFolderId,
    );
  });

  Future<void> _addYouTube({String? sharedVideoId}) async {
    final entry = await _popups.show(
      context,
      open: (context) => showYouTubeForm(
        context,
        tree: _tree,
        folderId: _currentFolderId,
        sharedVideoId: sharedVideoId,
      ),
    );
    if (entry == null || !mounted) return;
    await _reportingFailure(
      () => _addAndOpen(
        details: entry.details,
        source: YouTubeSource(entry.videoId),
        folderId: entry.folderId,
      ),
    );
  }

  Future<void> _addAndOpen({
    required SongDetails details,
    required MediaSource source,
    required int? folderId,
  }) async {
    final id = await _repository.addSong(
      Song(
        title: details.title,
        artist: details.artist,
        note: details.note,
        source: source,
        folderId: folderId,
        addedAt: DateTime.now(),
      ),
    );
    final songs = await _repository.watchSongs().first;
    await _markOpenedAndPush(songs.firstWhere((song) => song.id == id));
  }

  Future<void> _open(Song song) =>
      _reportingFailure(() => _markOpenedAndPush(song));

  bool get _canOpenSong =>
      !_popups.isOpen && (ModalRoute.of(context)?.isCurrent ?? false);

  Future<void> _markOpenedAndPush(Song song) async {
    if (!mounted || _opening || !_canOpenSong) return;
    _opening = true;
    try {
      await _repository.markOpened(song.id!);
    } finally {
      _opening = false;
    }
    if (!mounted || !_canOpenSong) return;
    _searchFocus.unfocus();
    _toasts.hide();
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => PracticeScreen(song: song)),
      ),
    );
  }

  Future<int?> _createFolder({required int? parentId}) async {
    final name = await _popups.show(
      context,
      open: (context) => showFolderNameDialog(
        context,
        heading: AppLocalizations.of(context).libraryNewFolder,
      ),
    );
    if (name == null || !mounted) return null;
    return _repository.createFolder(name, parentId: parentId);
  }

  Future<void> _openLibraryMenu(BuildContext button) async {
    final action = await _popups.show(
      button,
      button: LibraryAction,
      open: (button) => showLibraryMenu(button, canExport: !_tree.isEmpty),
    );
    if (!mounted) return;
    switch (action) {
      case LibraryAction.importSongs:
        await _reportingFailure(_importSongs);
      case LibraryAction.exportSongs:
        await _reportingFailure(_exportSongs);
      case null:
        return;
    }
  }

  Future<void> _exportSongs() async {
    final l10n = AppLocalizations.of(context);
    final library = await _repository.exportLibrary();
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final saved = await _popups.showSystemDialog(
      () => ref
          .read(libraryFilesProvider)
          .save('loopr-$day.json', library.encode()),
    );
    if ((saved ?? false) && mounted) {
      _toasts.show(Toast(l10n.libraryExported(library.songs.length)));
    }
  }

  Future<void> _importSongs() async {
    final l10n = AppLocalizations.of(context);
    final text = await _popups.showSystemDialog(
      ref.read(libraryFilesProvider).open,
    );
    if (text == null || !mounted) return;
    final LibraryFile file;
    try {
      file = LibraryFile.decode(text);
    } on FormatException {
      _toasts.show(Toast(l10n.libraryImportUnreadable));
      return;
    }
    final result = await _repository.importLibrary(file);
    if (!mounted) return;
    final message = result.skipped == 0
        ? l10n.libraryImported(result.added)
        : l10n.libraryImportedSome(result.added, result.skipped);
    _toasts.show(
      result.added == 0
          ? Toast(message)
          : Toast(
              message,
              actionLabel: l10n.practiceUndo,
              onAction: () => _reportingFailure(result.undo),
            ),
    );
  }

  Future<void> _openSongMenu(Song song, BuildContext button) async {
    final action = await _popups.show(
      button,
      button: ('song', song.id),
      open: (button) => showItemMenu(
        button,
        editLabel: AppLocalizations.of(button).libraryEdit,
      ),
    );
    if (action != null && mounted) {
      await _perform(action, LibraryItems(songIds: {song.id!}));
    }
  }

  Future<void> _openFolderMenu(Folder folder, BuildContext button) async {
    final action = await _popups.show(
      button,
      button: ('folder', folder.id),
      open: (button) => showItemMenu(
        button,
        editLabel: AppLocalizations.of(button).commonRename,
      ),
    );
    if (action != null && mounted) {
      await _perform(action, LibraryItems(folderIds: {folder.id}));
    }
  }

  Future<void> _perform(ItemAction action, LibraryItems items) =>
      _reportingFailure(
        () => switch (action) {
          ItemAction.edit => _edit(items),
          ItemAction.move => _transfer(items, copy: false),
          ItemAction.copy => _transfer(items, copy: true),
          ItemAction.delete => _delete(items),
        },
      );

  Future<void> _edit(LibraryItems items) => items.songIds.isEmpty
      ? _renameFolder(_tree.folder(items.folderIds.single)!)
      : _editSong(_songsOf(items).single);

  Future<void> _renameFolder(Folder folder) async {
    final name = await _popups.show(
      context,
      open: (context) => showFolderNameDialog(
        context,
        heading: AppLocalizations.of(context).libraryRenameFolderTitle,
        currentName: folder.name,
      ),
    );
    if (name == null || !mounted) return;
    await _repository.renameFolder(folder.id, name);
    _endSelection();
  }

  Future<void> _editSong(Song song) async {
    final details = await _popups.show(
      context,
      open: (context) => showEditSongForm(context, song),
    );
    if (details == null || !mounted) return;
    await _repository.editSong(
      song.id!,
      title: details.title,
      artist: details.artist,
      note: details.note,
    );
    _endSelection();
  }

  Future<void> _transfer(LibraryItems items, {required bool copy}) async {
    final destination = await _popups.show(
      context,
      open: (context) => showDestinationSheet(
        context,
        tree: _tree,
        items: items,
        itemNames: _namesOf(items).join(', '),
        copy: copy,
      ),
    );
    if (destination == null || !mounted) return;
    var folderId = destination.folderId;
    if (destination.inNewFolder) {
      folderId = await _createFolder(parentId: folderId);
      if (folderId == null || !mounted) return;
    }
    final l10n = AppLocalizations.of(context);
    final undo = destination.copy
        ? await _repository.copyItems(
            items,
            toFolderId: folderId,
            nameBesideOriginal: l10n.libraryCopyName,
          )
        : await _repository.moveItems(items, toFolderId: folderId);
    final folders = await _repository.watchFolders().first;
    final folderName =
        folders.where((folder) => folder.id == folderId).firstOrNull?.name ??
        l10n.libraryTitle;
    _finish(
      destination.copy
          ? l10n.libraryCopied(folderName)
          : l10n.libraryMoved(folderName),
      undo,
    );
  }

  Future<void> _delete(LibraryItems items) async {
    final l10n = AppLocalizations.of(context);
    final name = _namesOf(items).first;
    final (heading, body) = switch (items) {
      LibraryItems(count: > 1) => (
        l10n.libraryDeleteManyTitle(items.count),
        l10n.libraryDeleteManyBody,
      ),
      LibraryItems(songIds: Set(isNotEmpty: true)) => (
        l10n.libraryDeleteTitle,
        l10n.libraryDeleteBody(name),
      ),
      _ => (
        l10n.libraryDeleteFolderTitle,
        l10n.libraryDeleteFolderBody(
          name,
          _tree.songCount(items.folderIds.single),
        ),
      ),
    };
    final confirmed = await _popups.show(
      context,
      open: (context) => confirmDelete(context, heading: heading, body: body),
    );
    if (confirmed != true || !mounted) return;
    _finish(l10n.libraryDeleted, await _repository.deleteItems(items));
  }

  List<Song> _songsOf(LibraryItems items) => [
    ..._tree.songs.where((song) => items.songIds.contains(song.id)),
  ];

  List<String> _namesOf(LibraryItems items) => [
    for (final id in items.folderIds) ?_tree.folder(id)?.name,
    for (final song in _songsOf(items)) song.title,
  ];

  void _finish(String message, Undo undo) {
    if (!mounted) return;
    _endSelection();
    _toasts.show(
      Toast(
        message,
        actionLabel: AppLocalizations.of(context).libraryUndo,
        onAction: () => _reportingFailure(undo),
      ),
      keepLonger: MediaQuery.accessibleNavigationOf(context),
    );
  }

  void _select(LibraryItems items) =>
      setState(() => _selection = items.isEmpty ? null : items);

  void _endSelection() {
    if (mounted) setState(() => _selection = null);
  }

  void _startSelection() {
    _searchFocus.unfocus();
    setState(() => _selection = const LibraryItems());
  }

  void _toggle(LibraryItems Function(LibraryItems) change) {
    _searchFocus.unfocus();
    _select(change(_selection ?? const LibraryItems()));
  }

  void _endSearch() => setState(() {
    _query.clear();
    _searchFocus.unfocus();
  });

  void _goBack() {
    if (_selection != null) {
      _endSelection();
    } else if (_isSearching) {
      _endSearch();
    } else {
      setState(() => _folderId = _tree.folder(_currentFolderId)?.parentId);
    }
  }

  Future<void> _reportingFailure(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'loopr library',
        ),
      );
      _showActionFailed();
    }
  }

  void _showActionFailed() {
    if (!mounted) return;
    _toasts.show(Toast(AppLocalizations.of(context).libraryActionFailed));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final selection = _selection;
    final hasAddButton = selection == null && !_isSearching;
    return PopScope(
      canPop: selection == null && !_isSearching && _currentFolderId == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        body: ToastArea(
          toasts: _toasts,
          bottomInset: hasAddButton ? 72 : 0,
          child: SafeArea(
            child: switch (library) {
              AsyncValue(value: final tree?) => _buildLibrary(tree),
              AsyncValue(hasError: true) => _CenteredNotice(
                icon: Icons.error_outline,
                title: l10n.libraryLoadFailed,
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ),
        bottomNavigationBar: selection == null
            ? null
            : SelectionBar(
                count: selection.count,
                editLabel: selection.songIds.isEmpty
                    ? l10n.commonRename
                    : l10n.libraryEdit,
                onAction: (action) => _perform(action, selection),
              ),
        floatingActionButton: !hasAddButton
            ? null
            : FloatingActionButton(
                tooltip: l10n.libraryAdd,
                backgroundColor: BarColors.of(context).accent,
                foregroundColor: BarColors.of(context).textOnActive,
                onPressed: _chooseSource,
                child: const Icon(Icons.add),
              ),
      ),
    );
  }

  Widget _buildLibrary(LibraryTree tree) {
    final selection = _selection;
    return Column(
      children: [
        if (selection != null)
          SelectionHeader(count: selection.count, onClose: _endSelection)
        else if (!tree.isEmpty)
          LibrarySearchField(
            controller: _query,
            focusNode: _searchFocus,
            onChanged: () => setState(() {}),
            onClose: _endSearch,
          ),
        Expanded(
          child: _isSearching && selection == null
              ? _buildSearchResults(tree)
              : _buildFolder(tree),
        ),
      ],
    );
  }

  Widget _buildSearchResults(LibraryTree tree) {
    final l10n = AppLocalizations.of(context);
    final results = tree.search(_query.text);
    final words = searchWords(_query.text);
    return ListView.builder(
      key: const ValueKey('search'),
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: results.length + 1,
      itemBuilder: (_, index) {
        if (index == 0) {
          return LibrarySection(label: l10n.librarySearchCount(results.length));
        }
        final song = results[index - 1];
        final path = [
          for (final folder in tree.pathTo(song.folderId)) folder.name,
        ];
        return SongTile(
          key: ValueKey(song.id),
          song: song,
          searchWords: words,
          path: !tree.hasFolders
              ? null
              : path.isEmpty
              ? l10n.libraryTitle
              : path.join(' › '),
          onTap: () => _open(song),
          onMenu: (button) => _openSongMenu(song, button),
        );
      },
    );
  }

  Widget _buildFolder(LibraryTree tree) {
    final l10n = AppLocalizations.of(context);
    final selection = _selection;
    final folder = tree.folder(_folderId);
    final folders = tree.foldersIn(folder?.id);
    final songs = tree.songsIn(folder?.id);
    return CustomScrollView(
      key: ValueKey(('folder', folder?.id)),
      slivers: [
        SliverToBoxAdapter(
          child: FolderHeader(
            name: folder?.name ?? l10n.libraryTitle,
            parentName: folder == null
                ? null
                : tree.folder(folder.parentId)?.name ?? l10n.libraryTitle,
            onBack: folder == null || selection != null ? null : _goBack,
            onNewFolder: tree.hasFolders && selection == null
                ? () => _reportingFailure(
                    () => _createFolder(parentId: folder?.id),
                  )
                : null,
            menu: folder == null && selection == null
                ? LibraryMenuButton(onMenu: _openLibraryMenu)
                : null,
          ),
        ),
        if (folders.isEmpty && songs.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _CenteredNotice(
              icon: folder == null
                  ? Icons.library_music_outlined
                  : Icons.folder_open,
              title: folder == null
                  ? l10n.libraryEmptyTitle
                  : l10n.libraryFolderEmpty,
              body: folder == null
                  ? l10n.libraryEmptyBody
                  : l10n.libraryFolderEmptyBody,
            ),
          ),
        SliverToBoxAdapter(
          child: FolderGrid(
            tree: tree,
            folders: folders,
            selectedIds: selection?.folderIds ?? const {},
            onTap: (tapped) => selection == null
                ? setState(() => _folderId = tapped.id)
                : _toggle((items) => items.toggleFolder(tapped.id)),
            onLongPress: (pressed) =>
                _toggle((items) => items.toggleFolder(pressed.id)),
            onMenu: selection == null ? _openFolderMenu : null,
          ),
        ),
        if (tree.hasFolders && songs.isNotEmpty)
          SliverToBoxAdapter(
            child: LibrarySection(
              label: l10n.librarySongCount(songs.length),
              onSelect: selection == null ? _startSelection : null,
            ),
          ),
        SliverList.builder(
          itemCount: songs.length,
          itemBuilder: (_, index) {
            final song = songs[index];
            void toggle() => _toggle((items) => items.toggleSong(song.id!));
            return SongTile(
              key: ValueKey(song.id),
              song: song,
              isSelected: selection?.songIds.contains(song.id) ?? false,
              onTap: selection == null ? () => _open(song) : toggle,
              onLongPress: toggle,
              onMenu: selection == null
                  ? (button) => _openSongMenu(song, button)
                  : null,
            );
          },
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 88)),
      ],
    );
  }
}

class _CenteredNotice extends StatelessWidget {
  const _CenteredNotice({required this.icon, required this.title, this.body});

  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 128),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 80, color: theme.colorScheme.primary),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            if (body case final body?) ...[
              const SizedBox(height: 8),
              Text(
                body,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
