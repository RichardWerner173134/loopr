import 'dart:convert';

import '../domain/models.dart';

class PracticeSong {
  const PracticeSong({
    required this.song,
    this.folderPath = const [],
    this.markers = const [],
    this.loops = const [],
    this.chords = const [],
  });

  final Song song;
  final List<String> folderPath;
  final List<Marker> markers;
  final List<LoopRegion> loops;
  final List<ChordEvent> chords;
}

class LibraryFile {
  const LibraryFile({required this.songs, this.folderPaths = const []});

  static const _format = 'loopr';
  static const _version = 1;

  final List<PracticeSong> songs;
  final List<List<String>> folderPaths;

  String encode() => const JsonEncoder.withIndent(' ').convert({
    'format': _format,
    'version': _version,
    'folders': folderPaths,
    'songs': [for (final song in songs) _encodeSong(song)],
  });

  factory LibraryFile.decode(String text) {
    try {
      final json = jsonDecode(text) as Map<String, Object?>;
      if (json['format'] != _format || (json['version']! as int) > _version) {
        throw const FormatException('Not a readable library file');
      }
      return LibraryFile(
        folderPaths: [
          for (final path in _listIn(json, 'folders'))
            (path as List).cast<String>().toList(),
        ],
        songs: [
          for (final song in _listIn(json, 'songs'))
            _decodeSong(song as Map<String, Object?>),
        ],
      );
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Damaged library file: $error');
    }
  }

  static List<Object?> _listIn(Map<String, Object?> json, String key) =>
      json[key] as List<Object?>? ?? const [];

  static Map<String, Object?> _encodeSong(PracticeSong entry) {
    final song = entry.song;
    final markerIndexes = {
      for (final (index, marker) in entry.markers.indexed) marker.id: index,
    };
    return {
      'title': song.title,
      'artist': ?song.artist,
      'note': ?song.note,
      if (entry.folderPath.isNotEmpty) 'folder': entry.folderPath,
      ...switch (song.source) {
        YouTubeSource(:final videoId) => {'youtube': videoId},
        LocalSource(:final uri, :final hasVideo) => {
          'file': uri,
          'hasVideo': hasVideo,
        },
      },
      if (song.transposition case final transposition?)
        'transposition': {
          'written': transposition.written.name,
          'shown': transposition.shown.name,
          'semitones': transposition.semitones,
        },
      'markers': [
        for (final marker in entry.markers)
          {'at': marker.position.inMilliseconds, 'name': ?marker.name},
      ],
      'loops': [
        for (final loop in entry.loops)
          {
            'from': loop.start.inMilliseconds,
            'to': loop.end.inMilliseconds,
            'fromMarker': ?markerIndexes[loop.startMarkerId],
            'toMarker': ?markerIndexes[loop.endMarkerId],
            'name': ?loop.name,
          },
      ],
      'chords': [
        for (final chord in entry.chords)
          {
            'at': chord.position.inMilliseconds,
            'root': chord.chord.root,
            'quality': chord.chord.quality.name,
          },
      ],
    };
  }

  static PracticeSong _decodeSong(Map<String, Object?> json) {
    Duration time(Object? value) {
      final milliseconds = value! as int;
      if (milliseconds < 0) throw const FormatException('Negative time');
      return Duration(milliseconds: milliseconds);
    }

    Iterable<Map<String, Object?>> entries(String key) =>
        _listIn(json, key).cast<Map<String, Object?>>();

    final markers = [
      for (final (index, marker) in entries('markers').indexed)
        Marker(
          id: index,
          songId: 0,
          position: time(marker['at']),
          name: marker['name'] as String?,
        ),
    ];
    int? markerAt(Object? index) =>
        index == null ? null : markers[index as int].id;

    final transposition = json['transposition'] as Map<String, Object?>?;
    return PracticeSong(
      folderPath: _listIn(json, 'folder').cast<String>().toList(),
      song: Song(
        title: json['title']! as String,
        artist: json['artist'] as String?,
        note: json['note'] as String?,
        source: switch (json['youtube']) {
          final String videoId => YouTubeSource(videoId),
          _ => LocalSource(
            uri: json['file']! as String,
            hasVideo: json['hasVideo']! as bool,
          ),
        },
        addedAt: DateTime.now(),
        transposition: transposition == null
            ? null
            : Transposition(
                written: ChordVersion.values.byName(
                  transposition['written']! as String,
                ),
                shown: ChordVersion.values.byName(
                  transposition['shown']! as String,
                ),
                semitones: transposition['semitones']! as int,
              ),
      ),
      markers: markers,
      loops: [
        for (final loop in entries('loops'))
          LoopRegion(
            songId: 0,
            start: time(loop['from']),
            end: time(loop['to']),
            startMarkerId: markerAt(loop['fromMarker']),
            endMarkerId: markerAt(loop['toMarker']),
            name: loop['name'] as String?,
          ),
      ],
      chords: [
        for (final chord in entries('chords'))
          ChordEvent(
            songId: 0,
            position: time(chord['at']),
            chord: ChordSymbol(
              _knownRoot(chord['root']! as String),
              ChordQuality.values.byName(chord['quality']! as String),
            ),
          ),
      ],
    );
  }

  static String _knownRoot(String root) =>
      RegExp(r'^([A-G]|[CDFGA]#|[DEGAB]b)$').hasMatch(root)
      ? root
      : throw FormatException('Unknown root $root');
}
