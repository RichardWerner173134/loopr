import 'dart:async';

class PendingSeek {
  PendingSeek({
    required this.origin,
    required this.target,
    required this.resumeAfterwards,
  }) : landed = origin == target;

  static const _forwardTolerance = Duration(milliseconds: 250);
  static const _maxBackwardJitter = Duration(milliseconds: 50);

  final Duration origin;
  final Duration target;
  bool resumeAfterwards;
  bool songEndedMeanwhile = false;
  bool completed = false;
  bool landed;
  Timer? timeout;

  bool get settled => completed && landed;

  void observe(Duration position) {
    landed = landed || _hasLeftOrigin(position);
  }

  bool _hasLeftOrigin(Duration position) {
    if (target > origin) return position >= target - _forwardTolerance;
    final halfWay = (origin - target) ~/ 2;
    final jitter = halfWay < _maxBackwardJitter ? halfWay : _maxBackwardJitter;
    return position < origin - jitter;
  }

  void cancel() => timeout?.cancel();
}
