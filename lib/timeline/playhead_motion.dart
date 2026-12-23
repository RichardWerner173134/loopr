import 'dart:math' as math;

class PlayheadMotion {
  static const _maxSilence = Duration(milliseconds: 200);
  static const _backwardJump = Duration(milliseconds: 120);
  static const _forwardJump = Duration(milliseconds: 300);
  static const _speedWindow = Duration(milliseconds: 600);
  static const _minSpeedWindow = Duration(milliseconds: 200);
  static const _correctionMicroseconds = 120000.0;
  static const _settledMicroseconds = 1000.0;
  static const _minSpeed = 0.1;
  static const _maxSpeed = 4.0;

  final List<({double at, double position})> _samples = [];
  double _speed = 1;
  double _shown = 0;
  double _reported = 0;
  double _reportedAt = 0;
  double _now = 0;
  bool _isSettled = true;

  double get speed => _speed;
  bool get isSettled => _isSettled;

  void restartAt(Duration position) {
    _samples.clear();
    _shown = position.inMicroseconds.toDouble();
    _reported = _shown;
    _reportedAt = 0;
    _now = 0;
    _isSettled = false;
  }

  Duration advance(
    Duration now, {
    Duration? reported,
    required bool isPlaying,
  }) {
    final previous = _now;
    _now = now.inMicroseconds.toDouble();
    final elapsed = _now - previous;
    if (reported != null) _observe(reported.inMicroseconds.toDouble());
    final isMoving = isPlaying && !_isSilent;
    if (isMoving) _shown += _speed * elapsed;
    final target = isMoving ? _expected : _reported;
    _shown +=
        (target - _shown) * (1 - math.exp(-elapsed / _correctionMicroseconds));
    _isSettled = !isMoving && (target - _shown).abs() < _settledMicroseconds;
    if (_isSettled) _shown = target;
    return Duration(microseconds: _shown.round());
  }

  bool get _isSilent => _now - _reportedAt > _maxSilence.inMicroseconds;

  double get _expected =>
      _isSilent ? _reported : _reported + _speed * (_now - _reportedAt);

  void _observe(double position) {
    final deviation = position - _expected;
    final isJump =
        deviation < -_backwardJump.inMicroseconds ||
        deviation > _forwardJump.inMicroseconds;
    if (isJump) {
      _samples.clear();
      _shown = position;
    }
    _reported = position;
    _reportedAt = _now;
    _measureSpeed(position);
  }

  void _measureSpeed(double position) {
    _samples
      ..add((at: _now, position: position))
      ..removeWhere((sample) => _now - sample.at > _speedWindow.inMicroseconds);
    final first = _samples.first;
    final span = _now - first.at;
    if (span < _minSpeedWindow.inMicroseconds) return;
    _speed = ((position - first.position) / span)
        .clamp(_minSpeed, _maxSpeed)
        .toDouble();
  }
}
