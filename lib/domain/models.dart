sealed class MediaSource {
  const MediaSource();
}

final class LocalSource extends MediaSource {
  const LocalSource({required this.uri, required this.hasVideo});
  final String uri;
  final bool hasVideo;

  @override
  bool operator ==(Object other) =>
      other is LocalSource && other.uri == uri && other.hasVideo == hasVideo;
  @override
  int get hashCode => Object.hash(uri, hasVideo);
}

final class YouTubeSource extends MediaSource {
  const YouTubeSource(this.videoId);
  final String videoId;

  @override
  bool operator ==(Object other) =>
      other is YouTubeSource && other.videoId == videoId;
  @override
  int get hashCode => videoId.hashCode;
}

enum ChordVersion {
  original,
  mine;

  ChordVersion get other => this == original ? mine : original;
}

class Transposition {
  const Transposition({
    required this.written,
    required this.shown,
    required this.semitones,
  });

  final ChordVersion written;
  final ChordVersion shown;
  final int semitones;

  int semitonesTo(ChordVersion version) => version == written ? 0 : semitones;

  Transposition copyWith({ChordVersion? shown, int? semitones}) =>
      Transposition(
        written: written,
        shown: shown ?? this.shown,
        semitones: semitones ?? this.semitones,
      );

  @override
  bool operator ==(Object other) =>
      other is Transposition &&
      other.written == written &&
      other.shown == shown &&
      other.semitones == semitones;
  @override
  int get hashCode => Object.hash(written, shown, semitones);
}

class Song {
  const Song({
    this.id,
    required this.title,
    required this.source,
    required this.addedAt,
    this.lastOpenedAt,
    this.artist,
    this.note,
    this.folderId,
    this.transposition,
  });

  final int? id;
  final String title;
  final MediaSource source;
  final DateTime addedAt;
  final DateTime? lastOpenedAt;
  final String? artist;
  final String? note;
  final int? folderId;
  final Transposition? transposition;
}

class Folder {
  const Folder({required this.id, required this.name, this.parentId});

  final int id;
  final String name;
  final int? parentId;
}

class LibraryItems {
  const LibraryItems({this.songIds = const {}, this.folderIds = const {}});

  final Set<int> songIds;
  final Set<int> folderIds;

  int get count => songIds.length + folderIds.length;
  bool get isEmpty => count == 0;

  LibraryItems toggleSong(int id) =>
      LibraryItems(songIds: _toggled(songIds, id), folderIds: folderIds);

  LibraryItems toggleFolder(int id) =>
      LibraryItems(songIds: songIds, folderIds: _toggled(folderIds, id));

  static Set<int> _toggled(Set<int> ids, int id) =>
      ids.contains(id) ? ids.difference({id}) : {...ids, id};
}

class Marker {
  const Marker({
    this.id,
    required this.songId,
    required this.position,
    this.name,
  });

  final int? id;
  final int songId;
  final Duration position;
  final String? name;

  Marker copyWith({Duration? position, String? Function()? name}) => Marker(
    id: id,
    songId: songId,
    position: position ?? this.position,
    name: name == null ? this.name : name(),
  );
}

class LoopRegion {
  const LoopRegion({
    this.id,
    required this.songId,
    required this.start,
    required this.end,
    this.startMarkerId,
    this.endMarkerId,
    this.name,
  });

  final int? id;
  final int songId;
  final Duration start;
  final Duration end;
  final int? startMarkerId;
  final int? endMarkerId;
  final String? name;

  LoopRegion copyWith({
    Duration? start,
    Duration? end,
    int? Function()? startMarkerId,
    int? Function()? endMarkerId,
    String? Function()? name,
  }) => LoopRegion(
    id: id,
    songId: songId,
    start: start ?? this.start,
    end: end ?? this.end,
    startMarkerId: startMarkerId == null ? this.startMarkerId : startMarkerId(),
    endMarkerId: endMarkerId == null ? this.endMarkerId : endMarkerId(),
    name: name == null ? this.name : name(),
  );
}

enum ChordQuality {
  major(''),
  minor('m'),
  dominant7('7'),
  major7('maj7'),
  minor7('m7'),
  sus2('sus2'),
  sus4('sus4'),
  diminished('dim'),
  augmented('aug'),
  power('5');

  const ChordQuality(this.suffix);
  final String suffix;
}

class ChordSymbol {
  const ChordSymbol(this.root, this.quality);

  final String root;
  final ChordQuality quality;

  String get label => '$root${quality.suffix}';

  @override
  bool operator ==(Object other) =>
      other is ChordSymbol && other.root == root && other.quality == quality;
  @override
  int get hashCode => Object.hash(root, quality);
}

class ChordEvent {
  const ChordEvent({
    this.id,
    required this.songId,
    required this.position,
    required this.chord,
  });

  final int? id;
  final int songId;
  final Duration position;
  final ChordSymbol chord;

  ChordEvent copyWith({Duration? position, ChordSymbol? chord}) => ChordEvent(
    id: id,
    songId: songId,
    position: position ?? this.position,
    chord: chord ?? this.chord,
  );
}
