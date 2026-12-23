import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/library/song_title.dart';

void main() {
  test('removes only a real file extension', () {
    expect(titleFromFileName('My.Song.mp3'), 'My.Song');
    expect(titleFromFileName('Sonate 1. Satz'), 'Sonate 1. Satz');
    expect(titleFromFileName('Riff'), 'Riff');
    expect(titleFromFileName('.mp3'), '');
  });
}
