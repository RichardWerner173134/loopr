import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/models.dart';

final songsProvider = StreamProvider<List<Song>>(
  (ref) => ref.watch(songRepositoryProvider).watchSongs(),
);
