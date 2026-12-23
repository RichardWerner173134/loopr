import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/song_repository.dart';
import '../player/player_port.dart';

final songRepositoryProvider = Provider<SongRepository>(
  (ref) => throw UnimplementedError('override songRepositoryProvider'),
);

final playerFactoryProvider = Provider<PlayerFactory>(
  (ref) => throw UnimplementedError('override playerFactoryProvider'),
);

final mediaImportProvider = Provider<MediaImport>(
  (ref) => throw UnimplementedError('override mediaImportProvider'),
);
