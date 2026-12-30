import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the rider asked for crash detection.
///
/// **Off until they do.** It sends an SOS to other people without being told to,
/// so nobody may find out they had it by setting it off.
class CrashDetectionPreferences extends ChangeNotifier {
  CrashDetectionPreferences._(this._preferences, this._enabled);

  factory CrashDetectionPreferences.inMemory({bool enabled = defaultEnabled}) =>
      CrashDetectionPreferences._(null, enabled);

  static const preferenceKey = 'crash_detection_enabled_v1';
  static const defaultEnabled = false;

  final SharedPreferences? _preferences;
  bool _enabled;

  bool get enabled => _enabled;

  static Future<CrashDetectionPreferences> load() async {
    final preferences = await SharedPreferences.getInstance();
    return CrashDetectionPreferences._(
      preferences,
      preferences.getBool(preferenceKey) ?? defaultEnabled,
    );
  }

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
    await _preferences?.setBool(preferenceKey, value);
  }
}

/// One reading of how the phone is moving.
@immutable
class MotionSample {
  const MotionSample({
    required this.timestamp,
    required this.accelG,
    required this.speedMetersPerSecond,
  });

  final DateTime timestamp;

  /// Total acceleration in g. A phone at rest reads about 1.
  final double accelG;

  /// Speed over the ground. Negative or not a number means unknown, and the
  /// engine then goes on using the last speed it knew.
  ///
  /// **A stopped bike sends no location fixes**, because the location stream has
  /// a distance filter. Whoever feeds the engine has to turn that silence into a
  /// zero (see `stopped_speed_reading.dart`). Repeating the last fix instead
  /// leaves the bike "riding" for ever, and no crash is ever confirmed.
  final double speedMetersPerSecond;
}

@immutable
class CrashDetectionConfig {
  const CrashDetectionConfig({
    this.impactG = 4,
    this.ridingSpeed = 6,
    this.stoppedSpeed = 1,
    this.stillMaximumG = 2,
    this.ridingLookback = const Duration(seconds: 2),
    this.stopWindow = const Duration(seconds: 8),
    this.stillnessWindow = const Duration(seconds: 10),
    this.countdown = const Duration(seconds: 30),
    this.cancelCooldown = const Duration(seconds: 30),
  });

  /// Readings at or above this are an impact.
  final double impactG;

  /// Metres per second. An impact at less is a bike dropped in a car park.
  final double ridingSpeed;

  /// Metres per second. At or below this the bike has stopped.
  final double stoppedSpeed;

  /// A phone shaken harder than this is not lying still.
  final double stillMaximumG;

  /// How long before the impact the riding speed may have been seen. Location
  /// can already have caught up with the stop when the jolt is read.
  final Duration ridingLookback;

  /// How soon after the impact the bike must have stopped. A pothole does not
  /// stop it. Long enough for a slide from motorway speed and a late fix.
  final Duration stopWindow;

  /// How long the phone must then lie still.
  final Duration stillnessWindow;

  /// How long the rider has to say they are all right.
  final Duration countdown;

  /// How long nothing is detected after a cancel, so that picking the phone and
  /// the bike up does not start it again.
  final Duration cancelCooldown;

  /// Someone still moving about by now has got up.
  Duration get giveUpAfter => stopWindow + stillnessWindow * 3;
}

@immutable
sealed class CrashDetectionState {
  const CrashDetectionState();
}

class CrashIdle extends CrashDetectionState {
  const CrashIdle();
}

/// A jolt at speed, waiting to see whether the bike stops and stays stopped.
class CrashImpactDetected extends CrashDetectionState {
  const CrashImpactDetected();
}

class CrashCountdownActive extends CrashDetectionState {
  const CrashCountdownActive(this.remainingSeconds);

  final int remainingSeconds;

  @override
  bool operator ==(Object other) =>
      other is CrashCountdownActive &&
      other.remainingSeconds == remainingSeconds;

  @override
  int get hashCode => remainingSeconds.hashCode;
}

/// The SOS is due. Held until [CrashDetectionEngine.cancel] or
/// [CrashDetectionEngine.reset].
class CrashEscalated extends CrashDetectionState {
  const CrashEscalated();
}

/// Announced once as a cancel happens; the engine is idle straight afterwards.
class CrashCancelled extends CrashDetectionState {
  const CrashCancelled();
}

/// Decides that a rider has crashed, from motion alone.
///
/// Has no clock, timer or sensor of its own: time is whatever the samples and
/// [tick] say it is. Call [tick] once a second during the countdown, so that a
/// phone whose sensors died in the crash still sends the SOS.
///
/// Send the SOS from one place, when [state] becomes [CrashEscalated]. The
/// dialog's buttons only call [cancel] and [escalate], and both can be repeated
/// safely, so the dialog and [tick] reaching zero together sends one SOS.
class CrashDetectionEngine extends ChangeNotifier {
  CrashDetectionEngine({this.config = const CrashDetectionConfig()});

  final CrashDetectionConfig config;

  CrashDetectionState _state = const CrashIdle();
  CrashDetectionState get state => _state;

  /// Time as the engine has seen it pass. Only ever goes forwards, so setting
  /// the phone's clock back cannot stop a countdown.
  Duration _elapsed = Duration.zero;
  DateTime? _lastTimestamp;

  double? _speed;
  Duration? _lastRidingAt;
  Duration _impactAt = Duration.zero;
  bool _stopped = false;
  Duration? _stillSince;
  Duration _countdownEndsAt = Duration.zero;
  Duration? _cooldownEndsAt;

  bool get isCoolingDown {
    final endsAt = _cooldownEndsAt;
    return endsAt != null && _elapsed < endsAt;
  }

  void addSample(MotionSample sample) {
    _advanceTo(sample.timestamp);
    final reported = sample.speedMetersPerSecond;
    if (reported.isFinite && reported >= 0) _speed = reported;
    final speed = _speed;
    if (speed != null && speed >= config.ridingSpeed) _lastRidingAt = _elapsed;

    switch (_state) {
      case CrashIdle():
        if (!isCoolingDown && _isImpact(sample)) _beginImpact();
      case CrashImpactDetected():
        _confirm(sample, speed);
      case CrashCountdownActive():
        _updateCountdown();
      case CrashEscalated() || CrashCancelled():
        break;
    }
  }

  /// Moves time on without a reading.
  void tick(DateTime now) {
    _advanceTo(now);
    switch (_state) {
      case CrashCountdownActive():
        _updateCountdown();
      case CrashImpactDetected():
        if (_elapsed - _impactAt > config.giveUpAfter) _set(const CrashIdle());
      case CrashIdle() || CrashEscalated() || CrashCancelled():
        break;
    }
  }

  /// The rider is all right. Does nothing when there is nothing to cancel, so a
  /// stray call cannot start a cooldown and hide a real crash.
  void cancel() {
    if (_state is CrashIdle || _state is CrashCancelled) return;
    _cooldownEndsAt = _elapsed + config.cancelCooldown;
    _set(const CrashCancelled());
    _set(const CrashIdle());
  }

  /// Ends the countdown early, as if it had run out.
  void escalate() {
    if (_state is CrashCountdownActive) _set(const CrashEscalated());
  }

  /// Forgets everything, for the end of a ride or the setting being turned off.
  void reset() {
    _lastTimestamp = null;
    _speed = null;
    _lastRidingAt = null;
    _cooldownEndsAt = null;
    _set(const CrashIdle());
  }

  void _advanceTo(DateTime timestamp) {
    final last = _lastTimestamp;
    _lastTimestamp = timestamp;
    if (last != null && timestamp.isAfter(last)) {
      _elapsed += timestamp.difference(last);
    }
  }

  bool _isImpact(MotionSample sample) {
    final ridingAt = _lastRidingAt;
    return sample.accelG >= config.impactG &&
        ridingAt != null &&
        _elapsed - ridingAt <= config.ridingLookback;
  }

  void _beginImpact() {
    _impactAt = _elapsed;
    _stopped = false;
    _stillSince = null;
    _set(const CrashImpactDetected());
  }

  void _confirm(MotionSample sample, double? speed) {
    // A tumble is several impacts. The last one is where the stop is timed from.
    if (_isImpact(sample)) return _beginImpact();
    final sinceImpact = _elapsed - _impactAt;
    if (sinceImpact > config.giveUpAfter) return _set(const CrashIdle());

    final stoppedNow = speed != null && speed <= config.stoppedSpeed;
    if (!_stopped) {
      if (sinceImpact > config.stopWindow) return _set(const CrashIdle());
      _stopped = stoppedNow;
    } else if (speed != null && speed >= config.ridingSpeed) {
      return _set(const CrashIdle());
    }

    if (!stoppedNow || !(sample.accelG <= config.stillMaximumG)) {
      _stillSince = null;
      return;
    }
    final stillSince = _stillSince ??= _elapsed;
    if (_elapsed - stillSince >= config.stillnessWindow) {
      _countdownEndsAt = _elapsed + config.countdown;
      _updateCountdown();
    }
  }

  void _updateCountdown() {
    final remaining = _countdownEndsAt - _elapsed;
    _set(
      remaining <= Duration.zero
          ? const CrashEscalated()
          : CrashCountdownActive((remaining.inMilliseconds / 1000).ceil()),
    );
  }

  void _set(CrashDetectionState value) {
    if (_state == value) return;
    _state = value;
    notifyListeners();
  }
}
