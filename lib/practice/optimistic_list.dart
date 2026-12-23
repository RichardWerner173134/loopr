class OptimisticList<T extends Object> {
  OptimisticList({required this.idOf, required this.positionOf});

  final int? Function(T item) idOf;
  final Duration Function(T item) positionOf;

  final Map<int, T> _stored = {};
  final Map<int, T?> _overrides = {};
  List<T> _values = const [];

  List<T> get values => _values;

  T? byId(int? id) => _values.where((item) => idOf(item) == id).firstOrNull;

  T? get latest => _values.fold(
    null,
    (latest, item) =>
        latest == null || idOf(item)! > idOf(latest)! ? item : latest,
  );

  void replaceStored(List<T> items) {
    _stored
      ..clear()
      ..addEntries(items.map((item) => MapEntry(idOf(item)!, item)));
    _refresh();
  }

  void override(int id, T? item) {
    _overrides[id] = item;
    _refresh();
  }

  void commit(int id, T? item) {
    if (item == null) {
      _stored.remove(id);
    } else {
      _stored[id] = item;
    }
    discardOverride(id, item);
  }

  void discardOverride(int id, T? item) {
    if (_overrides.containsKey(id) && identical(_overrides[id], item)) {
      _overrides.remove(id);
    }
    _refresh();
  }

  void _refresh() {
    final merged = {..._stored, ..._overrides}.values.nonNulls.toList()
      ..sort((a, b) => positionOf(a).compareTo(positionOf(b)));
    _values = List.unmodifiable(merged);
  }
}
