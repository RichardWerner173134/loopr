import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

final popupHostProvider = Provider((_) => PopupHost());

class PopupHost {
  _Popup? _latest;
  _TypedInputGuardState? _input;

  _Popup? get _open => (_latest?.isAlive ?? false) ? _latest : null;

  bool get isOpen => _open != null;

  bool get hasTypedInput => isOpen && (_input?.isEdited ?? false);

  Future<void> waitForTypedInput({required String hint}) async {
    while (hasTypedInput) {
      _input!.showHint(hint);
      await _input!.closed;
    }
  }

  Future<T?> show<T>(
    BuildContext context, {
    Object? button,
    String? typedInputHint,
    VoidCallback? onGone,
    required Future<T?> Function(BuildContext context) open,
  }) async {
    final current = _open;
    if (current != null) {
      if (current.isSystemDialog || current.isJustOpenedBy(button)) return null;
      if (hasTypedInput) {
        if (typedInputHint != null) _input!.showHint(typedInputHint);
        return null;
      }
      current.close(animated: current.isOpenedBy(button));
      if (current.isOpenedBy(button)) return null;
    }
    final result = open(context);
    final route = _topRoute(context);
    if (onGone != null) unawaited(route.completed.whenComplete(onGone));
    return _track(_Popup(button, route), result);
  }

  Future<T?> showSystemDialog<T>(Future<T?> Function() open) async {
    if (hasTypedInput || (_open?.isSystemDialog ?? false)) return null;
    close();
    return _track(_Popup(null, null), open());
  }

  void close() {
    _open?.close(animated: true);
    _latest = null;
  }

  Future<T?> _track<T>(_Popup popup, Future<T?> pending) async {
    _latest = popup;
    try {
      final result = await pending;
      return popup.isSystemDialog && _latest != popup ? null : result;
    } finally {
      if (_latest == popup) _latest = null;
    }
  }

  ModalRoute<Object?> _topRoute(BuildContext context) {
    late final ModalRoute<Object?> top;
    Navigator.of(context).popUntil((route) {
      top = route as ModalRoute<Object?>;
      return true;
    });
    return top;
  }
}

class _Popup {
  _Popup(this.button, this.route) : navigator = route?.navigator;

  final Object? button;
  final ModalRoute<Object?>? route;
  final NavigatorState? navigator;

  bool get isSystemDialog => route == null;

  bool get isAlive => isSystemDialog || (navigator!.mounted && route!.isActive);

  bool isOpenedBy(Object? other) => button != null && button == other;

  bool isJustOpenedBy(Object? other) =>
      isOpenedBy(other) && !route!.animation!.isCompleted;

  void close({required bool animated}) {
    final route = this.route;
    if (route == null) return;
    animated && route.isCurrent
        ? navigator!.pop()
        : navigator!.removeRoute(route);
  }
}

void closePopup<T>(BuildContext context, [T? result]) {
  if (ModalRoute.isCurrentOf(context) ?? false) {
    Navigator.pop(context, result);
  }
}

class TypedInputGuard extends ConsumerStatefulWidget {
  const TypedInputGuard({
    super.key,
    required this.controllers,
    this.isEdited,
    required this.child,
  });

  final List<TextEditingController> controllers;
  final bool Function()? isEdited;
  final Widget child;

  @override
  ConsumerState<TypedInputGuard> createState() => _TypedInputGuardState();
}

class _TypedInputGuardState extends ConsumerState<TypedInputGuard> {
  late final PopupHost _host;
  late final List<String> _initialTexts;
  final _closed = Completer<void>();
  String? _hint;

  Future<void> get closed => _closed.future;

  void showHint(String hint) => setState(() => _hint = hint);

  bool get isEdited {
    if (widget.isEdited case final isEdited?) return isEdited();
    for (final (index, controller) in widget.controllers.indexed) {
      if (controller.text != _initialTexts[index]) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _initialTexts = [
      for (final controller in widget.controllers) controller.text,
    ];
    _host = ref.read(popupHostProvider).._input = this;
  }

  @override
  void dispose() {
    if (_host._input == this) _host._input = null;
    _closed.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hint = _hint;
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        widget.child,
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                hint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
