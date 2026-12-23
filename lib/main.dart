import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/loopr_app.dart';
import 'app/providers.dart';
import 'data/drift_song_repository.dart';
import 'player/create_player.dart';
import 'player/platform_media_import.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [
        songRepositoryProvider.overrideWith((ref) {
          final repository = DriftSongRepository.open();
          ref.onDispose(repository.close);
          return repository;
        }),
        playerFactoryProvider.overrideWithValue(createPlayer),
        mediaImportProvider.overrideWithValue(PlatformMediaImport()),
      ],
      child: const LooprApp(),
    ),
  );
}
