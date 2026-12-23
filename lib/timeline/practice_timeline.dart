import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'timeline_geometry.dart';
import 'timeline_painters.dart';
import 'value_selector.dart';

class PracticeTimeline extends StatelessWidget {
  const PracticeTimeline({
    super.key,
    required this.duration,
    required this.position,
    required this.markers,
    required this.chords,
    required this.activeLoop,
    required this.onSeek,
    required this.onMarkerMoved,
    required this.onMarkerLongPress,
    required this.onLoopChanged,
    required this.onChordMoved,
    required this.onChordLongPress,
    this.pendingLoopStart,
  });

  final Duration duration;
  final ValueListenable<Duration> position;
  final List<Marker> markers;
  final List<ChordEvent> chords;
  final LoopRegion? activeLoop;
  final Duration? pendingLoopStart;
  final ValueChanged<Duration> onSeek;
  final ValueChanged<Marker> onMarkerMoved;
  final ValueChanged<Marker> onMarkerLongPress;
  final ValueChanged<LoopRegion> onLoopChanged;
  final ValueChanged<ChordEvent> onChordMoved;
  final ValueChanged<ChordEvent> onChordLongPress;

  @override
  Widget build(BuildContext context) => _TimelineView(this);
}

class _TimelineView extends StatefulWidget {
  const _TimelineView(this.data);

  final PracticeTimeline data;

  @override
  State<_TimelineView> createState() => _TimelineViewState();
}

class _DragDraft {
  const _DragDraft(this.target, this.position);
  final TimelineTarget target;
  final Duration position;
}

class _TimelineViewState extends State<_TimelineView>
    with SingleTickerProviderStateMixin {
  static const _controlsHeight = minTouchTarget;
  static const _defaultHeight = 196.0;
  static const _followPauseAfterScroll = Duration(seconds: 4);
  static const _maxWaitForOwner = Duration(seconds: 1);
  static const _minFlingSpeed = 200.0;
  static const _zoomButtonFactor = 3.0;

  late final AnimationController _animation;
  Animation<double>? _animationCurve;
  TimelineViewport? _animationFrom;
  TimelineViewport? _animationTo;
  TimelineViewport? _viewport;

  Timer? _followPauseTimer;

  _DragDraft? _draft;
  bool _isDragging = false;
  double _dragOriginX = 0;
  Timer? _draftExpiry;

  int _pointerCount = 0;
  bool _isMultiTouchSequence = false;
  Offset? _firstPointerDown;
  TimelineViewport? _gestureViewport;
  double _gestureStartX = 0;

  PracticeTimeline get _data => widget.data;
  Duration get _playhead => clampTime(_data.position.value, _data.duration);

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this)
      ..addListener(_showAnimatedViewport);
    _data.position.addListener(_followPlayhead);
  }

  @override
  void didUpdateWidget(_TimelineView old) {
    super.didUpdateWidget(old);
    if (old.data.position != _data.position) {
      old.data.position.removeListener(_followPlayhead);
      _data.position.addListener(_followPlayhead);
    }
    if (old.data.duration != _data.duration) _animation.stop();
    if (!_isDragging && _ownerAnsweredDraft) _discardDraft();
  }

  @override
  void dispose() {
    _data.position.removeListener(_followPlayhead);
    _followPauseTimer?.cancel();
    _draftExpiry?.cancel();
    _animation.dispose();
    super.dispose();
  }

  TimelineTarget? _currentVersionOf(TimelineTarget target) {
    switch (target) {
      case MarkerTarget(:final marker):
        for (final candidate in _data.markers) {
          if (isSameMarker(marker, candidate)) return MarkerTarget(candidate);
        }
      case ChordTarget(:final chord):
        for (final candidate in _data.chords) {
          if (isSameChord(chord, candidate)) return ChordTarget(candidate);
        }
      case LoopHandleTarget(:final loop, :final isStart):
        final active = _data.activeLoop;
        if (active != null && active.id == loop.id) {
          return LoopHandleTarget(active, isStart: isStart);
        }
    }
    return null;
  }

  bool get _ownerAnsweredDraft {
    final target = _draft?.target;
    return target != null &&
        _currentVersionOf(target)?.position != target.position;
  }

  void _discardDraft() {
    _draftExpiry?.cancel();
    _draft = null;
  }

  Marker _withMarkerDraft(Marker marker) => switch (_draft) {
    _DragDraft(target: MarkerTarget(marker: final dragged), :final position)
        when isSameMarker(dragged, marker) =>
      marker.copyWith(position: position),
    _ => marker,
  };

  ChordEvent _withChordDraft(ChordEvent chord) => switch (_draft) {
    _DragDraft(target: ChordTarget(chord: final dragged), :final position)
        when isSameChord(dragged, chord) =>
      chord.copyWith(position: position),
    _ => chord,
  };

  LoopRegion? _withLoopDraft(LoopRegion? loop) => switch (_draft) {
    _DragDraft(
      target: LoopHandleTarget(loop: final dragged, :final isStart),
      :final position,
    )
        when loop != null && loop.id == dragged.id =>
      _withLoopEdge(loop, position, isStart: isStart),
    _ => loop,
  };

  static LoopRegion _withLoopEdge(
    LoopRegion loop,
    Duration position, {
    required bool isStart,
  }) => isStart ? loop.copyWith(start: position) : loop.copyWith(end: position);

  TimelineScene _buildScene(TimelineViewport viewport, double height) =>
      TimelineScene(
        viewport: viewport,
        layout: TimelineLayout(height),
        markers: _data.markers.map(_withMarkerDraft).toList(),
        chords: _data.chords.map(_withChordDraft).toList(),
        loop: _withLoopDraft(_data.activeLoop),
      );

  void _showAnimatedViewport() => setState(() {
    _viewport = TimelineViewport.lerp(
      _animationFrom!,
      _animationTo!,
      _animationCurve!.value,
    );
  });

  void _animateTo(
    TimelineViewport target, {
    Duration duration = const Duration(milliseconds: 250),
    Curve curve = Curves.easeInOut,
  }) {
    _animation.stop();
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _viewport = target);
      return;
    }
    _animationFrom = _viewport;
    _animationTo = target;
    _animationCurve = _animation.drive(CurveTween(curve: curve));
    _animation
      ..duration = duration
      ..forward(from: 0);
  }

  bool get _mayFollow =>
      _pointerCount == 0 &&
      !_animation.isAnimating &&
      !(_followPauseTimer?.isActive ?? false);

  void _followPlayhead() {
    final viewport = _viewport;
    if (viewport == null || viewport.isWhole || !_mayFollow) return;
    if (viewport.shows(_playhead)) return;
    final target = viewport.following(_playhead, _data.activeLoop);
    if (target != viewport) _animateTo(target);
  }

  void _pauseFollowing() {
    _followPauseTimer?.cancel();
    _followPauseTimer = Timer(_followPauseAfterScroll, () {});
  }

  void _showWholeSong() {
    _followPauseTimer?.cancel();
    _animateTo(TimelineViewport.whole(_data.duration, _viewport!.width));
  }

  void _zoomInOnPlayhead() {
    _followPauseTimer?.cancel();
    _animateTo(_viewport!.centeredOn(_playhead, factor: _zoomButtonFactor));
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointerCount++;
    _isMultiTouchSequence = _pointerCount > 1;
    if (_isMultiTouchSequence) return;
    _firstPointerDown = event.localPosition;
    _animation.stop();
  }

  void _onPointerGone(PointerEvent event) =>
      _pointerCount = math.max(0, _pointerCount - 1);

  void _onScaleStart(ScaleStartDetails details, TimelineScene scene) {
    _gestureViewport = _viewport;
    _gestureStartX = details.localFocalPoint.dx;
    final down = _firstPointerDown;
    if (_isMultiTouchSequence || down == null) return;
    final target = scene.hitForDrag(down.dx, down.dy);
    if (target != null) _startDrag(target);
  }

  void _startDrag(TimelineTarget target) {
    HapticFeedback.selectionClick();
    _draftExpiry?.cancel();
    _isDragging = true;
    _dragOriginX = _viewport!.timeToX(target.position);
    setState(() => _draft = _DragDraft(target, target.position));
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_isDragging) {
      _dragTo(details.localFocalPoint.dx);
    } else {
      _panAndZoom(details);
    }
  }

  void _dragTo(double x) {
    final target = _draft!.target;
    final wanted = _viewport!.xToTime(_dragOriginX + x - _gestureStartX);
    final allowed = switch (target) {
      LoopHandleTarget(:final loop, :final isStart) => LoopHandleTarget(
        moveLoopEdge(loop, wanted, _data.duration, isStart: isStart),
        isStart: isStart,
      ).position,
      _ => wanted,
    };
    if (allowed == _draft!.position) return;
    setState(() => _draft = _DragDraft(target, allowed));
  }

  void _panAndZoom(ScaleUpdateDetails details) {
    final next = _gestureViewport!.transformed(
      factor: details.pointerCount > 1 ? details.scale : 1,
      fromX: _gestureStartX,
      toX: details.localFocalPoint.dx,
    );
    if (next == _viewport) return;
    _pauseFollowing();
    setState(() => _viewport = next);
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_isDragging) {
      _finishDrag();
    } else if (details.pointerCount == 0) {
      _fling(details.velocity.pixelsPerSecond.dx);
    }
  }

  void _fling(double speed) {
    final viewport = _viewport!;
    if (viewport.isWhole || speed.abs() < _minFlingSpeed) return;
    _animateTo(
      viewport.transformed(fromX: 0, toX: speed * 0.25),
      duration: const Duration(milliseconds: 500),
      curve: Curves.decelerate,
    );
  }

  void _finishDrag() {
    final draft = _draft!;
    final current = _currentVersionOf(draft.target);
    _isDragging = false;
    if (current == null || current.position == draft.position) {
      setState(_discardDraft);
      return;
    }
    _draftExpiry = Timer(_maxWaitForOwner, () => setState(_discardDraft));
    setState(() {});
    _reportMove(current, draft.position);
  }

  void _reportMove(TimelineTarget target, Duration position) {
    switch (target) {
      case MarkerTarget(:final marker):
        _data.onMarkerMoved(marker.copyWith(position: position));
      case ChordTarget(:final chord):
        _data.onChordMoved(chord.copyWith(position: position));
      case LoopHandleTarget(:final loop, :final isStart):
        _data.onLoopChanged(_withLoopEdge(loop, position, isStart: isStart));
    }
  }

  void _onTap(Offset at, TimelineScene scene) => _data.onSeek(
    scene.hit(at.dx, at.dy)?.position ?? scene.viewport.xToTime(at.dx),
  );

  void _reportLongPress(TimelineTarget target) {
    switch (_currentVersionOf(target)) {
      case MarkerTarget(:final marker):
        _data.onMarkerLongPress(marker);
      case ChordTarget(:final chord):
        _data.onChordLongPress(chord);
      case LoopHandleTarget() || null:
        break;
    }
  }

  static TimelineTarget? _longPressTarget(TimelineScene scene, Offset at) {
    final target = scene.hit(at.dx, at.dy);
    return target is LoopHandleTarget ? null : target;
  }

  void _onLongPress(Offset at, TimelineScene scene) {
    final target = _longPressTarget(scene, at);
    if (target == null) return;
    Feedback.forLongPress(context);
    _reportLongPress(target);
  }

  Map<Type, GestureRecognizerFactory> _gestures(TimelineScene scene) => {
    TapGestureRecognizer:
        GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
          TapGestureRecognizer.new,
          (tap) => tap.onTapUp = (d) => _onTap(d.localPosition, scene),
        ),
    _SelectiveLongPressRecognizer:
        GestureRecognizerFactoryWithHandlers<_SelectiveLongPressRecognizer>(
          _SelectiveLongPressRecognizer.new,
          (press) => press
            ..canPressAt = ((at) => _longPressTarget(scene, at) != null)
            ..onLongPressStart = (d) => _onLongPress(d.localPosition, scene),
        ),
    ScaleGestureRecognizer:
        GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
          ScaleGestureRecognizer.new,
          (scale) => scale
            ..gestureSettings = const DeviceGestureSettings(touchSlop: 8)
            ..onStart = ((d) => _onScaleStart(d, scene))
            ..onUpdate = _onScaleUpdate
            ..onEnd = _onScaleEnd,
        ),
  };

  TimelineViewport _viewportFor(double width) =>
      _viewport?.adaptedTo(_data.duration, width) ??
      TimelineViewport.whole(_data.duration, width);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = constraints.hasBoundedHeight
          ? constraints.maxHeight
          : _defaultHeight;
      if (_data.duration <= Duration.zero) {
        return SizedBox(
          height: height,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: constraints.maxWidth,
                child: const _NotReady(),
              ),
            ),
          ),
        );
      }
      final canvasHeight = math.max(0.0, height - _controlsHeight);
      final viewport = _viewportFor(constraints.maxWidth);
      _viewport = viewport;
      return SizedBox(
        height: height,
        child: Column(
          children: [
            SizedBox(
              height: math.min(height, _controlsHeight),
              child: _buildControls(context, viewport),
            ),
            SizedBox(
              height: canvasHeight,
              child: _buildCanvas(context, _buildScene(viewport, canvasHeight)),
            ),
          ],
        ),
      );
    },
  );

  Widget _buildControls(BuildContext context, TimelineViewport viewport) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _isDragging
                  ? _DraggedTimeLabel(_draft!.position)
                  : _PositionLabel(_data),
            ),
          ),
        ),
        if (!viewport.isWhole)
          Expanded(
            flex: 4,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size.square(minTouchTarget),
                ),
                onPressed: _showWholeSong,
                icon: const Icon(Icons.zoom_out_map),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(l10n.timelineWholeSong),
                ),
              ),
            ),
          ),
        IconButton(
          constraints: const BoxConstraints.tightFor(
            width: minTouchTarget,
            height: minTouchTarget,
          ),
          tooltip: l10n.timelineZoomIn,
          onPressed: viewport.canZoomIn ? _zoomInOnPlayhead : null,
          icon: const Icon(Icons.zoom_in),
        ),
      ],
    );
  }

  Widget _buildCanvas(BuildContext context, TimelineScene scene) => Listener(
    onPointerDown: _onPointerDown,
    onPointerUp: _onPointerGone,
    onPointerCancel: _onPointerGone,
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: _gestures(scene),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _timelinePainter(context, scene)),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: PlayheadPainter(
                position: _data.position,
                viewport: scene.viewport,
                color: Theme.of(context).colorScheme.onSurface,
                outline: Theme.of(context).colorScheme.surface,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  TimelinePainter _timelinePainter(BuildContext context, TimelineScene scene) =>
      TimelinePainter(
        scene: scene,
        pendingLoopStart: _data.pendingLoopStart,
        dragged: _isDragging ? _draft?.target : null,
        theme: Theme.of(context),
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
        l10n: AppLocalizations.of(context),
        onSeek: _data.onSeek,
        onLongPress: _reportLongPress,
        onLoopChanged: _data.onLoopChanged,
      );
}

class _SelectiveLongPressRecognizer extends LongPressGestureRecognizer {
  bool Function(Offset localPosition)? canPressAt;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      (canPressAt?.call(event.localPosition) ?? false) &&
      super.isPointerAllowed(event);
}

class _DraggedTimeLabel extends StatelessWidget {
  const _DraggedTimeLabel(this.time);

  final Duration time;

  @override
  Widget build(BuildContext context) => Text(
    formatPreciseTime(AppLocalizations.of(context), time, 2),
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Theme.of(context).colorScheme.primary),
  );
}

class _PositionLabel extends StatelessWidget {
  const _PositionLabel(this.data);

  final PracticeTimeline data;

  static const _accessibleSeekStep = Duration(seconds: 5);

  Duration _clamped(Duration time) => clampTime(time, data.duration);
  void _seekBy(Duration delta) =>
      data.onSeek(_clamped(data.position.value + delta));

  @override
  Widget build(BuildContext context) => ValueSelector<Duration, int>(
    listenable: data.position,
    selector: (position) => _clamped(position).inSeconds,
    builder: (context, seconds) {
      final l10n = AppLocalizations.of(context);
      final now = Duration(seconds: seconds);
      final total = formatTime(data.duration);
      return Semantics(
        slider: true,
        label: l10n.timelinePositionLabel,
        value: l10n.timelinePositionValue(formatTime(now), total),
        increasedValue: formatTime(_clamped(now + _accessibleSeekStep)),
        decreasedValue: formatTime(_clamped(now - _accessibleSeekStep)),
        onIncrease: () => _seekBy(_accessibleSeekStep),
        onDecrease: () => _seekBy(-_accessibleSeekStep),
        excludeSemantics: true,
        child: Text(
          l10n.timelinePosition(formatTime(now), total),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    },
  );
}

class _NotReady extends StatelessWidget {
  const _NotReady();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).timelineNotReady,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
