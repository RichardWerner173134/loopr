final _videoId = RegExp(r'^[A-Za-z0-9_-]{11}$');
final _link = RegExp(
  r'(?:https?://)?(?:[a-z0-9-]+\.)*(?:youtube\.com|youtube-nocookie\.com|youtu\.be)/[^\s<>"]*',
  caseSensitive: false,
);

const _youTubeHosts = {
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'music.youtube.com',
  'youtube-nocookie.com',
  'www.youtube-nocookie.com',
};
const _pathPrefixes = {'shorts', 'embed', 'live', 'v'};

bool isValidYouTubeVideoId(String id) => _videoId.hasMatch(id);

String? parseYouTubeVideoId(String text) {
  for (final match in _link.allMatches(text)) {
    if (match.start > 0 &&
        RegExp(r'[\w.@/-]').hasMatch(text[match.start - 1])) {
      continue;
    }
    var link = match[0]!;
    if (!link.toLowerCase().startsWith('http')) link = 'https://$link';
    final uri = Uri.tryParse(link);
    if (uri == null) continue;
    final id = _idFrom(uri);
    if (id != null) return id;
  }
  return null;
}

String? _idFrom(Uri uri) {
  final host = uri.host.toLowerCase();
  final List<String> segments;
  String? candidate;
  try {
    segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (host == 'youtu.be' || host == 'www.youtu.be') {
      candidate = segments.firstOrNull;
    } else if (_youTubeHosts.contains(host)) {
      if (segments.firstOrNull == 'watch') {
        candidate = uri.queryParameters['v'];
      } else if (segments.length >= 2 && _pathPrefixes.contains(segments[0])) {
        candidate = segments[1];
      }
    }
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
  if (candidate == null) return null;
  candidate = candidate.replaceFirst(RegExp(r'''[).,;:!?\]'*]+$'''), '');
  return isValidYouTubeVideoId(candidate) ? candidate : null;
}
