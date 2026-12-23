import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'drag_bubble_painter.dart';
import 'text_painter_cache.dart';
import 'timeline_controls.dart';
import 'timeline_geometry.dart';
import 'timeline_input.dart';
import 'timeline_painters.dart';
import 'timeline_scroller.dart';
import 'timeline_style.dart';

class TimelineSurface extends StatefulWidget {
  const TimelineSurface({
    super.key,
    required this.data,
    required this.createScroller,
  });

  final TimelineInput data;
  final TimelineScrollerFactory createScroller;

  @override
  State<TimelineSurface> createState() => _TimelineSurfaceState();
}

class _TimelineSurfaceState extends State<TimelineSurface>
    with TickerProviderStateMixin {
  static const _controlsHeight = minTouchTarget;
  static const _defaultHeight = 196.0;
  static const _maxWaitForOwner = Duration(seconds: 1);
  static const _staleSemanticsDistance = 24.0;

  late final TimelineScroller _scroller;
  final _texts = TextPainterCache();
  late TimelineView _builtView = _scroller.view.value;
  late TimelineScene _scene;
  bool _isSemanticsRefreshScheduled = false;

  DragDraft? _draft;
  bool _isDragging = false;
  Offset _dragOrigin = Offset.zero;
  Timer? _draftExpiry;

  int _pointerCount = 0;
  bool _isMultiTouchSequence = false;
  Offset? _firstPointerDown;
  Offset _gestureStart = Offset.zero;

  TimelineInput get _data => widget.data;
  TimelineView get _view => _scroller.view.value;

  @override
  void initState() {
    super.initState();
    _scroller = widget.createScroller(this);
    _scroller.view.addListener(_refreshStaleSemantics);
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
  void didUpdateWidget(TimelineSurface old) {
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
        _builtView.distanceTo(_view) <= _staleSemanticsDistance) {
      return;
    }
    _isSemanticsRefreshScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isSemanticsRefreshScheduled = false;
      if (mounted) setState(() {});
    });
  }

  bool get _ownerAnsweredDraft {
    final target = _draft?.target;
    return target != null &&
        _data.currentVersionOf(target)?.position != target.position;
  }

  void _discardDraft() {
    _draftExpiry?.cancel();
    _draft = null;
  }

  TimelineScene _buildScene(TimelineStyle style) {
    final draft = _draft;
    final markers = draft?.applyToMarkers(_data.markers) ?? _data.markers;
    final loop = _data.loop;
    return TimelineScene(
      viewport: _view.visibleRows.first.viewport,
      layout: TimelineLayout(_view.visibleRows.first.height),
      markers: markers,
      chords: draft?.applyToChords(_data.chords) ?? _data.chords,
      loop: resolveBoundLoop(draft?.applyToLoop(loop) ?? loop, markers),
      measureLabel: style.measureMarkerLabel,
    );
  }

  T _inRowNear<T>(
    Offset at,
    T Function(TimelineScene scene, double x, double y) read,
  ) {
    final row = _view.rowNear(at.dy);
    return read(_scene.withViewport(row.viewport), at.dx, at.dy - row.top);
  }

  TimelineTarget? _hit(Offset at) =>
      _inRowNear(at, (scene, x, y) => scene.hit(x, y));

  TimelineTarget? _hitForDrag(Offset at) =>
      _inRowNear(at, (scene, x, y) => scene.hitForDrag(x, y));

  Duration _timeAt(Offset at) => _view.rowNear(at.dy).viewport.xToTime(at.dx);

  Offset _placeOf(TimelineTarget target) {
    final row = _view.rowOf(target.position);
    return Offset(
      row.viewport.timeToX(target.position),
      row.top + row.height / 2,
    );
  }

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
    _gestureStart = details.localFocalPoint;
    final down = _firstPointerDown;
    if (_isMultiTouchSequence || down == null) return;
    final target = _hitForDrag(down);
    if (target != null) _startDrag(target);
  }

  void _startDrag(TimelineTarget target) {
    HapticFeedback.selectionClick();
    _draftExpiry?.cancel();
    _isDragging = true;
    _dragOrigin = _placeOf(target);
    setState(() => _draft = DragDraft(target, target.position));
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final at = details.localFocalPoint;
    if (_isDragging) {
      _dragTo(at);
    } else if (details.pointerCount > 1) {
      _scroller.zoom(details.scale, _gestureStart, at);
    } else {
      _scroller.pan(_gestureStart, at);
    }
  }

  void _dragTo(Offset at) {
    final target = _draft!.target;
    final wanted = _timeAt(_dragOrigin + at - _gestureStart);
    final allowed = switch (target) {
      LoopHandleTarget(:final loop, :final isStart) => LoopHandleTarget(
        moveLoopEdge(loop, wanted, _data.duration, isStart: isStart),
        isStart: isStart,
      ).position,
      _ => wanted,
    };
    if (allowed == _draft!.position) return;
    setState(() => _draft = DragDraft(target, allowed));
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_isDragging) {
      _finishDrag();
    } else if (details.pointerCount == 0) {
      _scroller.fling(details.velocity.pixelsPerSecond);
    }
  }

  void _finishDrag() {
    final draft = _draft!;
    final current = _data.currentVersionOf(draft.target);
    _isDragging = false;
    if (current == null || current.position == draft.position) {
      setState(_discardDraft);
      return;
    }
    _draftExpiry = Timer(_maxWaitForOwner, () => setState(_discardDraft));
    setState(() {});
    _data.reportMove(current, draft.position);
  }

  void _onTap(Offset at) => _data.onSeek(_hit(at)?.position ?? _timeAt(at));

  TimelineTarget? _longPressTarget(Offset at) {
    final target = _hit(at);
    return target is LoopHandleTarget ? null : target;
  }

  void _onLongPress(Offset at) {
    final target = _longPressTarget(at);
    if (target == null) return;
    Feedback.forLongPress(context);
    _data.reportLongPress(target);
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
      _scroller.resize(
        _data.duration,
        Size(constraints.maxWidth, canvasHeight),
      );
      _builtView = _view;
      final style = _styleOf(context);
      _scene = _buildScene(style);
      return SizedBox(
        height: height,
        child: Column(
          children: [
            SizedBox(
              height: math.min(height, _controlsHeight),
              child: _buildControls(),
            ),
            SizedBox(height: canvasHeight, child: _buildCanvas(style)),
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

  Widget _buildCanvas(TimelineStyle style) => Listener(
    onPointerDown: _onPointerDown,
    onPointerUp: _onPointerGone,
    onPointerCancel: _onPointerGone,
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: _gestures(),
      child: _buildLayers(style, _timelinePainter(style)),
    ),
  );

  Widget _buildLayers(TimelineStyle style, TimelinePainter timeline) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(child: CustomPaint(painter: timeline)),
      RepaintBoundary(
        child: CustomPaint(
          painter: PlayheadPainter(
            position: _scroller.playhead,
            view: _scroller.view,
            pendingLoopStart: _data.pendingLoopStart,
            colors: style.theme.colorScheme,
          ),
        ),
      ),
      if (_isDragging)
        IgnorePointer(
          child: CustomPaint(
            painter: DragBubblePainter(
              timeline: timeline,
              time: _draft!.position,
            ),
          ),
        ),
    ],
  );

  TimelineStyle _styleOf(BuildContext context) => TimelineStyle(
    theme: Theme.of(context),
    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
    l10n: AppLocalizations.of(context),
    texts: _texts,
  );

  TimelinePainter _timelinePainter(TimelineStyle style) => TimelinePainter(
    content: _scene,
    view: _scroller.view,
    pendingLoopStart: _data.pendingLoopStart,
    dragged: _isDragging ? _draft?.target : null,
    style: style,
    onSeek: _data.onSeek,
    onLongPress: _data.reportLongPress,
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
