import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'sheet_scroller.dart';
import 'timeline_geometry.dart';

class ReturnToPlayheadButton extends StatelessWidget {
  const ReturnToPlayheadButton({
    super.key,
    required this.scroller,
    required this.isPlaying,
  });

  final SheetScroller scroller;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([scroller.isAttached, scroller.isWhole]),
    builder: (context, _) {
      final isAway =
          isPlaying && !scroller.isAttached.value && !scroller.isWhole.value;
      if (!isAway) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.all(8),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.square(minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            elevation: 3,
          ),
          onPressed: scroller.returnToPlayhead,
          icon: const Icon(Icons.my_location),
          label: Text(AppLocalizations.of(context).timelineReturnToPlayhead),
        ),
      );
    },
  );
}
