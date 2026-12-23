import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'loop_edges.dart';
import 'practice_actions.dart';
import 'practice_controller.dart';
import 'practice_format.dart';
import 'practice_sheets.dart';

class EdgeReference {
  const EdgeReference(this.marker);

  final Marker? marker;
}

Future<void> showLoopSheet(
  BuildContext context, {
  required PracticeActions actions,
}) => showPracticeSheet(context, _LoopList(actions: actions));

Future<void> showLoopEditor(
  BuildContext context, {
  required PracticeActions actions,
  required int loopId,
}) => showPracticeSheet(context, _LoopEditor(actions: actions, loopId: loopId));

Future<EdgeReference?> showEdgeReferenceSheet(
  BuildContext context, {
  required LoopRegion loop,
  required LoopEdge edge,
  required List<Marker> markers,
}) => showPracticeSheet(
  context,
  _EdgeReferenceChoice(loop: loop, edge: edge, markers: markers),
);

class _LoopList extends StatelessWidget {
  const _LoopList({required this.actions});

  final PracticeActions actions;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actions.controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final controller = actions.controller;
      final selectedId = controller.selectedLoop?.id;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(l10n.practiceLoops),
          for (final loop in controller.loops)
            SelectableEntry(
              key: ValueKey(loop.id),
              label: loopLabel(l10n, loop),
              detail: loop.isTooShort
                  ? l10n.practiceLoopTooShort
                  : loop.name == null
                  ? null
                  : loopRange(l10n, loop),
              selected: loop.id == selectedId,
              onSelected: () {
                controller.activateLoop(loop.id!);
                Navigator.pop(context);
              },
              buttons: [
                SheetIconButton(
                  icon: Icons.tune,
                  tooltip: l10n.practiceEditItem(loopLabel(l10n, loop)),
                  onPressed: () => actions.editLoop(loop),
                ),
                SheetIconButton(
                  icon: Icons.delete_outline,
                  tooltip: l10n.practiceDeleteItem(loopLabel(l10n, loop)),
                  onPressed: () => actions.deleteLoop(loop),
                ),
              ],
            ),
          if (controller.loops.isNotEmpty) const Divider(),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(l10n.practiceLoopNewHere),
            onTap: () {
              controller.tapLoopPoint();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.bookmarks_outlined),
            title: Text(l10n.practiceLoopNewFromMarkers),
            enabled: controller.markers.length >= 2,
            onTap: () {
              Navigator.pop(context);
              actions.createLoopFromMarkers();
            },
          ),
        ],
      );
    },
  );
}

class _LoopEditor extends StatelessWidget {
  const _LoopEditor({required this.actions, required this.loopId});

  final PracticeActions actions;
  final int loopId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actions.controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final loop = actions.controller.loopById(loopId);
      if (loop == null) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(loopLabel(l10n, loop)),
          for (final edge in LoopEdge.values) ...[
            _EdgeEditor(actions: actions, loop: loop, edge: edge),
            const SizedBox(height: 8),
          ],
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => actions.renameLoop(loop),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.commonRename),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () {
                  Navigator.pop(context);
                  actions.deleteLoop(loop);
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.commonDelete),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _EdgeEditor extends StatelessWidget {
  const _EdgeEditor({
    required this.actions,
    required this.loop,
    required this.edge,
  });

  final PracticeActions actions;
  final LoopRegion loop;
  final LoopEdge edge;

  void _nudge({required bool later}) =>
      actions.controller.nudgeLoop(loop.id!, edge, later: later);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final step = PracticeController.nudgeStep.inMilliseconds;
    final time = formatPreciseTime(l10n, loop.positionOf(edge));
    final (label, earlier, later) = switch (edge) {
      LoopEdge.start => (
        l10n.practiceLoopStart(time),
        l10n.practiceLoopStartEarlier(step),
        l10n.practiceLoopStartLater(step),
      ),
      LoopEdge.end => (
        l10n.practiceLoopEnd(time),
        l10n.practiceLoopEndEarlier(step),
        l10n.practiceLoopEndLater(step),
      ),
    };
    return Row(
      children: [
        SheetIconButton(
          icon: Icons.remove,
          tooltip: earlier,
          filled: true,
          onPressed: () => _nudge(later: false),
        ),
        Expanded(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _buildReferenceButton(l10n),
            ],
          ),
        ),
        SheetIconButton(
          icon: Icons.add,
          tooltip: later,
          filled: true,
          onPressed: () => _nudge(later: true),
        ),
      ],
    );
  }

  Widget _buildReferenceButton(AppLocalizations l10n) {
    final marker = actions.controller.markerById(loop.markerIdOf(edge));
    return TextButton.icon(
      key: ValueKey(edge),
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      onPressed: () => actions.chooseLoopEdge(loop, edge),
      icon: Icon(marker == null ? Icons.link_off : Icons.bookmark_outlined),
      label: Text(
        marker == null
            ? l10n.practiceLoopEdgeFree
            : markerLabel(l10n, marker, actions.controller.markers),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _EdgeReferenceChoice extends StatelessWidget {
  const _EdgeReferenceChoice({
    required this.loop,
    required this.edge,
    required this.markers,
  });

  final LoopRegion loop;
  final LoopEdge edge;
  final List<Marker> markers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = loop.markerIdOf(edge);
    final isStart = edge == LoopEdge.start;
    final otherEdge = isStart ? LoopEdge.end : LoopEdge.start;
    final takenId = loop.markerIdOf(otherEdge);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(
          isStart
              ? l10n.practiceLoopStartReference
              : l10n.practiceLoopEndReference,
        ),
        SelectableEntry(
          label: l10n.practiceLoopEdgeFree,
          selected: current == null,
          onSelected: () => Navigator.pop(context, const EdgeReference(null)),
        ),
        for (final marker in markers.where((marker) => marker.id != takenId))
          SelectableEntry(
            label: markerLabel(l10n, marker, markers),
            detail: marker.name == null
                ? null
                : formatTime(l10n, marker.position),
            selected: marker.id == current,
            onSelected: () => Navigator.pop(context, EdgeReference(marker)),
          ),
      ],
    );
  }
}
