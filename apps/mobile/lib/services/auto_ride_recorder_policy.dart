import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/imported_route.dart';

/// User-configurable policy settings for opt-in automatic ride recording.
///
/// Auto-recording is strictly **OFF by default** so a rider never unexpectedly
/// accumulates background GPS tracks without explicitly opting in.
class AutoRideRecorderSettings {
  const AutoRideRecorderSettings({
    this.enabled = false,
    this.minStartDistanceMeters = defaultMinStartDistanceMeters,
    this.stopIdleTimeout = defaultStopIdleTimeout,
    this.startSpeedMetersPerSecond = defaultStartSpeedMetersPerSecond,
    this.idleSpeedMetersPerSecond = defaultIdleSpeedMetersPerSecond,
  }) : assert(minStartDistanceMeters > 0),
       assert(startSpeedMetersPerSecond > 0),
       assert(idleSpeedMetersPerSecond >= 0);

  static const double defaultMinStartDistanceMeters = 1000.0;
  static const Duration defaultStopIdleTimeout = Duration(minutes: 10);

  /// ~10 mph (~16.2 km/h): fast enough to ignore walking the bike out of a
  /// garage while triggering promptly once pulling away on the road.
  static const double defaultStartSpeedMetersPerSecond = 4.5;

  /// Below 1.0 m/s (~2.2 mph) is treated as stationary (traffic lights / parked).
  static const double defaultIdleSpeedMetersPerSecond = 1.0;

  static const AutoRideRecorderSettings defaults = AutoRideRecorderSettings();

  final bool enabled;
  final double minStartDistanceMeters;
  final Duration stopIdleTimeout;
  final double startSpeedMetersPerSecond;
  final double idleSpeedMetersPerSecond;

  AutoRideRecorderSettings copyWith({
    bool? enabled,
    double? minStartDistanceMeters,
    Duration? stopIdleTimeout,
    double? startSpeedMetersPerSecond,
    double? idleSpeedMetersPerSecond,
  }) => AutoRideRecorderSettings(
    enabled: enabled ?? this.enabled,
    minStartDistanceMeters:
        minStartDistanceMeters ?? this.minStartDistanceMeters,
    stopIdleTimeout: stopIdleTimeout ?? this.stopIdleTimeout,
    startSpeedMetersPerSecond:
        startSpeedMetersPerSecond ?? this.startSpeedMetersPerSecond,
    idleSpeedMetersPerSecond:
        idleSpeedMetersPerSecond ?? this.idleSpeedMetersPerSecond,
  );

  @override
  bool operator ==(Object other) =>
      other is AutoRideRecorderSettings &&
      other.enabled == enabled &&
      other.minStartDistanceMeters == minStartDistanceMeters &&
      other.stopIdleTimeout == stopIdleTimeout &&
      other.startSpeedMetersPerSecond == startSpeedMetersPerSecond &&
      other.idleSpeedMetersPerSecond == idleSpeedMetersPerSecond;

  @override
  int get hashCode => Object.hash(
    enabled,
    minStartDistanceMeters,
    stopIdleTimeout,
    startSpeedMetersPerSecond,
    idleSpeedMetersPerSecond,
  );
}

/// [SharedPreferences]-backed persistence for [AutoRideRecorderSettings].
class AutoRideRecorderPreferences {
  const AutoRideRecorderPreferences(this._preferences);

  static const String enabledKey = 'auto_ride_recorder_enabled_v1';
  static const String minStartDistanceMetersKey =
      'auto_ride_recorder_min_start_distance_m_v1';
  static const String stopIdleTimeoutSecondsKey =
      'auto_ride_recorder_stop_idle_timeout_s_v1';

  final SharedPreferences _preferences;

  static Future<AutoRideRecorderPreferences> load() async =>
      AutoRideRecorderPreferences(await SharedPreferences.getInstance());

  AutoRideRecorderSettings read() {
    final enabled = _preferences.getBool(enabledKey) ?? false;
    final rawDistance = _preferences.getDouble(minStartDistanceMetersKey);
    final minDistance =
        rawDistance != null && rawDistance.isFinite && rawDistance > 0
        ? rawDistance
        : AutoRideRecorderSettings.defaultMinStartDistanceMeters;
    final rawIdleSeconds = _preferences.getInt(stopIdleTimeoutSecondsKey);
    final stopIdleTimeout = rawIdleSeconds != null && rawIdleSeconds > 0
        ? Duration(seconds: rawIdleSeconds)
        : AutoRideRecorderSettings.defaultStopIdleTimeout;

    return AutoRideRecorderSettings(
      enabled: enabled,
      minStartDistanceMeters: minDistance,
      stopIdleTimeout: stopIdleTimeout,
    );
  }

  Future<void> setEnabled(bool enabled) async {
    await _preferences.setBool(enabledKey, enabled);
  }

  Future<void> setMinStartDistanceMeters(double meters) async {
    if (!meters.isFinite || meters <= 0) {
      throw ArgumentError.value(
        meters,
        'meters',
        'Minimum start distance must be finite and positive.',
      );
    }
    await _preferences.setDouble(minStartDistanceMetersKey, meters);
  }

  Future<void> setStopIdleTimeout(Duration timeout) async {
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'Stop idle timeout must be positive.',
      );
    }
    await _preferences.setInt(stopIdleTimeoutSecondsKey, timeout.inSeconds);
  }

  Future<void> save(AutoRideRecorderSettings settings) async {
    await setEnabled(settings.enabled);
    await setMinStartDistanceMeters(settings.minStartDistanceMeters);
    await setStopIdleTimeout(settings.stopIdleTimeout);
  }

  Future<void> reset() async {
    await _preferences.remove(enabledKey);
    await _preferences.remove(minStartDistanceMetersKey);
    await _preferences.remove(stopIdleTimeoutSecondsKey);
  }
}

/// Lifecycle state of the automatic ride detector.
enum AutoRideRecorderState {
  idle,
  buffering,
  recording,
  paused,
  readyToFinalise,
}

/// Snapshot emitted after each GPS sample processed by
/// [AutoRideRecorderStateMachine].
class AutoRideRecorderUpdate {
  const AutoRideRecorderUpdate({
    required this.state,
    required this.promotedToRecording,
    required this.shouldFinalise,
    required this.recordedDistanceMeters,
    required this.backfilledStartPoints,
    required this.recordedPoints,
    this.idleDuration,
  });

  final AutoRideRecorderState state;

  /// True on the exact sample that crosses `minStartDistanceMeters` and
  /// promotes the buffered track into an active recording.
  final bool promotedToRecording;

  /// True once the rider has remained below `idleSpeedMetersPerSecond` for at
  /// least `stopIdleTimeout` after recording started.
  final bool shouldFinalise;

  final double recordedDistanceMeters;

  /// Buffered initial points emitted on promotion so the first kilometre is
  /// never lost. Empty on all other ticks.
  final List<GeoPoint> backfilledStartPoints;

  /// Full recorded track accumulated so far (empty until promoted).
  final List<GeoPoint> recordedPoints;

  /// How long the rider has been stationary while paused/readyToFinalise.
  final Duration? idleDuration;
}

/// Pure state machine deciding when opt-in auto-recording buffers, promotes,
/// pauses at traffic lights, and finalises a spontaneous ride.
class AutoRideRecorderStateMachine {
  AutoRideRecorderStateMachine({
    this._settings = AutoRideRecorderSettings.defaults,
    this._manualRecordingActive = false,
    this._groupRideActive = false,
  });

  AutoRideRecorderSettings _settings;
  bool _manualRecordingActive;
  bool _groupRideActive;

  AutoRideRecorderState _state = AutoRideRecorderState.idle;
  final List<GeoPoint> _buffer = <GeoPoint>[];
  final List<GeoPoint> _recordedPoints = <GeoPoint>[];
  double _bufferedDistanceMeters = 0;
  double _recordedDistanceMeters = 0;
  DateTime? _lastTimestampUtc;
  DateTime? _idleSinceUtc;
  DateTime? _bufferIdleSinceUtc;

  AutoRideRecorderSettings get settings => _settings;
  AutoRideRecorderState get state => _state;
  bool get manualRecordingActive => _manualRecordingActive;
  bool get groupRideActive => _groupRideActive;
  bool get isSuppressed =>
      !_settings.enabled || _manualRecordingActive || _groupRideActive;

  double get recordedDistanceMeters => _recordedDistanceMeters;
  List<GeoPoint> get recordedPoints => List.unmodifiable(_recordedPoints);
  List<GeoPoint> get bufferedPoints => List.unmodifiable(_buffer);

  void updateSettings(AutoRideRecorderSettings settings) {
    _settings = settings;
    if (!_settings.enabled) {
      reset();
    }
  }

  void setExternalSessionState({
    bool? manualRecordingActive,
    bool? groupRideActive,
  }) {
    if (manualRecordingActive != null) {
      _manualRecordingActive = manualRecordingActive;
    }
    if (groupRideActive != null) {
      _groupRideActive = groupRideActive;
    }
    if (_manualRecordingActive || _groupRideActive) {
      reset();
    }
  }

  /// Processes one live GPS sample and returns the resulting transition state.
  AutoRideRecorderUpdate onSample({
    required GeoPoint point,
    required double speedMetersPerSecond,
    required DateTime timestamp,
    bool? manualRecordingActive,
    bool? groupRideActive,
  }) {
    if (manualRecordingActive != null) {
      _manualRecordingActive = manualRecordingActive;
    }
    if (groupRideActive != null) {
      _groupRideActive = groupRideActive;
    }
    if (isSuppressed) {
      reset();
      return _snapshot();
    }

    final nowUtc = timestamp.toUtc();
    if (_lastTimestampUtc != null && nowUtc.isBefore(_lastTimestampUtc!)) {
      return _snapshot();
    }
    _lastTimestampUtc = nowUtc;

    final safeSpeed =
        speedMetersPerSecond.isFinite && speedMetersPerSecond > 0
        ? speedMetersPerSecond
        : 0.0;
    final stampedPoint = GeoPoint(
      latitude: point.latitude,
      longitude: point.longitude,
      elevationMeters: point.elevationMeters,
      recordedAt: nowUtc,
    );

    switch (_state) {
      case AutoRideRecorderState.idle:
        if (safeSpeed >= _settings.startSpeedMetersPerSecond) {
          _state = AutoRideRecorderState.buffering;
          _buffer
            ..clear()
            ..add(stampedPoint);
          _bufferedDistanceMeters = 0;
          _bufferIdleSinceUtc = null;
        }
        return _snapshot();

      case AutoRideRecorderState.buffering:
        if (_buffer.isNotEmpty) {
          _bufferedDistanceMeters += _haversineMeters(
            _buffer.last,
            stampedPoint,
          );
        }
        _buffer.add(stampedPoint);

        if (_bufferedDistanceMeters >= _settings.minStartDistanceMeters) {
          final backfilled = List<GeoPoint>.unmodifiable(_buffer);
          _recordedPoints
            ..clear()
            ..addAll(backfilled);
          _recordedDistanceMeters = _bufferedDistanceMeters;
          _buffer.clear();
          _bufferedDistanceMeters = 0;
          _bufferIdleSinceUtc = null;
          _idleSinceUtc = null;
          _state = AutoRideRecorderState.recording;
          return _snapshot(
            promotedToRecording: true,
            backfilledStartPoints: backfilled,
          );
        }

        if (safeSpeed < _settings.idleSpeedMetersPerSecond) {
          _bufferIdleSinceUtc ??= nowUtc;
          if (nowUtc.difference(_bufferIdleSinceUtc!) >=
              _settings.stopIdleTimeout) {
            // Rider stopped before reaching the minimum start distance; discard
            // the short rolling buffer so a car-park shunt is never promoted.
            reset();
          }
        } else {
          _bufferIdleSinceUtc = null;
        }
        return _snapshot();

      case AutoRideRecorderState.recording:
        if (_recordedPoints.isNotEmpty) {
          _recordedDistanceMeters += _haversineMeters(
            _recordedPoints.last,
            stampedPoint,
          );
        }
        _recordedPoints.add(stampedPoint);
        if (safeSpeed < _settings.idleSpeedMetersPerSecond) {
          _state = AutoRideRecorderState.paused;
          _idleSinceUtc = nowUtc;
        }
        return _snapshot(nowUtc: nowUtc);

      case AutoRideRecorderState.paused:
        if (safeSpeed >= _settings.idleSpeedMetersPerSecond) {
          if (_recordedPoints.isNotEmpty) {
            _recordedDistanceMeters += _haversineMeters(
              _recordedPoints.last,
              stampedPoint,
            );
          }
          _recordedPoints.add(stampedPoint);
          _idleSinceUtc = null;
          _state = AutoRideRecorderState.recording;
          return _snapshot();
        }
        _idleSinceUtc ??= nowUtc;
        final idle = nowUtc.difference(_idleSinceUtc!);
        if (idle >= _settings.stopIdleTimeout) {
          _state = AutoRideRecorderState.readyToFinalise;
        }
        return _snapshot(nowUtc: nowUtc);

      case AutoRideRecorderState.readyToFinalise:
        return _snapshot(nowUtc: nowUtc);
    }
  }

  /// Returns the completed recorded track (including backfilled start points)
  /// and resets the state machine back to [AutoRideRecorderState.idle].
  List<GeoPoint> consumeFinalisedTrack() {
    final track = List<GeoPoint>.unmodifiable(_recordedPoints);
    reset();
    return track;
  }

  void reset() {
    _state = AutoRideRecorderState.idle;
    _buffer.clear();
    _recordedPoints.clear();
    _bufferedDistanceMeters = 0;
    _recordedDistanceMeters = 0;
    _lastTimestampUtc = null;
    _idleSinceUtc = null;
    _bufferIdleSinceUtc = null;
  }

  AutoRideRecorderUpdate _snapshot({
    bool promotedToRecording = false,
    List<GeoPoint> backfilledStartPoints = const [],
    DateTime? nowUtc,
  }) {
    final Duration? idleDuration =
        (_state == AutoRideRecorderState.paused ||
                _state == AutoRideRecorderState.readyToFinalise) &&
            _idleSinceUtc != null &&
            nowUtc != null
        ? nowUtc.difference(_idleSinceUtc!)
        : null;
    return AutoRideRecorderUpdate(
      state: _state,
      promotedToRecording: promotedToRecording,
      shouldFinalise: _state == AutoRideRecorderState.readyToFinalise,
      recordedDistanceMeters: _recordedDistanceMeters,
      backfilledStartPoints: backfilledStartPoints,
      recordedPoints: List.unmodifiable(_recordedPoints),
      idleDuration: idleDuration,
    );
  }
}

double _haversineMeters(GeoPoint first, GeoPoint second) {
  const earthRadiusMeters = 6371008.8;
  const toRadians = math.pi / 180;
  final lat1 = first.latitude * toRadians;
  final lat2 = second.latitude * toRadians;
  final dLat = lat2 - lat1;
  final dLon = (((second.longitude - first.longitude + 540) % 360) - 180) *
      toRadians;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}
