import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../practice/bar_colors.dart';

class Toast {
  const Toast(this.text, {this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class ToastController extends ValueNotifier<Toast?> {
  ToastController() : super(null);

  static const visibleFor = Duration(seconds: 6);
  Timer? _expiry;

  void show(Toast toast, {bool keepLonger = false}) {
    _expiry?.cancel();
    value = toast;
    _expiry = Timer(keepLonger ? visibleFor * 5 : visibleFor, hide);
  }

  void hide() {
    _expiry?.cancel();
    value = null;
  }

  void runAction(Toast toast) {
    if (value != toast) return;
    hide();
    toast.onAction?.call();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }
}

class ToastArea extends StatelessWidget {
  const ToastArea({
    super.key,
    required this.toasts,
    required this.child,
    this.bottomInset = 0,
  });

  final ToastController toasts;
  final double bottomInset;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      Positioned(
        left: 12,
        right: 12,
        bottom: 12 + bottomInset,
        child: SafeArea(
          top: false,
          child: ValueListenableBuilder(
            valueListenable: toasts,
            builder: (context, toast, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: _fadeAndRise,
              child: toast == null
                  ? const SizedBox.shrink()
                  : _ToastPill(
                      key: ObjectKey(toast),
                      toast: toast,
                      onAction: () => toasts.runAction(toast),
                    ),
            ),
          ),
        ),
      ),
    ],
  );

  static Widget _fadeAndRise(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
      );
}

class _ToastPill extends StatelessWidget {
  const _ToastPill({super.key, required this.toast, required this.onAction});

  final Toast toast;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    final actionLabel = toast.actionLabel;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Material(
        color: colors.panel,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: colors.panelBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52, maxWidth: 480),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    actionLabel == null ? 20 : 8,
                    8,
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      toast.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: colors.text),
                    ),
                  ),
                ),
              ),
              if (actionLabel != null)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    foregroundColor: colors.accent,
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel, maxLines: 1),
                ),
              if (actionLabel != null) const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
