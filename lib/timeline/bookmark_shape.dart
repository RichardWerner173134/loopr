import 'dart:ui';

const bookmarkSize = Size(12, 17);
const _notchDepth = 5.0;

Path bookmarkHangingFrom(Offset topCenter) {
  final halfWidth = bookmarkSize.width / 2;
  final bookmark = Path()
    ..moveTo(-halfWidth, 0)
    ..lineTo(halfWidth, 0)
    ..lineTo(halfWidth, bookmarkSize.height)
    ..lineTo(0, bookmarkSize.height - _notchDepth)
    ..lineTo(-halfWidth, bookmarkSize.height)
    ..close();
  return bookmark.shift(topCenter);
}
