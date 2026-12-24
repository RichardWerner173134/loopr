import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../player/media_file_access.dart';

abstract interface class LibraryFiles {
  Future<bool> save(String name, String text);
  Future<String?> open();
}

class PlatformLibraryFiles implements LibraryFiles {
  const PlatformLibraryFiles();

  @override
  Future<bool> save(String name, String text) async =>
      await mediaChannel.invokeMethod<bool>('saveText', {
        'name': name,
        'text': text,
      }) ??
      false;

  @override
  Future<String?> open() => mediaChannel.invokeMethod<String>('openText');
}

final libraryFilesProvider = Provider<LibraryFiles>(
  (ref) => const PlatformLibraryFiles(),
);
