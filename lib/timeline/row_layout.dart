import 'dart:math' as math;
import 'dart:ui';

import 'timeline_geometry.dart';

class RowLayout {
  RowLayout(TimelineViewport viewport)
    : height = viewport.height,
      emphasis = viewport.emphasis,
      _width = viewport.width,
      _isDense = viewport.isDense,
      _focusHeight = viewport.focusHeight,
      _spaciousness =
          ((viewport.focusHeight - minFocusHeight) /
                  (maxFocusHeight - minFocusHeight))
              .clamp(0.0, 1.0);

  static const minFocusHeight = 96.0;
  static const maxFocusHeight = 152.0;
  static const lineThickness = 2.0;
  static const railThickness = 5.0;
  static const _slimLineY = 27.0;
  static const _endOfStartTime = 44.0;

  final double height;
  final double emphasis;
  final double _width;
  final bool _isDense;
  final double _focusHeight;
  final double _spaciousness;

  double get largeOpacity => (2 * emphasis - 1).clamp(0.0, 1.0);

  double _morph(double slim, double large) =>
      lerpDouble(slim, large, emphasis)!;
  double _fit(double tight, double spacious) =>
      lerpDouble(tight, spacious, _spaciousness)!;

  double get _largeLineY => _focusHeight - _fit(36, 54);
  double get lineY => _morph(_slimLineY, _largeLineY);
  double get lineTop => lineY - lineThickness / 2;
  double get lineBottom => lineY + lineThickness / 2;
  double get railTop => lineY - railThickness / 2;

  double get startTimeBaseline => lineY + 5;
  double get startTimeFontSize => _morph(13, 15);

  double get chordBaseline => lineY - _morph(9, 20);
  double get chordTickHeight => _morph(5, 10);
  double get chordFontSize => _morph(17, _isDense ? 25 : _fit(22, 30));
  double get soundingFontSize => _morph(17, _isDense ? 27 : _fit(24, 36));
  double get soundingTop => lineY - _morph(26, _fit(36, 68));
  double get soundingBottom => lineY - 4;

  double get playheadTop => lineY - _morph(21, _fit(44, 77));
  double get playheadBottom => lineY + _morph(9, 4);
  double get currentTimeBaseline => playheadTop - 6;

  double get handleDiameter => _morph(26, 28);
  double get markerLabelBaseline => lineBottom + 17;
  double get handleLabelBaseline => lineBottom + handleDiameter / 2 + 5;

  double get signTouchTop => math.min(lineY - 6, height - minTouchTarget);
  double get chordTouchTop =>
      math.max(0, math.min(soundingTop, lineY - minTouchTarget));
  double get chordTouchBottom =>
      math.max(lineTop, chordTouchTop + minTouchTarget);

  Rect markerSymbol(double x, Size size) =>
      Rect.fromLTWH(x - size.width / 2, lineBottom, size.width, size.height);

  Rect handleSymbol(double edgeX, {required bool isStart}) {
    final reachesLeft = isStart
        ? edgeX - handleDiameter >= _endOfStartTime
        : edgeX + handleDiameter > _width;
    return Rect.fromLTWH(
      reachesLeft ? edgeX - handleDiameter : edgeX,
      lineTop,
      handleDiameter,
      handleDiameter,
    );
  }
}
