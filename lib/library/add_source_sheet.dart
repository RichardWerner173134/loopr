import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../l10n/app_localizations.dart';

enum AddSource { file, youTube, folder }

Future<AddSource?> showAddSourceSheet(BuildContext context) =>
    showModalBottomSheet<AddSource>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _AddSourceSheet(),
    );

class _AddSourceSheet extends StatelessWidget {
  const _AddSourceSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SourceOption(
              source: AddSource.file,
              icon: Icons.audio_file_outlined,
              title: l10n.libraryAddFile,
              hint: l10n.libraryAddFileHint,
            ),
            _SourceOption(
              source: AddSource.youTube,
              icon: Icons.link,
              title: l10n.libraryAddYouTube,
              hint: l10n.libraryAddYouTubeHint,
            ),
            _SourceOption(
              source: AddSource.folder,
              icon: Icons.create_new_folder_outlined,
              title: l10n.libraryNewFolder,
              hint: l10n.libraryNewFolderHint,
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.source,
    required this.icon,
    required this.title,
    required this.hint,
  });

  final AddSource source;
  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 80,
    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
    leading: Icon(icon, size: 32),
    title: Text(title),
    subtitle: Text(hint),
    onTap: () => closePopup(context, source),
  );
}
