import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../library/library_screen.dart';

class LooprApp extends StatelessWidget {
  const LooprApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    themeMode: ThemeMode.dark,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: const LibraryScreen(),
  );

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.amber,
      brightness: brightness,
    ),
  );
}
