import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';

enum SongAction { rename, delete }

Future<SongAction?> showSongMenu(BuildContext button) {
  final l10n = AppLocalizations.of(button);
  final box = button.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(button).overlay!.context.findRenderObject()! as RenderBox;
  final area = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  return showMenu(
    context: button,
    position: RelativeRect.fromRect(area, Offset.zero & overlay.size),
    items: [
      PopupMenuItem(
        value: SongAction.rename,
        height: 56,
        child: Text(l10n.commonRename),
      ),
      PopupMenuItem(
        value: SongAction.delete,
        height: 56,
        child: Text(l10n.commonDelete),
      ),
    ],
  );
}

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onOpen,
    required this.onMenu,
  });

  final Song song;
  final VoidCallback onOpen;
  final ValueChanged<BuildContext> onMenu;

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
        child: Builder(
          builder: (context) => IconButton(
            tooltip: l10n.librarySongMenu(song.title),
            onPressed: () => onMenu(context),
            icon: const Icon(Icons.more_vert),
          ),
        ),
      ),
      onTap: onOpen,
    );
  }
}
