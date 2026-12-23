import 'media_file_access.dart';

class ScreenWake {
  ScreenWake(this._setKeepScreenOn);

  static final ScreenWake device = ScreenWake(
    (enabled) => mediaChannel.invokeMethod<void>('setKeepScreenOn', {
      'enabled': enabled,
    }),
  );

  final Future<void> Function(bool enabled) _setKeepScreenOn;
  final Set<Object> _holders = {};

  void hold(Object holder) {
    final wasUnused = _holders.isEmpty;
    if (_holders.add(holder) && wasUnused) _setKeepScreenOn(true).ignore();
  }

  void release(Object holder) {
    if (_holders.remove(holder) && _holders.isEmpty) {
      _setKeepScreenOn(false).ignore();
    }
  }
}
