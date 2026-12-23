import '../l10n/app_localizations.dart';
import 'timeline_geometry.dart';

String formatPreciseTime(AppLocalizations l10n, Duration time, int digits) {
  final fraction = time.inMilliseconds
      .remainder(1000)
      .toString()
      .padLeft(3, '0')
      .substring(0, digits);
  return l10n.timelineTimePrecise(formatTime(time), fraction);
}
