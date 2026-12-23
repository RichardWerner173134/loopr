import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../player/player_core.dart' show snapSpeed;
import 'practice_controller.dart';
import 'practice_format.dart';
import 'practice_sheets.dart';

const _normalSpeed = 1.0;

Future<void> showSpeedSheet(
  BuildContext context, {
  required PracticeController controller,
}) => showPracticeSheet(context, _SpeedControl(controller: controller));

class _SpeedControl extends StatelessWidget {
  const _SpeedControl({required this.controller});

  final PracticeController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final snapshot = controller.snapshot;
      final speeds = snapshot.availableSpeeds;
      final speed = snapshot.speed;
      final slower = speeds.where((other) => other < speed).lastOrNull;
      final faster = speeds.where((other) => other > speed).firstOrNull;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SpeedValue(
            speed: speed,
            onReset: () => controller.setSpeed(snapSpeed(_normalSpeed, speeds)),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StepButton(
                icon: Icons.remove,
                tooltip: l10n.practiceSpeedSlower,
                target: slower,
                onStep: controller.setSpeed,
              ),
              Expanded(
                child: _SpeedSlider(
                  speeds: speeds,
                  speed: speed,
                  slower: slower,
                  faster: faster,
                  onChanged: controller.setSpeed,
                ),
              ),
              _StepButton(
                icon: Icons.add,
                tooltip: l10n.practiceSpeedFaster,
                target: faster,
                onStep: controller.setSpeed,
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _SpeedValue extends StatelessWidget {
  const _SpeedValue({required this.speed, required this.onReset});

  static const _iconSize = 24.0;

  final double speed;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final changed = speed != _normalSpeed;
    return Tooltip(
      message: l10n.practiceSpeedReset,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: theme.colorScheme.primary,
          disabledForegroundColor: theme.colorScheme.onSurface,
          textStyle: theme.textTheme.displaySmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        onPressed: changed ? onReset : null,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: _iconSize + 8),
              Text(formatSpeed(l10n, speed)),
              const SizedBox(width: 8),
              SizedBox.square(
                dimension: _iconSize,
                child: changed
                    ? const Icon(Icons.replay, size: _iconSize)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.target,
    required this.onStep,
  });

  final IconData icon;
  final String tooltip;
  final double? target;
  final ValueChanged<double> onStep;

  @override
  Widget build(BuildContext context) {
    final target = this.target;
    return SheetIconButton(
      icon: icon,
      tooltip: tooltip,
      onPressed: target == null ? null : () => onStep(target),
    );
  }
}

class _SpeedSlider extends StatelessWidget {
  const _SpeedSlider({
    required this.speeds,
    required this.speed,
    required this.slower,
    required this.faster,
    required this.onChanged,
  });

  static const _height = 48.0;
  static const _trackHeight = 4.0;
  static const _sideSpace = 20.0;
  static const _mostTicks = 12;

  final List<double> speeds;
  final double speed;
  final double? slower;
  final double? faster;
  final ValueChanged<double> onChanged;

  double _fractionOf(double value) => speeds.first == speeds.last
      ? 0
      : (value - speeds.first) / (speeds.last - speeds.first);

  bool get _reachesNormal =>
      speeds.first <= _normalSpeed && speeds.last >= _normalSpeed;

  void _moveTo(double value) {
    final target = snapSpeed(value, speeds);
    if (target != speed) onChanged(target);
  }

  VoidCallback? _stepTo(double? target) =>
      target == null ? null : () => onChanged(target);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? spoken(double? value) =>
        value == null ? null : formatSpeed(l10n, value);
    return Column(
      children: [
        Semantics(
          container: true,
          slider: true,
          excludeSemantics: true,
          label: l10n.practiceSpeed,
          value: spoken(speed),
          increasedValue: spoken(faster),
          decreasedValue: spoken(slower),
          onIncrease: _stepTo(faster),
          onDecrease: _stepTo(slower),
          child: SizedBox(
            height: _height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _sideSpace + _trackHeight / 2,
                  ),
                  child: CustomPaint(
                    painter: _TickPainter(
                      fractions: [
                        if (speeds.length <= _mostTicks)
                          for (final value in speeds) _fractionOf(value)
                        else if (_reachesNormal)
                          _fractionOf(_normalSpeed),
                      ],
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
                SliderTheme(
                  data: const SliderThemeData(trackHeight: _trackHeight),
                  child: Slider(
                    padding: const EdgeInsets.symmetric(horizontal: _sideSpace),
                    min: speeds.first,
                    max: speeds.last,
                    value: speed.clamp(speeds.first, speeds.last),
                    onChanged: _moveTo,
                  ),
                ),
              ],
            ),
          ),
        ),
        ExcludeSemantics(child: _buildLabels(context, l10n)),
      ],
    );
  }

  Widget _buildLabels(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final labelled = {
      speeds.first,
      if (_reachesNormal) _normalSpeed,
      speeds.last,
    };
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _sideSpace + _trackHeight / 2,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            clipBehavior: Clip.none,
            children: [
              const SizedBox(width: double.infinity, height: 20),
              for (final value in labelled)
                Positioned(
                  left: constraints.maxWidth * _fractionOf(value),
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, 0),
                    child: Text(
                      formatSpeed(l10n, value),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter({required this.fractions, required this.color});

  static const _tickHeight = 14.0;

  final List<double> fractions;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final top = (size.height - _tickHeight) / 2;
    for (final fraction in fractions) {
      final x = size.width * fraction;
      canvas.drawLine(Offset(x, top), Offset(x, top + _tickHeight), paint);
    }
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => true;
}
