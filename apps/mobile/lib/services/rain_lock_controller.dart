import 'package:flutter/foundation.dart';

/// Whether the map is ignoring touches because the screen is wet.
///
/// Never saved: a ride that starts with a map that does not respond, because of
/// rain last week, looks broken.
class RainLockController extends ChangeNotifier {
  RainLockController({this.unlockWhenRideEnds = true});

  /// Whether [handleRideEnded] releases the lock.
  final bool unlockWhenRideEnds;

  bool _locked = false;

  bool get locked => _locked;

  void lock() => _setLocked(true);

  void unlock() => _setLocked(false);

  void toggle() => _setLocked(!_locked);

  void handleRideEnded() {
    if (unlockWhenRideEnds) unlock();
  }

  void _setLocked(bool value) {
    if (_locked == value) return;
    _locked = value;
    notifyListeners();
  }
}
