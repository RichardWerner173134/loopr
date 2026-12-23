import 'package:material_ui/material_ui.dart';

import 'bar_colors.dart';
import 'practice_actions.dart';
import 'practice_buttons.dart';
import 'split_pill.dart';

const _edge = 8.0;
const _gap = 8.0;

class ControlBar extends StatelessWidget {
  const ControlBar({super.key, required this.actions});

  static const _shortScreen = 600.0;
  static const _pillWidthInOneRow = 150.0;
  static const _widest = 960.0;

  final PracticeActions actions;

  static bool fitsOneRow(BuildContext context, double width) =>
      width >=
      2 * _edge +
          4 * _gap +
          2 * PlaceButton.width +
          TransportGroup.width +
          2 * _pillWidthInOneRow * _textScale(context);

  static double heightFor(BuildContext context, double width) {
    final space = _verticalSpace(context);
    final pills = SplitPill.heightFor(_textScale(context));
    return fitsOneRow(context, width)
        ? 2 * space + TransportGroup.height
        : 3 * space + pills + TransportGroup.height;
  }

  static bool _isShort(BuildContext context) =>
      MediaQuery.sizeOf(context).height < _shortScreen;

  static double _verticalSpace(BuildContext context) =>
      _isShort(context) ? 4 : 8;

  static double _maxTextScale(BuildContext context) =>
      _isShort(context) ? 1.3 : 1.6;

  static double _textScale(BuildContext context) =>
      MediaQuery.textScalerOf(context)
          .clamp(maxScaleFactor: _maxTextScale(context))
          .scale(1);

  @override
  Widget build(BuildContext context) {
    final colors = BarColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale(context),
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: heightFor(context, constraints.maxWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _edge),
              child: fitsOneRow(context, constraints.maxWidth)
                  ? _buildOneRow(context)
                  : _buildTwoRows(context),
            ),
          ),
        ),
      ),
    );
  }

  double _pillRowHeight(BuildContext context) =>
      SplitPill.heightFor(_textScale(context)) + 2 * SplitPill.touchMargin;

  Widget _buildOneRow(BuildContext context) {
    final pillHeight = _pillRowHeight(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _widest),
        child: Row(
          spacing: _gap,
          children: [
            Expanded(
              child: SizedBox(
                height: pillHeight,
                child: MarkerPill(actions: actions),
              ),
            ),
            SizedBox(
              width: PlaceButton.width,
              child: AddMarkerButton(actions: actions),
            ),
            TransportGroup(controller: actions.controller),
            SizedBox(
              width: PlaceButton.width,
              child: AddChordButton(actions: actions),
            ),
            Expanded(
              child: SizedBox(
                height: pillHeight,
                child: LoopPill(actions: actions),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTwoRows(BuildContext context) {
    final space = _verticalSpace(context);
    return Column(
      children: [
        SizedBox(height: space - SplitPill.touchMargin),
        SizedBox(
          height: _pillRowHeight(context),
          child: Row(
            spacing: _gap,
            children: [
              Expanded(child: MarkerPill(actions: actions)),
              Expanded(child: LoopPill(actions: actions)),
            ],
          ),
        ),
        SizedBox(height: space - SplitPill.touchMargin),
        LayoutBuilder(
          builder: (context, constraints) => Row(
            spacing: _gap,
            children: [
              Expanded(child: AddMarkerButton(actions: actions)),
              TransportGroup(
                controller: actions.controller,
                isNarrow:
                    constraints.maxWidth <
                    TransportGroup.width +
                        2 * _gap +
                        2 * PlaceButton.comfortableWidth,
              ),
              Expanded(child: AddChordButton(actions: actions)),
            ],
          ),
        ),
      ],
    );
  }
}
