import 'package:flutter_test/flutter_test.dart';
import 'package:loopr/timeline/sheet_viewport.dart';

Duration sec(num n) => Duration(milliseconds: (n * 1000).round());
const song = Duration(minutes: 4);

void main() {
  final phone = SheetViewport.initial(song, 360, 400);

  test('a four minute song shows round, detailed rows by default', () {
    expect(phone.rowSeconds, 20);
    expect(phone.rowCount, 12);
    expect(phone.visibleRows, hasLength(6));
    expect(phone.isWhole, isFalse);
  });

  test('a short song fills the height', () {
    final short = SheetViewport.initial(sec(45), 360, 400);
    expect(short.isWhole, isTrue);
    expect(short.rowCount, 5);
    expect(short.maxScroll, 0);
  });

  test('rows meet without gap and cover the song', () {
    final whole = phone.whole(focus: sec(90));
    final rows = whole.visibleRows;
    expect(whole.isWhole, isTrue);
    expect(rows.first.viewport.span.from, Duration.zero);
    expect(rows.last.viewport.span.to, song);
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i].viewport.span.from, rows[i - 1].viewport.span.to);
      expect(rows[i].top, closeTo(rows[i - 1].top + rows[i - 1].height, 1e-6));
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
    expect(phone.following(sec(65)).scrollY, 0);
    final turned = phone.following(sec(105));
    expect(turned.scrollY, closeTo(5 * phone.slimHeight, 1e-6));
    expect(turned.following(sec(125)).scrollY, turned.scrollY);
    final end = phone.following(song);
    expect(end.showsRowOf(song), isTrue);
    expect(end.following(sec(225)), end);
  });

  test('zoom keeps the row of a time in place', () {
    final scrolled = phone.focusedOn(sec(90)).scrolledTo(200);
    final top = scrolled.rowOf(sec(90)).top;
    final zoomed = scrolled.zoomed(2, around: sec(90), focus: sec(90));
    expect(zoomed.rowSeconds, 10);
    expect(zoomed.rowOf(sec(90)).top, closeTo(top, 1e-6));
    expect(phone.zoomed(1e9, around: song, focus: song).canZoomIn, isFalse);
    expect(phone.zoomed(1e-9, around: song, focus: song).isWhole, isTrue);
    expect(phone.zoomedIn(around: song, focus: song).rowSeconds, 10);
  });

  test('resizing keeps the time at the top', () {
    final scrolled = phone.scrolledTo(4 * phone.slimHeight);
    final rotated = scrolled.adaptedTo(song, 740, 200, focus: sec(60));
    expect(rotated.showsRowOf(sec(60)), isTrue);
    final zoomed = phone.zoomed(4, around: Duration.zero, focus: Duration.zero);
    expect(
      zoomed.adaptedTo(song, 740, 200, focus: Duration.zero).rowSeconds,
      5,
    );
  });

  test('the large row moves without changing the total height', () {
    final from = phone.focusedOn(sec(5));
    final to = phone.focusedOn(sec(25));
    expect(to.contentHeight, from.contentHeight);
    final halfway = SheetViewport.lerp(from, to, 0.5);
    final [first, second, third, ...] = halfway.visibleRows;
    expect(first.height, closeTo(second.height, 1e-6));
    expect(first.height + second.height, from.focusHeight + from.slimHeight);
    expect(third.top, from.visibleRows[2].top);
  });

  for (final height in [240.0, 300.0, 367.0, 400.0]) {
    test('with $height dp the large row and two slim rows are visible', () {
      var sheet = SheetViewport.initial(song, 412, height);
      for (var second = 0; second <= 240; second += 5) {
        sheet = sheet.following(sec(second));
        final complete = [
          for (final row in sheet.visibleRows)
            if (row.top >= -0.01 && row.top + row.height <= height + 0.01) row,
        ];
        expect(
          complete.where((row) => row.viewport.emphasis == 1),
          hasLength(1),
        );
        expect(complete.length, greaterThanOrEqualTo(3));
      }
    });
  }

  test('dense chords get shorter, taller rows that scroll', () {
    final dense = SheetViewport.initial(sec(160), 412, 575, chordSeconds: 3);
    final sparse = SheetViewport.initial(song, 412, 575);
    expect((dense.rowSeconds, dense.slimHeight), (20, 64));
    expect(dense.maxScroll, greaterThan(0));
    expect((sparse.rowSeconds, sparse.slimHeight), (30, 58));
    expect(sparse.maxScroll, 0);
  });

  test('new chords leave the visible rows alone', () {
    expect(
      phone.adaptedTo(song, 360, 400, focus: Duration.zero, chordSeconds: 1),
      phone,
    );
  });
}
