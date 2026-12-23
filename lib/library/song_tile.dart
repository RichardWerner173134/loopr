import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';

enum _SongAction { rename, delete }

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  final Song song;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final (icon, sourceLabel) = switch (song.source) {
      LocalSource(hasVideo: true) => (
        Icons.movie_outlined,
        l10n.librarySourceVideo,
      ),
      LocalSource() => (Icons.music_note, l10n.librarySourceAudio),
      YouTubeSource() => (
        Icons.smart_display_outlined,
        l10n.librarySourceYouTube,
      ),
    };
    return ListTile(
      minTileHeight: 80,
      contentPadding: const EdgeInsets.only(left: 16, right: 8),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: colors.secondaryContainer,
        foregroundColor: colors.onSecondaryContainer,
        child: Icon(icon),
      ),
      title: Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(sourceLabel),
      trailing: SizedBox.square(
        dimension: 56,
        child: PopupMenuButton<_SongAction>(
          tooltip: l10n.librarySongMenu(song.title),
          icon: const Icon(Icons.more_vert),
          onSelected: (action) => switch (action) {
            _SongAction.rename => onRename(),
            _SongAction.delete => onDelete(),
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _SongAction.rename,
              height: 56,
              child: Text(l10n.commonRename),
            ),
            PopupMenuItem(
              value: _SongAction.delete,
              height: 56,
              child: Text(l10n.commonDelete),
            ),
          ],
        ),
      ),
      onTap: onOpen,
    );
  }
}
