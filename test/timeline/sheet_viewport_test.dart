import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/timeline/sheet_viewport.dart';

Duration sec(num n) => Duration(milliseconds: (n * 1000).round());
const song = Duration(minutes: 4);

void main() {
  final phone = SheetViewport.initial(song, 360, 400);

  test('a four minute song shows round, detailed rows by default', () {
    expect(phone.rowSeconds, 20);
    expect(phone.rowCount, 12);
    expect(phone.visibleRows, hasLength(3));
    expect(phone.isWhole, isFalse);
  });

  test('a short song fills the height', () {
    final short = SheetViewport.initial(sec(45), 360, 400);
    expect(short.isWhole, isTrue);
    expect(short.rowCount, 3);
    expect(short.maxScroll, 0);
  });

  test('rows meet without gap and cover the song', () {
    final whole = phone.whole;
    final rows = whole.visibleRows;
    expect(whole.isWhole, isTrue);
    expect(rows.first.viewport.span!.from, Duration.zero);
    expect(rows.last.viewport.span!.to, song);
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i].viewport.span!.from, rows[i - 1].viewport.span!.to);
      expect(rows[i].top, closeTo(rows[i - 1].top + whole.rowHeight, 1e-6));
    }
  });

  test('a row boundary starts the next row, but can end a loop before', () {
    final [first, second, ...] = phone.visibleRows;
    expect(first.viewport.beginsHere(sec(20)), isFalse);
    expect(second.viewport.beginsHere(sec(20)), isTrue);
    expect(first.viewport.endsHere(sec(20)), isTrue);
    expect(second.viewport.endsHere(sec(20)), isFalse);
    expect(
      phone.scrolledTo(1e9).visibleRows.last.viewport.beginsHere(song),
      isTrue,
    );
  });

  test('following waits until the next row is hidden', () {
    expect(phone.following(sec(25)), phone);
    final turned = phone.following(sec(45));
    expect(turned.scrollY, closeTo(2 * phone.rowHeight, 1e-6));
    expect(turned.following(sec(65)), turned);
    final end = phone.following(song);
    expect(end.showsRowOf(song), isTrue);
    expect(end.following(sec(225)), end);
  });

  test('zoom keeps the row of a time in place', () {
    final scrolled = phone.scrolledTo(400);
    final top = scrolled.rowOf(sec(90)).top;
    final zoomed = scrolled.zoomed(2, around: sec(90));
    expect(zoomed.rowSeconds, 10);
    expect(zoomed.rowOf(sec(90)).top, closeTo(top, 1e-6));
    expect(phone.zoomed(1e9, around: song).canZoomIn, isFalse);
    expect(phone.zoomed(1e-9, around: song).isWhole, isTrue);
    expect(phone.zoomedIn(around: song).rowSeconds, 15);
  });

  test('resizing keeps the time at the top', () {
    final scrolled = phone.scrolledTo(3 * phone.rowHeight);
    final rotated = scrolled.adaptedTo(song, 740, 200);
    expect(rotated.showsRowOf(sec(60)), isTrue);
    final zoomed = phone.zoomed(4, around: Duration.zero);
    expect(zoomed.adaptedTo(song, 740, 200).rowSeconds, 5);
  });
}
