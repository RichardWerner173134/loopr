import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/player/youtube_url.dart';

void main() {
  const id = 'dQw4w9WgXcQ';
  for (final text in [
    'https://www.youtube.com/watch?v=$id',
    'http://youtube.com/watch?v=$id',
    'https://www.youtube.com/watch?list=PL1&v=$id&t=42s',
    'https://m.youtube.com/watch?v=$id#t=1',
    'https://music.youtube.com/watch?v=$id&si=abc',
    'https://youtu.be/$id',
    'https://youtu.be/$id?si=AbC_123&t=10',
    'https://www.youtube.com/shorts/$id?feature=share',
    'https://www.youtube.com/embed/$id',
    'https://www.youtube-nocookie.com/embed/$id',
    'https://www.youtube.com/live/$id?si=x',
    'youtu.be/$id',
    'HTTPS://WWW.YouTube.com/watch?v=$id',
    'Schau mal: https://youtu.be/$id?si=x\nToller Song',
    'Song (https://youtu.be/$id).',
    'https://www.youtube.com/@channel https://youtu.be/$id',
  ]) {
    test('finds id in "$text"', () => expect(parseYouTubeVideoId(text), id));
  }

  for (final text in [
    '',
    'kein Link',
    id,
    'https://youtu.be/short',
    'https://youtu.be/${id}toolong',
    'https://www.youtube.com/playlist?list=PL123',
    'https://www.youtube.com/watch',
    'https://notyoutube.com/watch?v=$id',
    'https://youtube.com.evil.example/watch?v=$id',
    'https://evil.example/youtube.com/watch?v=$id',
    'https://evil.youtube.com@evil.example/watch?v=$id',
    'https://vimeo.com/123',
    'https://www.youtube.com/watch?v=%ZZ',
    "https://youtu.be/';alert(1)//",
  ]) {
    test('rejects "$text"', () => expect(parseYouTubeVideoId(text), isNull));
  }
}
