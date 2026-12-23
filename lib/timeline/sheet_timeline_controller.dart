import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'sheet_scroller.dart';

class SheetTimelineController extends ChangeNotifier {
  SheetScroller? _scroller;
  Duration? _draggedTime;
  bool _isZoomedIn = false;
  bool _canZoom = false;
  bool _isNotificationPending = false;
  bool _isDisposed = false;

  Duration? get draggedTime => _draggedTime;
  bool get isZoomedIn => _isZoomedIn;
  bool get canZoom => _canZoom;

  void toggleZoom() =>
      _isZoomedIn ? _scroller?.showWholeSong() : _scroller?.zoomIn();

  void attach(SheetScroller scroller) {
    _scroller?.view.removeListener(_readZoom);
    _scroller = scroller..view.addListener(_readZoom);
    _readZoom();
  }

  void detach(SheetScroller scroller) {
    if (_scroller != scroller) return;
    scroller.view.removeListener(_readZoom);
    _scroller = null;
    _draggedTime = null;
    _readZoom();
  }

  void showDraggedTime(Duration? time) {
    if (time == _draggedTime) return;
    _draggedTime = time;
    _notifyWhenAllowed();
  }

  void _readZoom() {
    final view = _scroller?.view.value;
    final isZoomedIn = view != null && view.isZoomedIn;
    final canZoom = isZoomedIn || (view != null && view.canZoomIn);
    if (isZoomedIn == _isZoomedIn && canZoom == _canZoom) return;
    _isZoomedIn = isZoomedIn;
    _canZoom = canZoom;
    _notifyWhenAllowed();
  }

  void _notifyWhenAllowed() {
    if (_isDisposed || _isNotificationPending) return;
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      notifyListeners();
      return;
    }
    _isNotificationPending = true;
    scheduler.addPostFrameCallback((_) {
      _isNotificationPending = false;
      if (!_isDisposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _scroller?.view.removeListener(_readZoom);
    _scroller = null;
    super.dispose();
  }
}
