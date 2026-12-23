import 'package:intl/intl.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';

String formatTime(AppLocalizations l10n, Duration time) => l10n.practiceTime(
  time.inMinutes,
  NumberFormat('00', l10n.localeName).format(time.inSeconds % 60),
);

String formatPreciseTime(AppLocalizations l10n, Duration time) {
  final hundredths = time.inMilliseconds % 60000 ~/ 10;
  return l10n.practiceTime(
    time.inMinutes,
    NumberFormat('00.00', l10n.localeName).format(hundredths / 100),
  );
}

String markerLabel(AppLocalizations l10n, Marker marker) =>
    marker.name ?? formatTime(l10n, marker.position);

String loopRange(AppLocalizations l10n, LoopRegion loop) =>
    l10n.practiceLoopRange(
      formatTime(l10n, loop.start),
      formatTime(l10n, loop.end),
    );

String loopLabel(AppLocalizations l10n, LoopRegion loop) =>
    loop.name ?? loopRange(l10n, loop);
