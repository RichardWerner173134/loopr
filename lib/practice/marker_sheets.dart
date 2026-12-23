import 'package:material_ui/material_ui.dart';

import '../app/popup_host.dart';
import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'practice_actions.dart';
import 'practice_format.dart';
import 'practice_sheets.dart';

Future<void> showMarkerSheet(
  BuildContext context, {
  required PracticeActions actions,
}) => showPracticeSheet(context, _MarkerList(actions: actions));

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
          SheetTitle(l10n.practiceMarkers),
          if (controller.markers.isEmpty) Text(l10n.practiceMarkersEmpty),
          for (final marker in controller.markers)
            SelectableEntry(
              key: ValueKey(marker.id),
              label: markerLabel(l10n, marker, controller.markers),
              detail: marker.name == null
                  ? null
                  : formatTime(l10n, marker.position),
              selected: marker.id == selectedId,
              onSelected: () {
                controller.selectMarker(marker.id!);
                closePopup(context);
              },
              buttons: [
                SheetIconButton(
                  icon: Icons.edit_outlined,
                  tooltip: l10n.practiceRenameItem(
                    markerLabel(l10n, marker, controller.markers),
                  ),
                  onPressed: () => actions.renameMarkerInList(marker),
                ),
                SheetIconButton(
                  icon: Icons.delete_outline,
                  tooltip: l10n.practiceDeleteItem(
                    markerLabel(l10n, marker, controller.markers),
                  ),
                  onPressed: () => actions.deleteMarker(marker),
                ),
              ],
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
