import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../app/providers.dart';
import '../data/song_repository.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../player/youtube_url.dart';
import '../practice/practice_screen.dart';
import 'add_source_sheet.dart';
import 'song_dialogs.dart';
import 'song_tile.dart';
import 'song_title.dart';
import 'songs_provider.dart';
import 'youtube_link_dialog.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final StreamSubscription<String> _sharedText;
  bool _opening = false;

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
    super.dispose();
  }

  Future<void> _handleSharedText(String text) async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final videoId = parseYouTubeVideoId(text);
    if (videoId == null) {
      _showMessage(AppLocalizations.of(context).librarySharedInvalid);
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
      title: title.isEmpty
          ? AppLocalizations.of(context).libraryUntitled
          : title,
      source: media.source,
    );
  });

  Future<void> _addYouTube({String? sharedVideoId}) async {
    final entry = await _popups.show(
      context,
      open: (context) =>
          showYouTubeLinkDialog(context, sharedVideoId: sharedVideoId),
    );
    if (entry == null || !mounted) return;
    await _reportingFailure(
      () =>
          _addAndOpen(title: entry.title, source: YouTubeSource(entry.videoId)),
    );
  }

  Future<void> _addAndOpen({
    required String title,
    required MediaSource source,
  }) async {
    final id = await _repository.addSong(
      Song(title: title, source: source, addedAt: DateTime.now()),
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
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => PracticeScreen(song: song)),
      ),
    );
  }

  Future<void> _chooseSongAction(Song song, BuildContext button) async {
    final action = await _popups.show(
      button,
      button: song.id,
      open: showSongMenu,
    );
    if (!mounted) return;
    switch (action) {
      case SongAction.rename:
        await _rename(song);
      case SongAction.delete:
        await _delete(song);
      case null:
        return;
    }
  }

  Future<void> _rename(Song song) async {
    final title = await _popups.show(
      context,
      open: (context) =>
          showRenameSongDialog(context, currentTitle: song.title),
    );
    if (title == null || title == song.title || !mounted) return;
    await _reportingFailure(() => _repository.renameSong(song.id!, title));
  }

  Future<void> _delete(Song song) async {
    final confirmed = await _popups.show(
      context,
      open: (context) => confirmDeleteSong(context, title: song.title),
    );
    if (confirmed != true || !mounted) return;
    await _reportingFailure(() => _repository.deleteSong(song.id!));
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
    if (mounted) _showMessage(AppLocalizations.of(context).libraryActionFailed);
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final songs = ref.watch(songsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.libraryTitle)),
      body: SafeArea(
        child: switch (songs) {
          AsyncValue(value: final songs?) when songs.isEmpty => _CenteredNotice(
            icon: Icons.library_music_outlined,
            title: l10n.libraryEmptyTitle,
            body: l10n.libraryEmptyBody,
          ),
          AsyncValue(value: final songs?) => _buildList(songs),
          AsyncValue(hasError: true) => _CenteredNotice(
            icon: Icons.error_outline,
            title: l10n.libraryLoadFailed,
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
      floatingActionButton: FloatingActionButton.large(
        tooltip: l10n.libraryAdd,
        onPressed: _chooseSource,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildList(List<Song> songs) => ListView.builder(
    padding: const EdgeInsets.only(top: 8, bottom: 128),
    itemCount: songs.length,
    itemBuilder: (_, index) {
      final song = songs[index];
      return SongTile(
        key: ValueKey(song.id),
        song: song,
        onOpen: () => _open(song),
        onMenu: (button) => _chooseSongAction(song, button),
      );
    },
  );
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
