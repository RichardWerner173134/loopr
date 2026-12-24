import 'models.dart';

const _octave = 12;
const _sharpNames = [
  ...['C', 'C#', 'D', 'D#', 'E', 'F'],
  ...['F#', 'G', 'G#', 'A', 'A#', 'B'],
];
const _flatNames = [
  ...['C', 'Db', 'D', 'Eb', 'E', 'F'],
  ...['Gb', 'G', 'Ab', 'A', 'Bb', 'B'],
];
const _flatMajorKeys = {1, 3, 5, 8, 10};

int pitchOf(ChordSymbol chord) {
  final sharp = _sharpNames.indexOf(chord.root);
  return sharp >= 0 ? sharp : _flatNames.indexOf(chord.root);
}

int nearestShift(int semitones) => (semitones + 5) % _octave - 5;

class ChordNaming {
  const ChordNaming._(this._majorKey);

  factory ChordNaming.fitting(List<ChordSymbol> chords) {
    var bestKey = 0;
    var bestScore = -1;
    for (var key = 0; key < _octave; key++) {
      final score = _scoreOf(key, chords);
      if (score > bestScore) (bestKey, bestScore) = (key, score);
    }
    return ChordNaming._(bestKey);
  }

  final int _majorKey;

  static int _scoreOf(int key, List<ChordSymbol> chords) {
    var score = 0;
    for (final (index, chord) in chords.indexed) {
      final step = (pitchOf(chord) - key) % _octave;
      final belongs = switch (chord.quality) {
        ChordQuality.minor ||
        ChordQuality.minor7 => const {2, 4, 9}.contains(step),
        ChordQuality.diminished => step == 11,
        ChordQuality.dominant7 => step == 7,
        ChordQuality.major7 => const {0, 5}.contains(step),
        _ => const {0, 5, 7}.contains(step),
      };
      final isTonic = belongs && const {0, 9}.contains(step);
      if (belongs) score += 4;
      if (index == 0 && isTonic) score += 2;
    }
    return score;
  }

  ChordNaming shiftedBy(int semitones) =>
      ChordNaming._((_majorKey + semitones) % _octave);

  ChordSymbol nameOf(int pitch, ChordQuality quality) {
    final step = (pitch - _majorKey) % _octave;
    final names =
        _flatMajorKeys.contains(_majorKey) || _isLowered(step, quality)
        ? _flatNames
        : _sharpNames;
    return ChordSymbol(names[pitch % _octave], quality);
  }

  static bool _isLowered(int step, ChordQuality quality) => switch (quality) {
    ChordQuality.diminished => step == 10,
    ChordQuality.minor || ChordQuality.minor7 => const {3, 10}.contains(step),
    _ => const {1, 3, 8, 10}.contains(step),
  };
}

ChordSymbol transposed(
  ChordSymbol chord,
  int semitones, {
  required ChordNaming naming,
}) => semitones % _octave == 0
    ? chord
    : naming.nameOf(pitchOf(chord) + semitones, chord.quality);
