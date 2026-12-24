import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/app/toast.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late ToastController toasts;

  setUp(() => toasts = ToastController());
  tearDown(() => toasts.dispose());

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 640),
            padding: const EdgeInsets.only(bottom: 48),
            textScaler: TextScaler.linear(textScale),
          ),
          child: ToastArea(toasts: toasts, child: const SizedBox()),
        ),
      ),
    );
  }

  testWidgets('an action runs only once', (tester) async {
    var runs = 0;
    await open(tester);
    toasts.show(Toast('Weg', actionLabel: 'Zurück', onAction: () => runs++));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zurück'));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Zurück'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(runs, 1);
    expect(find.text('Weg'), findsNothing);
  });

  testWidgets('long texts fit above the navigation bar', (tester) async {
    await open(tester, textScale: 2);
    toasts.show(
      Toast(
        'Ein sehr langer Songtitel wurde in einen anderen Ordner verschoben',
        actionLabel: 'Rückgängig',
        onAction: () {},
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(find.text('Rückgängig')).dy,
      lessThan(640 - 48),
    );
    toasts.hide();
    await tester.pumpAndSettle();
  });
}
