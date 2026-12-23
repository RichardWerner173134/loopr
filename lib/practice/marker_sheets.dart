import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'list_panel.dart';
import 'practice_actions.dart';
import 'practice_format.dart';
import 'practice_sheets.dart';

Future<void> showMarkerList(
  BuildContext context, {
  required PracticeActions actions,
}) => showListPanel(
  context,
  side: PanelSide.left,
  child: _MarkerList(actions: actions),
);

Future<(Marker, Marker)?> showMarkerPairSheet(
  BuildContext context, {
  required List<Marker> markers,
}) => showPracticeSheet(context, _MarkerPairChoice(markers: markers));

class _MarkerList extends StatelessWidget {
  const _MarkerList({required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actions.controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final controller = actions.controller;
      final selectedId = controller.selectedMarker?.id;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.markers.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(l10n.practiceMarkersEmpty),
            ),
          for (final marker in controller.markers)
            PanelEntry(
              key: ValueKey(marker.id),
              icon: marker.id == selectedId
                  ? Icons.bookmark
                  : Icons.bookmark_outline,
              label: markerTitle(l10n, marker, controller.markers),
              detail: formatTime(l10n, marker.position),
              isSelected: marker.id == selectedId,
              onTap: () {
                controller.selectMarker(marker.id!);
                closePopup<void>(context);
              },
              onMore: () => actions.editMarkerInList(marker),
            ),
        ],
      );
    },
  );
}

class _MarkerPairChoice extends StatefulWidget {
  const _MarkerPairChoice({required this.markers});

  final List<Marker> markers;

  @override
  State<_MarkerPairChoice> createState() => _MarkerPairChoiceState();
}

class _MarkerPairChoiceState extends State<_MarkerPairChoice> {
  Marker? _first;

  void _choose(Marker marker) {
    final first = _first;
    if (first == null) {
      setState(() => _first = marker);
    } else if (first.id == marker.id) {
      setState(() => _first = null);
    } else {
      closePopup(context, (first, marker));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(
          _first == null
              ? l10n.practiceLoopFirstMarker
              : l10n.practiceLoopSecondMarker,
        ),
        for (final marker in widget.markers)
          SelectableEntry(
            label: markerLabel(l10n, marker, widget.markers),
            detail: marker.name == null
                ? null
                : formatTime(l10n, marker.position),
            selected: marker.id == _first?.id,
            onSelected: () => _choose(marker),
          ),
      ],
    );
  }
}
