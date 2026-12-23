import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class ValueSelector<T, S> extends StatefulWidget {
  const ValueSelector({
    super.key,
    required this.listenable,
    required this.selector,
    required this.builder,
  });

  final ValueListenable<T> listenable;
  final S Function(T value) selector;
  final Widget Function(BuildContext context, S selected) builder;

  @override
  State<ValueSelector<T, S>> createState() => _ValueSelectorState<T, S>();
}

class _ValueSelectorState<T, S> extends State<ValueSelector<T, S>> {
  late S _selected;

  S _select() => widget.selector(widget.listenable.value);

  @override
  void initState() {
    super.initState();
    _selected = _select();
    widget.listenable.addListener(_rebuildIfChanged);
  }

  @override
  void didUpdateWidget(ValueSelector<T, S> old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_rebuildIfChanged);
      widget.listenable.addListener(_rebuildIfChanged);
    }
    _selected = _select();
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_rebuildIfChanged);
    super.dispose();
  }

  void _rebuildIfChanged() {
    final selected = _select();
    if (selected != _selected) setState(() => _selected = selected);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _selected);
}
