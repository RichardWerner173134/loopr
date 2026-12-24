import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/chord_naming.dart';
import 'package:loopr/domain/models.dart';

ChordSymbol chord(String label) {
  final root = RegExp('^[A-G][#b]?').stringMatch(label)!;
  final suffix = label.substring(root.length);
  return ChordSymbol(
    root,
    ChordQuality.values.firstWhere((quality) => quality.suffix == suffix),
  );
}

String shifted(String song, int semitones) {
  final chords = song.split(' ').map(chord).toList();
  final naming = ChordNaming.fitting(chords).shiftedBy(semitones);
  return [
    for (final chord in chords)
      transposed(chord, semitones, naming: naming).label,
  ].join(' ');
}

void main() {
  test('names fit the new key', () {
    expect(shifted('A E F#m D', 3), 'C G Am F');
    expect(shifted('C G Am F', -3), 'A E F#m D');
    expect(shifted('C G Am F', -4), 'Ab Eb Fm Db');
    expect(shifted('C G Am F', 4), 'E B C#m A');
    expect(shifted('C G Am F', 5), 'F C Dm Bb');
    expect(shifted('Am F C G', 2), 'Bm G D A');
  });

  test('borrowed chords keep their usual names', () {
    expect(shifted('D G C D', -2), 'C F Bb C');
    expect(shifted('A D E G', 3), 'C F G Bb');
  });

  test('no shift keeps the written name', () {
    expect(shifted('A# Db C', 0), 'A# Db C');
  });

  test('there and back gives the same tone and type', () {
    for (final root in ['C', 'C#', 'Eb', 'F#', 'Bb', 'B']) {
      for (final quality in ChordQuality.values) {
        final original = ChordSymbol(root, quality);
        final naming = ChordNaming.fitting([original]);
        for (var semitones = -5; semitones <= 6; semitones++) {
          final there = transposed(
            original,
            semitones,
            naming: naming.shiftedBy(semitones),
          );
          final back = transposed(there, -semitones, naming: naming);
          expect(pitchOf(back), pitchOf(original));
          expect(back.quality, quality);
        }
      }
    }
  });

  test('shifts stay within half an octave', () {
    expect(
      [for (var i = -7; i <= 8; i++) nearestShift(i)],
      [5, 6, -5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6, -5, -4],
    );
  });
}
