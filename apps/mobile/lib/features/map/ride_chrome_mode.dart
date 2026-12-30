/// Which controls the ride map may draw, decided by what the rider is doing.
///
/// Pure Dart on purpose: no widgets, no clock and no GPS of its own, so every
/// rule here is tested directly and the map only has to obey the answer.
library;

/// What the rider is doing, as far as the map's chrome is concerned.
enum RideChromeMode {
  /// No ride: the map is being browsed.
  freeRoam,

  /// A ride exists and has not been started.
  preStart,

  /// Under way and moving.
  moving,

  /// Under way and at a standstill.
  stopped,
}

/// Turns speed samples into a [RideChromeMode] without flickering.
///
/// A speed has to stay on the other side of [movingSpeedThreshold] for a while
/// before the mode changes, so creeping forward at lights or one bad GPS sample
/// does not swap the controls under a rider's hand.
///
/// Motion is tracked in every phase, so a ride started on the move is
/// [RideChromeMode.moving] at once.
class RideChromeStateMachine {
  RideChromeStateMachine({
    this.movingSpeedThreshold = 2.5,
    this.movingAfter = const Duration(seconds: 5),
    this.stoppedAfter = const Duration(seconds: 4),
  });

  final double movingSpeedThreshold;
  final Duration movingAfter;
  final Duration stoppedAfter;

  bool _moving = false;
  bool _hasRide = false;
  bool _rideStarted = false;

  /// When the speed first crossed to the other side of the threshold, or null
  /// while it agrees with [_moving].
  DateTime? _crossedAt;

  /// Whether the bike is moving, ride or no ride: Free Roam is one mode, and a
  /// rider following a route through it is still a rider on the move.
  bool get isMoving => _moving;

  RideChromeMode get mode => !_hasRide
      ? RideChromeMode.freeRoam
      : !_rideStarted
      ? RideChromeMode.preStart
      : _moving
      ? RideChromeMode.moving
      : RideChromeMode.stopped;

  /// Feeds one sample in and returns the resulting mode.
  ///
  /// An unknown speed (null, negative as iOS reports it, or not finite) proves
  /// nothing either way: the mode is held and any pending change starts over.
  RideChromeMode update({
    required DateTime at,
    required double? speedMetersPerSecond,
    required bool hasRide,
    required bool rideStarted,
  }) {
    _hasRide = hasRide;
    _rideStarted = rideStarted;
    final speed = speedMetersPerSecond;
    if (speed == null || !speed.isFinite || speed < 0) {
      _crossedAt = null;
      return mode;
    }
    if ((speed >= movingSpeedThreshold) == _moving) {
      _crossedAt = null;
      return mode;
    }
    final crossedAt = _crossedAt;
    // A clock set backwards restarts the wait rather than stretching it.
    if (crossedAt == null || at.isBefore(crossedAt)) _crossedAt = at;
    return tick(at);
  }

  /// Applies a pending change that has now lasted long enough.
  ///
  /// A phone at a standstill may stop delivering fixes, so the last sample can
  /// be the only slow one there is. Call this from a timer set for
  /// [timeUntilChange].
  RideChromeMode tick(DateTime now) {
    final remaining = timeUntilChange(now);
    if (remaining != null && remaining <= Duration.zero) {
      _moving = !_moving;
      _crossedAt = null;
    }
    return mode;
  }

  /// How long until [tick] would change the motion state if no further sample
  /// arrives, or null when no change is pending.
  Duration? timeUntilChange(DateTime now) {
    final crossedAt = _crossedAt;
    if (crossedAt == null) return null;
    return (_moving ? stoppedAfter : movingAfter) - now.difference(crossedAt);
  }
}

/// The chrome budget for one mode.
///
/// A `true` here is permission, not a promise: the map still needs the callback
/// or the data behind a control before it can draw it.
class RideChromeVisibility {
  const RideChromeVisibility({
    required this.showLeaveButton,
    required this.showInAppClock,
    required this.showSpeedLimitSetupChip,
    required this.showDefaultMiniMap,
    required this.showCompass,
    required this.showSaveCurrentSpot,
    required this.showCompactMergedStatusStrip,
    required this.showSosButton,
    required this.showReportButton,
    required this.showTellGroupButton,
    required this.showPreStartBar,
    required this.showEmptyRouteOverlayCard,
  });

  /// [userPinnedMiniMap] is the rider's explicit choice to see the overview and
  /// outranks the default in every ride mode.
  factory RideChromeVisibility.forMode(
    RideChromeMode mode, {
    bool isLeader = false,
    bool isTailEndCharlie = false,
    bool userPinnedMiniMap = false,
    double mapHeadingDegrees = 0,
  }) {
    final rotated = isRotatedOffNorth(mapHeadingDegrees);
    return switch (mode) {
      RideChromeMode.freeRoam => const RideChromeVisibility(
        showLeaveButton: false,
        showInAppClock: true,
        showSpeedLimitSetupChip: true,
        showDefaultMiniMap: false,
        showCompass: true,
        showSaveCurrentSpot: true,
        showCompactMergedStatusStrip: false,
        showSosButton: true,
        showReportButton: true,
        showTellGroupButton: false,
        showPreStartBar: false,
        showEmptyRouteOverlayCard: false,
      ),
      RideChromeMode.preStart => RideChromeVisibility(
        showLeaveButton: true,
        showInAppClock: false,
        showSpeedLimitSetupChip: false,
        showDefaultMiniMap: userPinnedMiniMap,
        showCompass: rotated,
        showSaveCurrentSpot: false,
        showCompactMergedStatusStrip: false,
        showSosButton: true,
        showReportButton: false,
        showTellGroupButton: false,
        showPreStartBar: true,
        showEmptyRouteOverlayCard: false,
      ),
      RideChromeMode.moving => RideChromeVisibility(
        showLeaveButton: false,
        showInAppClock: false,
        showSpeedLimitSetupChip: false,
        showDefaultMiniMap: userPinnedMiniMap,
        showCompass: rotated,
        showSaveCurrentSpot: false,
        showCompactMergedStatusStrip: true,
        showSosButton: true,
        showReportButton: true,
        showTellGroupButton: isLeader,
        showPreStartBar: false,
        showEmptyRouteOverlayCard: false,
      ),
      RideChromeMode.stopped => RideChromeVisibility(
        showLeaveButton: true,
        showInAppClock: true,
        showSpeedLimitSetupChip: true,
        showDefaultMiniMap: isLeader || isTailEndCharlie || userPinnedMiniMap,
        showCompass: true,
        showSaveCurrentSpot: true,
        showCompactMergedStatusStrip: false,
        showSosButton: true,
        showReportButton: true,
        showTellGroupButton: isLeader,
        showPreStartBar: false,
        showEmptyRouteOverlayCard: false,
      ),
    };
  }

  /// How far off north the map may sit before the compass earns its space.
  static const compassHeadingToleranceDegrees = 5.0;

  /// Whether [headingDegrees] is more than the tolerance away from north, in
  /// either direction: 358 is two degrees off, not 358.
  static bool isRotatedOffNorth(double headingDegrees) {
    final wrapped = headingDegrees % 360;
    final offNorth = wrapped > 180 ? 360 - wrapped : wrapped;
    return offNorth > compassHeadingToleranceDegrees;
  }

  final bool showLeaveButton;
  final bool showInAppClock;
  final bool showSpeedLimitSetupChip;
  final bool showDefaultMiniMap;
  final bool showCompass;
  final bool showSaveCurrentSpot;
  final bool showCompactMergedStatusStrip;
  final bool showSosButton;
  final bool showReportButton;
  final bool showTellGroupButton;
  final bool showPreStartBar;

  /// Always false: the compact pre-start bar replaced the centred card.
  final bool showEmptyRouteOverlayCard;

  List<bool> get _flags => [
    showLeaveButton,
    showInAppClock,
    showSpeedLimitSetupChip,
    showDefaultMiniMap,
    showCompass,
    showSaveCurrentSpot,
    showCompactMergedStatusStrip,
    showSosButton,
    showReportButton,
    showTellGroupButton,
    showPreStartBar,
    showEmptyRouteOverlayCard,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! RideChromeVisibility) return false;
    final mine = _flags;
    final theirs = other._flags;
    for (var i = 0; i < mine.length; i++) {
      if (mine[i] != theirs[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_flags);
}
