import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../app/providers.dart';
import '../app/toast.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import '../timeline/sheet_timeline.dart';
import 'practice_actions.dart';
import 'practice_controller.dart';
import 'practice_error_view.dart';
import 'practice_layout.dart';

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.song});
  final Song song;

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  final _toasts = ToastController();
  final _timeline = SheetTimelineController();
  final _sheetNavigator = GlobalKey<NavigatorState>();
  late final PopupHost _popups;
  late final PracticeController _controller;
  late final PracticeActions _actions;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _popups = ref.read(popupHostProvider);
    _controller = PracticeController(
      song: widget.song,
      playerFactory: ref.read(playerFactoryProvider),
      repository: ref.read(songRepositoryProvider),
      onStorageFailure: _showStorageFailure,
      onLoopTooShort: _showLoopTooShort,
    );
    _actions = PracticeActions(
      controller: _controller,
      toasts: _toasts,
      sheetNavigator: _sheetNavigator,
      popups: _popups,
      timeline: _timeline,
    );
    _lifecycle = AppLifecycleListener(onHide: _controller.pause);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _actions.dispose();
    _timeline.dispose();
    _controller.dispose();
    _toasts.dispose();
    super.dispose();
  }

  void _showStorageFailure(StorageFailure failure) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    _toasts.show(
      Toast(switch (failure) {
        StorageFailure.load => l10n.practiceLoadFailed,
        StorageFailure.save => l10n.practiceSaveFailed,
      }),
    );
  }

  void _showLoopTooShort() {
    if (!mounted) return;
    _toasts.show(
      Toast(AppLocalizations.of(context).practiceLoopTooShortNotice),
    );
  }

  Future<void> _chooseFile() async {
    final song = widget.song;
    try {
      final media = await _popups.showSystemDialog(
        ref.read(mediaImportProvider).pickFile,
      );
      if (media == null || !mounted) return;
      await ref
          .read(songRepositoryProvider)
          .changeSource(song.id!, media.source);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PracticeScreen(
            song: Song(
              id: song.id,
              title: song.title,
              source: media.source,
              addedAt: song.addedAt,
              transposition: _controller.transposition,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _toasts.show(Toast(AppLocalizations.of(context).libraryActionFailed));
    }
  }

  void _goBack() {
    if (_popups.isOpen) {
      _popups.close();
    } else if (_actions.editing.isOpen) {
      _actions.editing.close();
    } else {
      closePopup<void>(context);
    }
  }

  void _closeEditorInsteadOfScreen(bool didPop) {
    if (!didPop && !_popups.isOpen) _actions.editing.close();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_controller, _actions.editing]),
    builder: (context, _) {
      final error = _controller.snapshot.error;
      if (error != null) {
        return ToastArea(
          toasts: _toasts,
          child: PracticeErrorView(
            song: widget.song,
            error: error,
            onRetry: _controller.retry,
            onBack: _goBack,
            onChooseFile: _chooseFile,
          ),
        );
      }
      return PopScope<Object?>(
        canPop: !_actions.editing.isOpen,
        onPopInvokedWithResult: (didPop, _) =>
            _closeEditorInsteadOfScreen(didPop),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            bottom: false,
            child: NavigatorPopHandler<Object?>(
              onPopWithResult: (_) => _sheetNavigator.currentState?.maybePop(),
              child: PracticeLayout(
                actions: _actions,
                video: _buildVideo(context),
                videoMinSide: widget.song.source is YouTubeSource ? 200 : 160,
                onBack: _goBack,
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget? _buildVideo(BuildContext context) {
    final view = _controller.player.buildView(context);
    if (view == null) return null;
    return KeyedSubtree(key: GlobalObjectKey(_controller.player), child: view);
  }
}
