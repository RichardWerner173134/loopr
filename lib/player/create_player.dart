import '../domain/models.dart';
import 'local_player.dart';
import 'player_port.dart';
import 'youtube_player.dart';

PlayerPort createPlayer(MediaSource source) => switch (source) {
  LocalSource() => LocalPlayer(source),
  YouTubeSource() => YouTubePlayer(source),
};
