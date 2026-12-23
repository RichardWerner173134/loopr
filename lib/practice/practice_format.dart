import 'package:intl/intl.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';

String formatTime(AppLocalizations l10n, Duration time) => l10n.practiceTime(
  time.inMinutes,
  NumberFormat('00', l10n.localeName).format(time.inSeconds % 60),
);

String formatPreciseTime(AppLocalizations l10n, Duration time) =>
    _formatFraction(l10n, time, pattern: '00.00', unitsPerSecond: 100);

String _formatTenths(AppLocalizations l10n, Duration time) =>
    _formatFraction(l10n, time, pattern: '00.0', unitsPerSecond: 10);

String _formatFraction(
  AppLocalizations l10n,
  Duration time, {
  required String pattern,
  required int unitsPerSecond,
}) {
  final units = time.inMilliseconds % 60000 * unitsPerSecond ~/ 1000;
  return l10n.practiceTime(
    time.inMinutes,
    NumberFormat(pattern, l10n.localeName).format(units / unitsPerSecond),
  );
}

String markerTitle(
  AppLocalizations l10n,
  Marker marker,
  List<Marker> sortedMarkers,
) => marker.name ?? '${_numberOf(marker, sortedMarkers)}';

int _numberOf(Marker marker, List<Marker> sortedMarkers) =>
    sortedMarkers.indexWhere((other) => other.id == marker.id) + 1;

String markerLabel(
  AppLocalizations l10n,
  Marker marker,
  List<Marker> sortedMarkers,
) =>
    marker.name ??
    l10n.practiceMarkerNumbered(
      _numberOf(marker, sortedMarkers),
      formatTime(l10n, marker.position),
    );

const _tenthsBelow = Duration(seconds: 2);

String loopRange(AppLocalizations l10n, LoopRegion loop) {
  final format = loop.end - loop.start < _tenthsBelow
      ? _formatTenths
      : formatTime;
  return l10n.practiceLoopRange(
    format(l10n, loop.start),
    format(l10n, loop.end),
  );
}

String loopLabel(AppLocalizations l10n, LoopRegion loop) =>
    loop.name ?? loopRange(l10n, loop);

String formatSpeed(AppLocalizations l10n, double speed) => l10n
    .practiceSpeedValue(NumberFormat('0.##', l10n.localeName).format(speed));
