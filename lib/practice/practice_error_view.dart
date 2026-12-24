import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../player/player_port.dart';

class PracticeErrorView extends StatelessWidget {
  const PracticeErrorView({
    super.key,
    required this.song,
    required this.error,
    required this.onRetry,
    required this.onBack,
    required this.onChooseFile,
  });

  final Song song;
  final PlayerErrorKind error;
  final VoidCallback onRetry;
  final VoidCallback onBack;
  final VoidCallback onChooseFile;

  bool get _canChooseFile =>
      song.source is LocalSource &&
      (error == PlayerErrorKind.notFound ||
          error == PlayerErrorKind.accessLost);

  bool get _canRetry => switch (error) {
    PlayerErrorKind.offline || PlayerErrorKind.unknown => true,
    PlayerErrorKind.notFound ||
    PlayerErrorKind.accessLost ||
    PlayerErrorKind.embeddingBlocked => false,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const buttonSize = Size(200, 56);
    return Scaffold(
      appBar: AppBar(title: Text(song.title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 56,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  _message(l10n),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                if (_canRetry || _canChooseFile) ...[
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: buttonSize),
                    onPressed: _canChooseFile ? onChooseFile : onRetry,
                    child: Text(
                      _canChooseFile
                          ? l10n.practiceChooseFile
                          : l10n.practiceRetry,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: buttonSize),
                    onPressed: onBack,
                    child: Text(l10n.practiceBack),
                  ),
                ] else
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: buttonSize),
                    onPressed: onBack,
                    child: Text(l10n.practiceBack),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _message(AppLocalizations l10n) => switch (error) {
    PlayerErrorKind.notFound =>
      song.source is YouTubeSource
          ? l10n.practiceErrorVideoNotFound
          : l10n.practiceErrorFileNotFound,
    PlayerErrorKind.accessLost => l10n.practiceErrorAccessLost,
    PlayerErrorKind.embeddingBlocked => l10n.practiceErrorEmbeddingBlocked,
    PlayerErrorKind.offline => l10n.practiceErrorOffline,
    PlayerErrorKind.unknown => l10n.practiceErrorUnknown,
  };
}
