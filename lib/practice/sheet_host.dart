import 'package:material_ui/material_ui.dart';

class SheetHost extends StatelessWidget {
  const SheetHost({super.key, required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => _HostedContent(
    content: child,
    // Route barriers hide everything painted before them from screen readers.
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      child: Navigator(
        key: navigatorKey,
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => const _HostedPage()),
      ),
    ),
  );
}

class _HostedPage extends StatelessWidget {
  const _HostedPage();

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: SafeArea(
      top: false,
      child: context
          .dependOnInheritedWidgetOfExactType<_HostedContent>()!
          .content,
    ),
  );
}

class _HostedContent extends InheritedWidget {
  const _HostedContent({required this.content, required super.child});

  final Widget content;

  @override
  bool updateShouldNotify(_HostedContent oldWidget) =>
      content != oldWidget.content;
}
