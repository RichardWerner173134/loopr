import 'dart:convert';

const youTubePageOrigin = 'https://app.loopr.loopr';
const youTubeChannelName = 'LooprChannel';

String buildYouTubePage(String videoId) {
  final config = jsonEncode({'videoId': videoId, 'origin': youTubePageOrigin})
      .replaceAll('<', r'\u003c');
  return _pageTemplate.replaceFirst('__CONFIG__', config);
}

const _pageTemplate =
    '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>
html, body { margin: 0; height: 100%; background: #000; overflow: hidden; }
#player { position: absolute; width: 100%; height: 100%; border: 0; }
</style>
</head>
<body>
<div id="player"></div>
<script>
const config = __CONFIG__;
const PlayerState = { UNSTARTED: -1, ENDED: 0, PLAYING: 1, PAUSED: 2, BUFFERING: 3, CUED: 5 };
const ACTIVE_TICK_MS = 50;
const IDLE_TICKS_BETWEEN_REPORTS = 5;
let player = null;
let wantedRate = 1;
let idleTicks = 0;

function send(message) {
  $youTubeChannelName.postMessage(JSON.stringify(message));
}

function currentStatus() {
  const state = player.getPlayerState();
  const hasPosition = [PlayerState.PLAYING, PlayerState.PAUSED, PlayerState.BUFFERING].includes(state);
  return {
    type: 'status',
    state: state,
    time: hasPosition ? player.getCurrentTime() : null,
    duration: player.getDuration() || 0,
  };
}

function sendStatusTick() {
  const status = currentStatus();
  const active = status.state === PlayerState.PLAYING || status.state === PlayerState.BUFFERING;
  idleTicks = active ? 0 : idleTicks + 1;
  if (active || idleTicks % IDLE_TICKS_BETWEEN_REPORTS === 1) send(status);
}

function sendRates() {
  send({ type: 'rates', rates: player.getAvailablePlaybackRates() });
}

function restoreRate() {
  if (player.getPlaybackRate() !== wantedRate) player.setPlaybackRate(wantedRate);
}

const loopr = {
  play: () => player.playVideo(),
  pause: () => player.pauseVideo(),
  setRate: (rate) => {
    wantedRate = rate;
    player.setPlaybackRate(rate);
  },
  seek: (seconds, keepPlaying) => {
    const state = player.getPlayerState();
    const wouldStartPlaying = ![PlayerState.PLAYING, PlayerState.PAUSED, PlayerState.BUFFERING].includes(state);
    if (wouldStartPlaying && !keepPlaying) {
      player.cueVideoById({ videoId: config.videoId, startSeconds: seconds });
      return;
    }
    player.seekTo(seconds, true);
    if (!keepPlaying && state !== PlayerState.PAUSED) player.pauseVideo();
  },
};

function onYouTubeIframeAPIReady() {
  player = new YT.Player('player', {
    width: '100%',
    height: '100%',
    videoId: config.videoId,
    playerVars: {
      controls: 0, disablekb: 1, fs: 0, iv_load_policy: 3, playsinline: 1, rel: 0,
      origin: config.origin,
    },
    events: {
      onReady: () => {
        send({
          type: 'ready',
          duration: player.getDuration() || 0,
          rates: player.getAvailablePlaybackRates(),
        });
        setInterval(sendStatusTick, ACTIVE_TICK_MS);
      },
      onStateChange: (event) => {
        if (event.data === PlayerState.PLAYING) {
          restoreRate();
          sendRates();
        }
        send(currentStatus());
      },
      onError: (event) => send({ type: 'error', code: event.data }),
    },
  });
}
</script>
<script src="https://www.youtube.com/iframe_api" onerror="send({ type: 'offline' })"></script>
</body>
</html>
''';
