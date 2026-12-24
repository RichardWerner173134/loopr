import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../practice/bar_colors.dart';
import 'library_menu.dart';

class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.onLongPress,
    this.onMenu,
    this.isSelected = false,
    this.path,
    this.searchWords = const [],
  });

  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final ValueChanged<BuildContext>? onMenu;
  final bool isSelected;
  final String? path;
  final List<String> searchWords;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: isSelected,
      child: Material(
        color: isSelected ? colors.opened : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(
                children: [
                  _SourceIcon(source: song.source, isSelected: isSelected),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _highlighted(
                          song.title,
                          text.titleMedium!.copyWith(
                            fontSize: 18,
                            color: colors.text,
                          ),
                          colors.accent,
                          maxLines: 2,
                        ),
                        if (song.artist case final artist?)
                          _highlighted(
                            artist,
                            text.bodyLarge!.copyWith(
                              color: searchWords.isEmpty
                                  ? colors.artist
                                  : colors.mutedText,
                            ),
                            colors.accent,
                          ),
                        if (path case final path?) _SongPath(path: path),
                      ],
                    ),
                  ),
                  if (song.note case final note?) _NoteBadge(note: note),
                  if (onMenu case final onMenu?)
                    ItemMenuButton(name: song.title, onMenu: onMenu),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _highlighted(
    String content,
    TextStyle style,
    Color accent, {
    int maxLines = 1,
  }) => Text.rich(
    TextSpan(
      children: [
        for (final (part, isMatch) in splitByMatches(content, searchWords))
          TextSpan(
            text: part,
            style: isMatch
                ? TextStyle(color: accent, fontWeight: FontWeight.w600)
                : null,
          ),
      ],
    ),
    style: style,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
  );
}

List<(String, bool)> splitByMatches(String content, List<String> words) {
  if (words.isEmpty) return [(content, false)];
  final parts = <(String, bool)>[];
  content.splitMapJoin(
    RegExp(words.map(RegExp.escape).join('|'), caseSensitive: false),
    onMatch: (match) {
      parts.add((match[0]!, true));
      return '';
    },
    onNonMatch: (rest) {
      if (rest.isNotEmpty) parts.add((rest, false));
      return '';
    },
  );
  return parts;
}

class _SourceIcon extends StatelessWidget {
  const _SourceIcon({required this.source, required this.isSelected});

  final MediaSource source;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = BarColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (icon, label) = switch (source) {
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
    return CircleAvatar(
      radius: 22,
      backgroundColor: isSelected ? colors.accent : scheme.secondaryContainer,
      foregroundColor: isSelected
          ? colors.textOnActive
          : scheme.onSecondaryContainer,
      child: Icon(isSelected ? Icons.check : icon, semanticLabel: label),
    );
  }
}

class _SongPath extends StatelessWidget {
  const _SongPath({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final color = BarColors.of(context).mutedText;
    return Row(
      children: [
        Icon(Icons.folder, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            path,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _NoteBadge extends StatelessWidget {
  const _NoteBadge({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.28,
      ),
      decoration: BoxDecoration(
        color: colors.tile,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        note,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}
