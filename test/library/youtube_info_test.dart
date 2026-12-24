import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/library/youtube_info.dart';

void main() {
  test('reads title and channel from the YouTube answer', () {
    expect(
      parseYouTubeInfo('{"title":" Blues ","author_name":"Rick","width":200}'),
      (title: 'Blues', channel: 'Rick'),
    );
    expect(parseYouTubeInfo('{"title":"","author_name":"Rick"}'), isNull);
    expect(parseYouTubeInfo('[]'), isNull);
  });

  test('suggests the artist from the title or the channel', () {
    for (final (title, channel, artist) in [
      ('Oasis - Wonderwall', 'x', 'Oasis'),
      ('Simon & Garfunkel – The Boxer', 'x', 'Simon & Garfunkel'),
      ('a-ha - Take On Me', 'x', 'a-ha'),
      ('Wonderwall', 'Oasis - Topic', 'Oasis'),
      ('Wonderwall', 'OasisVEVO', 'Oasis'),
      ('Wonderwall', '', null),
    ]) {
      expect(suggestArtist((title: title, channel: channel)), artist);
    }
  });
}
