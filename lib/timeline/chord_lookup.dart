import '../domain/models.dart';

typedef CurrentChords = ({ChordSymbol? current, ChordSymbol? next});

class ChordLookup {
  ChordLookup(List<ChordEvent> events)
    : _events = [...events]..sort((a, b) => a.position.compareTo(b.position));

  final List<ChordEvent> _events;

  bool get isEmpty => _events.isEmpty;

  CurrentChords at(Duration position) {
    final next = _firstIndexAfter(position);
    return (
      current: next > 0 ? _events[next - 1].chord : null,
      next: next < _events.length ? _events[next].chord : null,
    );
  }

  ChordEvent? eventAt(Duration position) {
    final next = _firstIndexAfter(position);
    return next > 0 ? _events[next - 1] : null;
  }

  int _firstIndexAfter(Duration position) {
    var low = 0;
    var high = _events.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (_events[middle].position <= position) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }
}
