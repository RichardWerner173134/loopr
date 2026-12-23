import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'layouts/practice_layout.dart';
import 'layouts/practice_layouts.dart';
import 'practice_actions.dart';
import 'practice_controller.dart';
import 'practice_error_view.dart';
import 'practice_header.dart';
import 'practice_notice.dart';
import 'practice_parts.dart';

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.song});
  final Song song;

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  final _notices = PracticeNoticeController();
  final _sheetNavigator = GlobalKey<NavigatorState>();
  late final PracticeController _controller;
  late final PracticeActions _actions;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _controller = PracticeController(
      song: widget.song,
      playerFactory: ref.read(playerFactoryProvider),
      repository: ref.read(songRepositoryProvider),
      onStorageFailure: _showStorageFailure,
      onLoopTooShort: _showLoopTooShort,
    );
    _actions = PracticeActions(
      controller: _controller,
      notices: _notices,
      sheetNavigator: _sheetNavigator,
    );
    _lifecycle = AppLifecycleListener(onHide: _controller.pause);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.dispose();
    _notices.dispose();
    super.dispose();
  }

  void _showStorageFailure(StorageFailure failure) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    _notices.show(
      PracticeNotice(switch (failure) {
        StorageFailure.load => l10n.practiceLoadFailed,
        StorageFailure.save => l10n.practiceSaveFailed,
      }),
    );
  }

  void _showLoopTooShort() {
    if (!mounted) return;
    _notices.show(
      PracticeNotice(AppLocalizations.of(context).practiceLoopTooShortNotice),
    );
  }

  void _leave() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final layout = ref.watch(practiceLayoutProvider);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final error = _controller.snapshot.error;
        if (error != null) {
          return PracticeErrorView(
            song: widget.song,
            error: error,
            onRetry: _controller.retry,
            onBack: _leave,
          );
        }
        return Scaffold(
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            bottom: false,
            child: NavigatorPopHandler<Object?>(
              onPopWithResult: (_) => _sheetNavigator.currentState?.maybePop(),
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _buildLayout(context, constraints.biggest, layout),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLayout(
    BuildContext context,
    Size screen,
    PracticeLayout layout,
  ) {
    final parts = PracticeParts(
      actions: _actions,
      header: PracticeHeader(
        actions: _actions,
        layoutName: layout.nameOf(AppLocalizations.of(context)),
        layoutIcon: layout.icon,
        onSwitchLayout: ref.read(practiceLayoutProvider.notifier).showNext,
        onBack: _leave,
      ),
      video: _buildVideo(context),
      videoMinSide: widget.song.source is YouTubeSource ? 200 : 160,
    );
    return screen.width > screen.height
        ? layout.landscape(parts, screen)
        : layout.portrait(parts, screen);
  }

  Widget? _buildVideo(BuildContext context) {
    final view = _controller.player.buildView(context);
    if (view == null) return null;
    return KeyedSubtree(key: GlobalObjectKey(_controller.player), child: view);
  }
}
