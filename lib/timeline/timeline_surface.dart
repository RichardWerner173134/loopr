import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'drag_painter.dart';
import 'playhead_painter.dart';
import 'return_to_playhead_button.dart';
import 'sheet_scroller.dart';
import 'sheet_viewport.dart';
import 'text_painter_cache.dart';
import 'sheet_timeline_controller.dart';
import 'timeline_controls.dart';
import 'timeline_geometry.dart';
import 'timeline_input.dart';
import 'timeline_painter.dart';
import 'timeline_scene.dart';
import 'timeline_style.dart';

class TimelineSurface extends StatefulWidget {
  const TimelineSurface({super.key, required this.data, this.controller});

  final SheetTimelineController? controller;
  final TimelineInput data;

  @override
  State<TimelineSurface> createState() => _TimelineSurfaceState();
}

class _TimelineSurfaceState extends State<TimelineSurface>
    with TickerProviderStateMixin {
  static const _defaultHeight = 336.0;
  static const _maxWaitForOwner = Duration(seconds: 1);
  static const _staleSemanticsDistance = 24.0;

  late final SheetScroller _scroller;
  final _ownController = SheetTimelineController();
  final _texts = TextPainterCache();
  late SheetViewport _builtView = _scroller.view.value;
  late TimelineScene _scene;
  bool _isSemanticsRefreshScheduled = false;

  DragDraft? _draft;
  bool _isDragging = false;
  double _grabOffset = 0;
  Timer? _draftExpiry;

  int _pointerCount = 0;
  bool _isMultiTouchSequence = false;
  Offset? _firstPointerDown;
  Offset _gestureStart = Offset.zero;

  TimelineInput get _data => widget.data;
  SheetTimelineController get _controller =>
      widget.controller ?? _ownController;
  SheetViewport get _view => _scroller.view.value;

  @override
  void initState() {
    super.initState();
    _scroller = SheetScroller(this);
    _scroller.view.addListener(_refreshStaleSemantics);
    _data.position.addListener(_reportPosition);
    _reportPosition();
    _scroller.setPlaying(_data.isPlaying);
    _controller.attach(_scroller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scroller.animationsEnabled = !MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(TimelineSurface old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownController).detach(_scroller);
      _controller.attach(_scroller);
    }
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
    _controller.detach(_scroller);
    _ownController.dispose();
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
      markers: markers,
      chords: draft?.applyToChords(_data.chords) ?? _data.chords,
      loop: resolveBoundLoop(draft?.applyToLoop(loop) ?? loop, markers),
      measureLabel: style.measureSign,
    );
  }

  T _inRowNear<T>(Offset at, T Function(TimelineScene scene, Offset at) read) {
    final row = _view.rowNear(at.dy);
    return read(_scene.withViewport(row.viewport), at.translate(0, -row.top));
  }

  TimelineTarget? _hit(Offset at) =>
      _inRowNear(at, (scene, at) => scene.hit(at));

  TimelineTarget? _hitForDrag(Offset at) =>
      _inRowNear(at, (scene, at) => scene.hitForDrag(at));

  Duration _timeAt(Offset at) => _view.rowNear(at.dy).viewport.xToTime(at.dx);

  void _onPointerDown(PointerDownEvent event) {
    _pointerCount++;
    _isMultiTouchSequence = _pointerCount > 1;
    if (_isMultiTouchSequence) return;
    _firstPointerDown = event.localPosition;
    _scroller.hold();
  }

  void _onPointerGone(PointerEvent event) {
    _pointerCount = math.max(0, _pointerCount - 1);
    if (_pointerCount == 0) _scroller.release();
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureStart = details.localFocalPoint;
    final down = _firstPointerDown;
    final target = _isMultiTouchSequence || down == null
        ? null
        : _hitForDrag(down);
    if (target == null) {
      _scroller.startGesture();
    } else {
      _startDrag(target, _gestureStart);
    }
  }

  void _startDrag(TimelineTarget target, Offset at) {
    HapticFeedback.selectionClick();
    _draftExpiry?.cancel();
    _isDragging = true;
    final row = _view.rowNear(at.dy);
    _grabOffset = row.viewport.timeToX(target.position) - at.dx;
    _showDraft(DragDraft(target, target.position));
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final at = details.localFocalPoint;
    if (_isDragging) {
      _dragTo(at);
    } else if (details.pointerCount > 1) {
      _scroller.zoom(details.scale, _gestureStart);
    } else {
      _scroller.pan(_gestureStart, at);
    }
  }

  void _dragTo(Offset at) {
    final target = _draft!.target;
    final row = _view.rowNear(at.dy);
    final wanted = _timeInRow(row, at.dx + _grabOffset, target);
    final allowed = switch (target) {
      LoopHandleTarget(:final loop, :final isStart) => LoopHandleTarget(
        moveLoopEdge(loop, wanted, _data.duration, isStart: isStart),
        isStart: isStart,
      ).position,
      _ => wanted,
    };
    if (allowed == _draft!.position) return;
    _showDraft(DragDraft(target, allowed));
  }

  void _showDraft(DragDraft draft) {
    setState(() => _draft = draft);
    _controller.showDraggedTime(draft.position);
  }

  Duration _timeInRow(TimelineRow row, double x, TimelineTarget target) {
    final time = row.viewport.xToTime(x);
    final span = row.viewport.span;
    final endsRow = target is LoopHandleTarget && !target.isStart;
    final staysInRow = endsRow || time < span.to || time >= _data.duration;
    return staysInRow ? time : span.to - const Duration(milliseconds: 1);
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
    _controller.showDraggedTime(null);
    if (current == null || current.position == draft.position) {
      setState(_discardDraft);
      return;
    }
    _draftExpiry = Timer(_maxWaitForOwner, () => setState(_discardDraft));
    setState(() {});
    _data.reportMove(current, draft.position);
  }

  void _onTap(Offset at) => _data.onSeek(_hit(at)?.position ?? _timeAt(at));

  TimelineTarget? _longPressTarget(Offset at) =>
      _inRowNear(at, (scene, at) => scene.hitForLongPress(at));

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
      final controlsHeight = widget.controller == null
          ? math.min(height, TimelineControls.height)
          : 0.0;
      final canvasHeight = height - controlsHeight;
      _scroller.resize(
        _data.duration,
        Size(constraints.maxWidth, canvasHeight),
        chordSeconds: typicalChordSeconds(_data.chords),
      );
      _builtView = _view;
      final style = _styleOf(context);
      _scene = _buildScene(style);
      return SizedBox(
        height: height,
        child: Column(
          children: [
            if (widget.controller == null)
              SizedBox(
                height: controlsHeight,
                child: TimelineControls(
                  scroller: _scroller,
                  controller: _controller,
                  data: _data,
                ),
              ),
            SizedBox(
              height: canvasHeight,
              child: widget.controller == null
                  ? _buildCanvas(style)
                  : _withReturnButton(_buildCanvas(style)),
            ),
          ],
        ),
      );
    },
  );

  Widget _withReturnButton(Widget canvas) => Stack(
    fit: StackFit.expand,
    children: [
      canvas,
      Align(
        alignment: Alignment.bottomCenter,
        child: ReturnToPlayheadButton(
          scroller: _scroller,
          isPlaying: _data.isPlaying,
        ),
      ),
    ],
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
            chords: _scene.chords,
            style: style,
          ),
        ),
      ),
      if (_isDragging)
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: DragPainter(
                drag: _draft!,
                content: _scene,
                view: _scroller.view,
                style: style,
              ),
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
    drag: _isDragging ? _draft : null,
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
