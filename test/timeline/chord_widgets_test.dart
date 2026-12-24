import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/timeline/chord_widgets.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget child) => MaterialApp(
  theme: ThemeData.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

ChordEvent event(int seconds, String root, ChordQuality quality) => ChordEvent(
  songId: 1,
  position: Duration(seconds: seconds),
  chord: ChordSymbol(root, quality),
);

void main() {
  group('display', () {
    testWidgets('shows current and next, rebuilds on change only', (t) async {
      final position = ValueNotifier(Duration.zero);
      await t.pumpWidget(
        app(
          ChordDisplay(
            position: position,
            chords: [
              event(4, 'G', ChordQuality.dominant7),
              event(2, 'A', ChordQuality.minor),
            ],
          ),
        ),
      );
      expect(find.text('–'), findsOneWidget);
      expect(find.text('Am'), findsOneWidget);

      position.value = const Duration(seconds: 2);
      await t.pump();
      expect(find.text('Am'), findsOneWidget);
      expect(find.text('G7'), findsOneWidget);
      position.value = const Duration(seconds: 3);
      expect(t.binding.hasScheduledFrame, isFalse);

      position.value = const Duration(seconds: 9);
      await t.pump();
      expect(find.text('G7'), findsOneWidget);
      expect(find.text('Danach'), findsNothing);
    });

    testWidgets('is calm without chords', (t) async {
      await t.pumpWidget(
        app(
          ChordDisplay(
            chords: const [],
            position: ValueNotifier(Duration.zero),
          ),
        ),
      );
      expect(find.text('Noch keine Akkorde'), findsOneWidget);
    });
  });

  group('picker', () {
    late Future<ChordSymbol?> result;

    Future<void> open(
      WidgetTester t, {
      ChordSymbol? initial,
      Size size = const Size(320, 640),
      double navigationBar = 0,
    }) async {
      t.view
        ..physicalSize = size
        ..padding = FakeViewPadding(bottom: navigationBar)
        ..viewPadding = FakeViewPadding(bottom: navigationBar)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  result = showChordPicker(context, initial: initial),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    String preview(WidgetTester t) =>
        t.widget<Text>(find.byKey(const ValueKey('chordPreview'))).data!;

    testWidgets('previews live and returns the choice', (t) async {
      await open(t);
      expect(preview(t), 'C');
      for (final key in ['F', '#', 'm7']) {
        await t.tap(find.text(key));
        await t.pump();
      }
      expect(preview(t), 'F#m7');
      await t.tap(find.text('G'));
      await t.pump();
      await t.tap(find.text('b'));
      await t.pump();
      expect(preview(t), 'Gbm7');
      await t.tap(find.text('Übernehmen'));
      await t.pumpAndSettle();
      expect(await result, const ChordSymbol('Gb', ChordQuality.minor7));
    });

    testWidgets('preselects the initial chord, cancel gives null', (t) async {
      final semantics = t.ensureSemantics();
      await open(t, initial: const ChordSymbol('Eb', ChordQuality.major7));
      expect(preview(t), 'Ebmaj7');
      expect(
        t.getSemantics(find.bySemanticsLabel('Großer Septakkord')),
        isSemantics(isSelected: true, isButton: true),
      );
      await t.tap(find.text('Abbrechen'));
      await t.pumpAndSettle();
      expect(await result, isNull);
      semantics.dispose();
    });

    for (final size in const [Size(320, 568), Size(400, 860), Size(740, 336)]) {
      testWidgets('stays above the navigation bar at $size', (t) async {
        await open(t, size: size, navigationBar: 48);
        expect(t.takeException(), isNull);
        final barTop = size.height - 48;
        for (final label in ['Abbrechen', 'Übernehmen']) {
          final button = find.text(label);
          expect(button.hitTestable(), findsOneWidget);
          expect(t.getRect(button).bottom, lessThanOrEqualTo(barTop));
        }
        final apply = t.getRect(find.byType(FilledButton));
        expect(apply.bottom, lessThanOrEqualTo(barTop));
        await t.ensureVisible(find.text('aug'));
        await t.pumpAndSettle();
        expect(t.getRect(find.text('aug')).bottom, lessThan(apply.top));
        await t.tap(find.text('aug'));
        await t.pump();
        expect(preview(t), 'Caug');
      });
    }

    testWidgets('targets are large on a narrow phone', (t) async {
      await open(t);
      final targets = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(InkWell),
      );
      expect(targets, findsAtLeast(21));
      for (final target in targets.evaluate()) {
        expect(target.size!.height, greaterThanOrEqualTo(48));
        expect(target.size!.width, greaterThanOrEqualTo(39));
      }
    });
  });
}
