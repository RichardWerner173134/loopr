import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../practice_parts.dart';

class PracticeLayout {
  const PracticeLayout({
    required this.nameOf,
    required this.icon,
    required this.portrait,
    required this.landscape,
  });

  final String Function(AppLocalizations l10n) nameOf;
  final IconData icon;
  final Widget Function(PracticeParts parts, Size screen) portrait;
  final Widget Function(PracticeParts parts, Size screen) landscape;
}
