import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/domain/models.dart';
import 'package:loopr/l10n/app_localizations.dart';
import 'package:loopr/timeline/sheet_timeline.dart';
import 'package:loopr/timeline/sheet_viewport.dart';
import 'package:loopr/timeline/playhead_painter.dart';
import 'package:loopr/timeline/row_layout.dart';
import 'package:loopr/timeline/timeline_painter.dart';
import 'package:material_ui/material_ui.dart';

const headerHeight = 48.0;
const frame = Duration(milliseconds: 16);
const returnLabel = 'Zum Cursor';
const song = Duration(minutes: 4);

Duration sec(num n) => Duration(milliseconds: (n * 1000).round());

final timelinePaint = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is TimelinePainter,
);

TimelinePainter painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(timelinePaint).painter! as TimelinePainter;

class Sheet {
  Sheet(
    this.t, {
    this.markers = const [],
    this.chords = const [],
    this.loop,
    this.pending,
  });

  final WidgetTester t;
  List<Marker> markers;
  List<ChordEvent> chords;
  LoopRegion? loop;
  Duration? pending;
  final controller = SheetTimelineController();
  final position = ValueNotifier(Duration.zero);
  final seeks = <Duration>[];
  final movedMarkers = <Marker>[];
  final pressedMarkers = <Marker>[];
  final movedChords = <ChordEvent>[];
  final pressedChords = <ChordEvent>[];
  final loops = <LoopRegion>[];
  int _frames = 0;
  double seconds = 0;

  Future<void> show({
    bool isPlaying = false,
    Size size = const Size(360, 448),
    Duration duration = song,
    bool animates = true,
  }) async {
    await t.pumpWidget(_app(isPlaying, size, duration, animates));
    await t.pump();
  }

  Widget _app(bool isPlaying, Size size, Duration duration, bool animates) =>
      MaterialApp(
        theme: ThemeData.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: !animates),
          child: child!,
        ),
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: size,
            child: Material(
              child: _withHeader(
                duration,
                SheetTimeline(
                  controller: controller,
                  duration: duration,
                  position: position,
                  isPlaying: isPlaying,
                  markers: markers,
                  chords: chords,
                  activeLoop: loop,
                  pendingLoopStart: pending,
                  onSeek: seeks.add,
                  onMarkerMoved: movedMarkers.add,
                  onMarkerLongPress: pressedMarkers.add,
                  onLoopChanged: loops.add,
                  onChordMoved: movedChords.add,
                  onChordLongPress: pressedChords.add,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _withHeader(Duration duration, Widget timeline) => Column(
    children: [
      SizedBox(
        height: headerHeight,
        child: Row(
          children: [
            Flexible(
              child: FittedBox(
                child: TimelinePositionLabel(
                  controller: controller,
                  duration: duration,
                  position: position,
                  onSeek: seeks.add,
                ),
              ),
            ),
            TimelineZoomButton(controller: controller),
          ],
        ),
      ),
      Expanded(child: timeline),
    ],
  );

  void seek(double to) {
    seconds = to;
    position.value = sec(to);
  }

  Future<void> run(double duration, {VoidCallback? onFrame}) async {
    for (var i = 0; i < duration * 1000 / frame.inMilliseconds; i++) {
      seconds += frame.inMilliseconds / 1000;
      if (_frames++ % 5 == 0) position.value = sec(seconds);
      await t.pump(frame);
      onFrame?.call();
    }
  }

  SheetViewport get view => painter(t).view.value;

  Offset _inRow(Duration time, double Function(RowLayout layout) y) {
    final row = view.rowOf(time);
    return Offset(
      row.viewport.timeToX(time),
      headerHeight + row.top + y(RowLayout(row.viewport)),
    );
  }

  Offset flagAt(Duration time) => _inRow(time, (layout) => layout.lineY + 10);
  Offset barAt(Duration time) => _inRow(time, (layout) => layout.lineY + 25);
  double rowsBetween(Duration from, Duration to) =>
      flagAt(to).dy - flagAt(from).dy;
  Offset gripAt(Duration time, {required bool isStart}) => _inRow(
    time,
    (layout) => layout.lineY + 14,
  ).translate(isStart ? -13 : 13, 0);
  Offset chordAt(Duration time) =>
      _inRow(time, (layout) => layout.chordBaseline - 4);

  Future<TestGesture> drag(Offset from, Offset by) async {
    final gesture = await t.startGesture(from);
    await gesture.moveBy(const Offset(17, 0));
    await gesture.moveBy(by);
    await t.pump();
    return gesture;
  }

  Future<void> dragAndExpireDraft(Offset from, double dx) async {
    await (await drag(from, Offset(dx, 0))).up();
    await t.pump(const Duration(seconds: 2));
  }

  double pixelsFor(double seconds) =>
      seconds * 1e6 * view.visibleRows.first.viewport.pixelsPerMicrosecond;

  Duration get shownPosition => t
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((widget) => widget.painter)
      .whereType<PlayheadPainter>()
      .single
      .position
      .value;

  Future<void> scrollBy(double dy) async {
    final gesture = await t.startGesture(barAt(sec(19)));
    await gesture.moveBy(Offset(0, dy.sign * 17));
    await gesture.moveBy(Offset(0, dy));
    await t.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await t.pumpAndSettle();
  }
}
