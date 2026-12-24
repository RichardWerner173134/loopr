import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef YouTubeInfo = ({String title, String channel});
typedef YouTubeLookup = Future<YouTubeInfo?> Function(String videoId);

final youTubeLookupProvider = Provider<YouTubeLookup>((_) => lookUpYouTube);

Future<YouTubeInfo?> lookUpYouTube(String videoId) async {
  final client = HttpClient();
  try {
    return await _requestInfo(
      client,
      videoId,
    ).timeout(const Duration(seconds: 6));
  } on Exception {
    return null;
  } finally {
    client.close(force: true);
  }
}

Future<YouTubeInfo?> _requestInfo(HttpClient client, String videoId) async {
  final request = await client.getUrl(
    Uri.https('www.youtube.com', '/oembed', {
      'format': 'json',
      'url': 'https://www.youtube.com/watch?v=$videoId',
    }),
  );
  final response = await request.close();
  if (response.statusCode != HttpStatus.ok) return null;
  return parseYouTubeInfo(await response.transform(utf8.decoder).join());
}

YouTubeInfo? parseYouTubeInfo(String json) => switch (jsonDecode(json)) {
  {'title': final String title, 'author_name': final String channel}
      when title.trim().isNotEmpty =>
    (title: title.trim(), channel: channel.trim()),
  _ => null,
};

final _artistBeforeTitle = RegExp(r'^(.+?)\s+[-–—]\s+\S');
final _channelSuffix = RegExp(r'(\s+-\s+Topic|\s*VEVO)$');

String? suggestArtist(YouTubeInfo info) {
  final artist =
      _artistBeforeTitle.firstMatch(info.title)?.group(1) ??
      info.channel.replaceFirst(_channelSuffix, '');
  return artist.trim().isEmpty ? null : artist.trim();
}
