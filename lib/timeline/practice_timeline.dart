import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../l10n/app_localizations.dart';
import 'text_painter_cache.dart';
import 'timeline_controls.dart';
import 'timeline_geometry.dart';
import 'timeline_painters.dart';
import 'timeline_scroller.dart';

class PracticeTimeline extends StatelessWidget {
  const PracticeTimeline({
    super.key,
    required this.duration,
    required this.position,
    required this.isPlaying,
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
  final bool isPlaying;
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
    with TickerProviderStateMixin {
  static const _controlsHeight = minTouchTarget;
  static const _defaultHeight = 196.0;
  static const _maxWaitForOwner = Duration(seconds: 1);
  static const _staleSemanticsDistance = 24.0;

  late final TimelineScroller _scroller;
  final _texts = TextPainterCache();
  late TimelineScene _builtScene = _buildScene(_scroller.viewport.value, 0);
  bool _isSemanticsRefreshScheduled = false;

  _DragDraft? _draft;
  bool _isDragging = false;
  double _dragOriginX = 0;
  Timer? _draftExpiry;

  int _pointerCount = 0;
  bool _isMultiTouchSequence = false;
  Offset? _firstPointerDown;
  double _gestureStartX = 0;

  PracticeTimeline get _data => widget.data;
  TimelineScene get _scene =>
      _builtScene.withViewport(_scroller.viewport.value);

  @override
  void initState() {
    super.initState();
    _scroller = TimelineScroller(this);
    _scroller.viewport.addListener(_refreshStaleSemantics);
    _data.position.addListener(_reportPosition);
    _reportPosition();
    _scroller.setPlaying(_data.isPlaying);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scroller.animationsEnabled = !MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(_TimelineView old) {
    super.didUpdateWidget(old);
    if (old.data.position != _data.position) {
      old.data.position.removeListener(_reportPosition);
      _data.position.addListener(_reportPosition);
      _reportPosition();
    }
    _scroller.setPlaying(_data.isPlaying);
    if (!_isDragging && _ownerAnsweredDraft) _discardDraft();
  }

  @override
  void dispose() {
    _data.position.removeListener(_reportPosition);
    _draftExpiry?.cancel();
    _scroller.dispose();
    _texts.clear();
    super.dispose();
  }

  void _reportPosition() => _scroller.reportPosition(_data.position.value);

  void _refreshStaleSemantics() {
    if (_isSemanticsRefreshScheduled ||
        !SemanticsBinding.instance.semanticsEnabled ||
        !_hasMovedSinceBuild) {
      return;
    }
    _isSemanticsRefreshScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isSemanticsRefreshScheduled = false;
      if (mounted) setState(() {});
    });
  }

  bool get _hasMovedSinceBuild {
    final built = _builtScene.viewport;
    final now = _scroller.viewport.value;
    final middle = built.xToTime(built.centerX);
    return built.pixelsPerMicrosecond != now.pixelsPerMicrosecond ||
        (built.timeToX(middle) - now.timeToX(middle)).abs() >
            _staleSemanticsDistance;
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

  void _onPointerDown(PointerDownEvent event) {
    _pointerCount++;
    _isMultiTouchSequence = _pointerCount > 1;
    if (_isMultiTouchSequence) {
      if (!_isDragging) _scroller.prepareZoom();
      return;
    }
    _firstPointerDown = event.localPosition;
    _scroller.hold();
  }

  void _onPointerGone(PointerEvent event) {
    _pointerCount = math.max(0, _pointerCount - 1);
    if (_pointerCount == 0) _scroller.release();
  }

  void _onScaleStart(ScaleStartDetails details) {
    _scroller.startGesture();
    _gestureStartX = details.localFocalPoint.dx;
    final down = _firstPointerDown;
    if (_isMultiTouchSequence || down == null) return;
    final target = _scene.hitForDrag(down.dx, down.dy);
    if (target != null) _startDrag(target);
  }

  void _startDrag(TimelineTarget target) {
    HapticFeedback.selectionClick();
    _draftExpiry?.cancel();
    _isDragging = true;
    _dragOriginX = _scene.viewport.timeToX(target.position);
    setState(() => _draft = _DragDraft(target, target.position));
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final x = details.localFocalPoint.dx;
    if (_isDragging) {
      _dragTo(x);
    } else if (details.pointerCount > 1) {
      _scroller.zoom(details.scale, fromX: _gestureStartX, toX: x);
    } else {
      _scroller.pan(fromX: _gestureStartX, toX: x);
    }
  }

  void _dragTo(double x) {
    final target = _draft!.target;
    final wanted = _scene.viewport.xToTime(_dragOriginX + x - _gestureStartX);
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

  void _onScaleEnd(ScaleEndDetails details) {
    if (_isDragging) {
      _finishDrag();
    } else if (details.pointerCount == 0) {
      _scroller.fling(details.velocity.pixelsPerSecond.dx);
    }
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

  void _onTap(Offset at) {
    final scene = _scene;
    _data.onSeek(
      scene.hit(at.dx, at.dy)?.position ?? scene.viewport.xToTime(at.dx),
    );
  }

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

  TimelineTarget? _longPressTarget(Offset at) {
    final target = _scene.hit(at.dx, at.dy);
    return target is LoopHandleTarget ? null : target;
  }

  void _onLongPress(Offset at) {
    final target = _longPressTarget(at);
    if (target == null) return;
    Feedback.forLongPress(context);
    _reportLongPress(target);
  }

  Map<Type, GestureRecognizerFactory> _gestures() => {
    TapGestureRecognizer:
        GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
          TapGestureRecognizer.new,
          (tap) => tap.onTapUp = (d) => _onTap(d.localPosition),
        ),
    _SelectiveLongPressRecognizer:
        GestureRecognizerFactoryWithHandlers<_SelectiveLongPressRecognizer>(
          _SelectiveLongPressRecognizer.new,
          (press) => press
            ..canPressAt = ((at) => _longPressTarget(at) != null)
            ..onLongPressStart = (d) => _onLongPress(d.localPosition),
        ),
    ScaleGestureRecognizer:
        GestureRecognizerFactoryWithHandlers<ScaleGestureRecognizer>(
          ScaleGestureRecognizer.new,
          (scale) => scale
            ..gestureSettings = const DeviceGestureSettings(touchSlop: 8)
            ..onStart = _onScaleStart
            ..onUpdate = _onScaleUpdate
            ..onEnd = _onScaleEnd,
        ),
  };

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
      _scroller.resize(_data.duration, constraints.maxWidth);
      _builtScene = _buildScene(_scroller.viewport.value, canvasHeight);
      return SizedBox(
        height: height,
        child: Column(
          children: [
            SizedBox(
              height: math.min(height, _controlsHeight),
              child: _buildControls(),
            ),
            SizedBox(height: canvasHeight, child: _buildCanvas(context)),
          ],
        ),
      );
    },
  );

  Widget _buildControls() => TimelineControls(
    scroller: _scroller,
    duration: _data.duration,
    position: _data.position,
    isPlaying: _data.isPlaying,
    draggedTime: _isDragging ? _draft?.position : null,
    onSeek: _data.onSeek,
  );

  Widget _buildCanvas(BuildContext context) => Listener(
    onPointerDown: _onPointerDown,
    onPointerUp: _onPointerGone,
    onPointerCancel: _onPointerGone,
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: _gestures(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: _timelinePainter(context)),
          ),
          RepaintBoundary(
            child: CustomPaint(
              painter: PlayheadPainter(
                position: _scroller.playhead,
                viewport: _scroller.viewport,
                color: Theme.of(context).colorScheme.onSurface,
                outline: Theme.of(context).colorScheme.surface,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  TimelinePainter _timelinePainter(BuildContext context) => TimelinePainter(
    scene: _builtScene,
    viewport: _scroller.viewport,
    texts: _texts,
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
