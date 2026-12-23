class PositionExtrapolator {
  static const _maxExtrapolation = Duration(milliseconds: 400);

  final Stopwatch _sinceReport = Stopwatch();
  Duration? _reported;

  void report(Duration position) {
    _reported = position;
    _sinceReport
      ..reset()
      ..start();
  }

  void forget() => _reported = null;

  Duration? estimate(double speed, {Duration? elapsed}) {
    final reported = _reported;
    if (reported == null) return null;
    var age = elapsed ?? _sinceReport.elapsed;
    if (age > _maxExtrapolation) age = _maxExtrapolation;
    return reported + age * speed;
  }
}
