import 'dart:async';

import 'package:flutter/foundation.dart';

import 'player_port.dart';
import 'screen_wake.dart';

double snapSpeed(double requested, List<double> available) {
  var nearest = available.first;
  for (final speed in available) {
    if ((speed - requested).abs() < (nearest - requested).abs()) {
      nearest = speed;
    }
  }
  return nearest;
}

Duration clampPosition(Duration position, Duration duration) {
  if (position < Duration.zero) return Duration.zero;
  if (duration > Duration.zero && position > duration) return duration;
  return position;
}

abstract class PlayerCore implements PlayerPort {
  PlayerCore({
    List<double> initialSpeeds = const [1.0],
    Duration Function()? clock,
    ScreenWake? screenWake,
  }) : _state = ValueNotifier(PlayerSnapshot(availableSpeeds: initialSpeeds)),
       _now = clock ?? _monotonicClock(),
       _screenWake = screenWake ?? ScreenWake.device {
    _state.addListener(_updateScreenWake);
  }

  static const _seekSettleLimit = Duration(seconds: 3);
  static const _commandGrace = Duration(milliseconds: 500);
  static const _earlySeekTolerance = Duration(milliseconds: 150);
  static const _lateSeekTolerance = Duration(milliseconds: 100);
  static const _endTolerance = Duration(milliseconds: 200);

  final ValueNotifier<PlayerSnapshot> _state;
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final Duration Function() _now;
  final ScreenWake _screenWake;

  bool _loadCalled = false;
  bool _ready = false;
  bool _disposed = false;
  bool _wantsToPlay = false;
  double _requestedSpeed = 1.0;
  double _sentSpeed = 1.0;
  Future<void>? _speedDelivery;
  Duration? _queuedSeek;
  Duration? _seekTarget;
  Duration _seekStartedAt = Duration.zero;
  Duration _lastCommandAt = Duration.zero;

  static Duration Function() _monotonicClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  Future<void> open();
  Future<void> performPlay();
  Future<void> performPause();
  Future<void> performSeek(Duration position, {required bool keepPlaying});
  Future<void> performSetSpeed(double speed);
  Future<void> release();

  @override
  ValueListenable<PlayerSnapshot> get state => _state;

  @override
  ValueListenable<Duration> get position => _position;

  bool get isReady => _ready;

  bool get isDisposed => _disposed;

  bool get wantsToPlay => _wantsToPlay;

  bool get _acceptsCommands =>
      !_disposed && _state.value.status != PlayerStatus.error;

  @override
  Future<void> load() async {
    if (_loadCalled || _disposed) return;
    _loadCalled = true;
    try {
      await open();
    } catch (error) {
      debugPrint('Player failed to open: $error');
      fail(PlayerErrorKind.unknown);
    }
  }

  @override
  Future<void> play() async {
    if (!_acceptsCommands) return;
    final restart = _state.value.status == PlayerStatus.ended;
    _wantsToPlay = true;
    _lastCommandAt = _now();
    if (!_ready) return;
    if (_seekTarget != null) _seekStartedAt = _now();
    if (restart) await _seekNow(Duration.zero);
    await _guard(performPlay);
  }

  @override
  Future<void> pause() async {
    if (!_acceptsCommands) return;
    _wantsToPlay = false;
    _lastCommandAt = _now();
    if (_ready) await _guard(performPause);
  }

  @override
  Future<void> seek(Duration position) async {
    if (!_acceptsCommands) return;
    if (_ready) {
      await _seekNow(position);
    } else {
      _queuedSeek = position;
      _position.value = clampPosition(position, _state.value.duration);
    }
  }

  @override
  Future<void> setSpeed(double speed) async {
    if (!_acceptsCommands || !speed.isFinite) return;
    _requestedSpeed = speed;
    if (_ready) await _applyRequestedSpeed();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _screenWake.release(this);
    await _guard(release);
    _state.dispose();
    _position.dispose();
  }

  Future<void> markReady({
    required Duration duration,
    List<double>? speeds,
  }) async {
    if (!_acceptsCommands || _ready) return;
    _ready = true;
    _update(status: PlayerStatus.ready, duration: duration, speeds: speeds);
    await _applyRequestedSpeed();
    final queuedSeek = _queuedSeek;
    _queuedSeek = null;
    if (queuedSeek != null && !_disposed) await _seekNow(queuedSeek);
    if (_wantsToPlay && _acceptsCommands) {
      _lastCommandAt = _now();
      await _guard(performPlay);
    }
  }

  void reportDuration(Duration duration) {
    if (_acceptsCommands && _ready && duration > Duration.zero) {
      _update(duration: duration);
    }
  }

  void reportAvailableSpeeds(List<double> speeds) {
    if (!_acceptsCommands || !_ready || speeds.isEmpty) return;
    if (listEquals(speeds, _state.value.availableSpeeds)) return;
    _update(speeds: speeds);
    unawaited(_applyRequestedSpeed());
  }

  void reportPosition(Duration reported) {
    if (!_acceptsCommands || !_ready) return;
    if (_isStaleDuringSeek(reported)) return;
    _seekTarget = null;
    _position.value = clampPosition(reported, _state.value.duration);
  }

  void reportPlaying() {
    if (!_acceptsCommands || !_ready) return;
    if (!_wantsToPlay && _isWithinCommandGrace) return;
    _wantsToPlay = true;
    _update(status: PlayerStatus.playing);
  }

  void reportPaused() {
    if (!_acceptsCommands || !_ready) return;
    if (_wantsToPlay && _isWithinCommandGrace) return;
    _wantsToPlay = false;
    if (_state.value.status != PlayerStatus.ready) {
      _update(status: PlayerStatus.paused);
    }
  }

  void reportBuffering() {
    if (_acceptsCommands && _ready && _wantsToPlay) {
      _update(status: PlayerStatus.buffering);
    }
  }

  void reportEnded() {
    if (!_acceptsCommands || !_ready || _isEndStaleDuringSeek) return;
    if (_state.value.status == PlayerStatus.ended) return;
    _wantsToPlay = false;
    _seekTarget = null;
    if (_state.value.duration > Duration.zero) {
      _position.value = _state.value.duration;
    }
    _update(status: PlayerStatus.ended);
  }

  void fail(PlayerErrorKind kind) {
    if (!_acceptsCommands) return;
    _wantsToPlay = false;
    _queuedSeek = null;
    _seekTarget = null;
    final current = _state.value;
    _state.value = PlayerSnapshot(
      status: PlayerStatus.error,
      duration: current.duration,
      speed: current.speed,
      availableSpeeds: current.availableSpeeds,
      error: kind,
    );
  }

  Future<void> _seekNow(Duration requested) async {
    final target = clampPosition(requested, _state.value.duration);
    _seekTarget = target;
    _seekStartedAt = _now();
    _lastCommandAt = _seekStartedAt;
    _position.value = target;
    if (_state.value.status == PlayerStatus.ended) {
      _update(status: PlayerStatus.paused);
    }
    await _guard(() => performSeek(target, keepPlaying: _wantsToPlay));
  }

  Future<void> _applyRequestedSpeed() async {
    final speed = snapSpeed(_requestedSpeed, _state.value.availableSpeeds);
    _update(speed: speed);
    if (speed == _sentSpeed) return;
    await (_speedDelivery ??= _deliverLatestSpeed());
  }

  Future<void> _deliverLatestSpeed() async {
    while (_acceptsCommands && _sentSpeed != _state.value.speed) {
      final speed = _state.value.speed;
      _sentSpeed = speed;
      await _guard(() => performSetSpeed(speed));
    }
    _speedDelivery = null;
  }

  void _updateScreenWake() {
    switch (_state.value.status) {
      case PlayerStatus.playing || PlayerStatus.buffering:
        _screenWake.hold(this);
      default:
        _screenWake.release(this);
    }
  }

  bool get _isWithinCommandGrace => _now() - _lastCommandAt < _commandGrace;

  Duration get _playedSinceSeek =>
      (_now() - _seekStartedAt) * _state.value.speed;

  bool _isStaleDuringSeek(Duration reported) {
    final target = _seekTarget;
    if (target == null || _now() - _seekStartedAt >= _seekSettleLimit) {
      return false;
    }
    return reported < target - _earlySeekTolerance ||
        reported > target + _playedSinceSeek + _lateSeekTolerance;
  }

  bool get _isEndStaleDuringSeek {
    final target = _seekTarget;
    if (target == null || _now() - _seekStartedAt >= _seekSettleLimit) {
      return false;
    }
    return target + _playedSinceSeek + _endTolerance < _state.value.duration;
  }

  Future<void> _guard(Future<void> Function() command) async {
    try {
      await command();
    } catch (error) {
      debugPrint('Player command failed: $error');
    }
  }

  void _update({
    PlayerStatus? status,
    Duration? duration,
    double? speed,
    List<double>? speeds,
  }) {
    final current = _state.value;
    final next = PlayerSnapshot(
      status: status ?? current.status,
      duration: duration ?? current.duration,
      speed: speed ?? current.speed,
      availableSpeeds: speeds ?? current.availableSpeeds,
    );
    if (next.status == current.status &&
        next.duration == current.duration &&
        next.speed == current.speed &&
        identical(next.availableSpeeds, current.availableSpeeds)) {
      return;
    }
    _state.value = next;
  }
}
