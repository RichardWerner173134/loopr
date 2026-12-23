import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'practice_controller.dart';
import 'practice_controls.dart';
import 'practice_error_view.dart';
import 'practice_notice.dart';
import 'practice_panel.dart';

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.song});
  final Song song;

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  final _notices = PracticeNoticeController();
  final _panelNavigator = GlobalKey<NavigatorState>();
  late final PracticeController _controller;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _controller = PracticeController(
      song: widget.song,
      playerFactory: ref.read(playerFactoryProvider),
      repository: ref.read(songRepositoryProvider),
      onStorageFailure: _showStorageFailure,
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

  void _leave() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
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
          child: LayoutBuilder(builder: _buildPlayerAndPanel),
        ),
      );
    },
  );

  Widget _buildPlayerAndPanel(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    final available = constraints.biggest;
    final sideBySide = available.width > available.height;
    final view = _controller.player.buildView(context);
    return Flex(
      direction: sideBySide ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox.fromSize(
          key: ObjectKey(_controller.player),
          size: view == null
              ? Size.zero
              : _playerViewSize(available, sideBySide: sideBySide),
          child: view,
        ),
        Expanded(child: _buildPanel()),
      ],
    );
  }

  Widget _buildPanel() => NavigatorPopHandler<Object?>(
    onPopWithResult: (_) => _panelNavigator.currentState?.maybePop(),
    child: Navigator(
      key: _panelNavigator,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => PracticePanel(
          controller: _controller,
          notices: _notices,
          onBack: _leave,
        ),
      ),
    ),
  );

  Size _playerViewSize(Size available, {required bool sideBySide}) {
    const minSide = 200.0;
    if (sideBySide) {
      return Size(
        max(
          minSide,
          min(
            available.width * 0.42,
            available.width - PracticeControls.singleRowMinWidth,
          ),
        ),
        available.height,
      );
    }
    final naturalHeight = available.width * 9 / 16;
    return Size(
      available.width,
      max(minSide, min(naturalHeight, available.height * 0.4)),
    );
  }
}
