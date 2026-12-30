import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/features/map/ride_chrome_mode.dart';

void main() {
  final start = DateTime.utc(2026, 12, 27, 9);
  DateTime at(num seconds) =>
      start.add(Duration(milliseconds: (seconds * 1000).round()));

  late RideChromeStateMachine machine;
  setUp(() => machine = RideChromeStateMachine());

  RideChromeMode feed(
    num seconds,
    double? speed, {
    bool hasRide = true,
    bool rideStarted = true,
  }) => machine.update(
    at: at(seconds),
    speedMetersPerSecond: speed,
    hasRide: hasRide,
    rideStarted: rideStarted,
  );

  void getMoving() {
    feed(-10, 10);
    expect(feed(-5, 10), RideChromeMode.moving);
  }

  group('RideChromeStateMachine', () {
    test('begins in free roam and follows the ride through its phases', () {
      expect(machine.mode, RideChromeMode.freeRoam);
      expect(
        feed(0, 0, hasRide: false, rideStarted: false),
        RideChromeMode.freeRoam,
      );
      expect(feed(1, 0, rideStarted: false), RideChromeMode.preStart);
      expect(feed(2, 0), RideChromeMode.stopped);
    });

    test('needs five seconds at 2.5 m/s to be moving', () {
      expect(feed(0, 2.5), RideChromeMode.stopped);
      expect(feed(4.9, 2.5), RideChromeMode.stopped);
      expect(feed(5, 2.5), RideChromeMode.moving);
    });

    test('2.49 m/s never becomes moving', () {
      for (var second = 0; second < 30; second++) {
        expect(feed(second, 2.49), RideChromeMode.stopped);
      }
    });

    test('needs four seconds below the threshold to be stopped', () {
      getMoving();
      expect(feed(0, 0), RideChromeMode.moving);
      expect(feed(3.9, 1), RideChromeMode.moving);
      expect(feed(4, 1), RideChromeMode.stopped);
    });

    test('a sample back on the old side restarts the wait', () {
      feed(0, 5);
      feed(3, 1);
      expect(feed(6, 5), RideChromeMode.stopped);
      expect(feed(10.9, 5), RideChromeMode.stopped);
      expect(feed(11, 5), RideChromeMode.moving);
    });

    test('an unknown speed holds the mode and restarts the wait', () {
      getMoving();
      for (final unknown in [null, -1.0, double.nan, double.infinity]) {
        feed(0, 0);
        expect(feed(5, unknown), RideChromeMode.moving, reason: '$unknown');
        expect(machine.timeUntilChange(at(5)), isNull);
      }
    });

    test('a timer settles a stop that no further fix reports', () {
      getMoving();
      feed(0, 0.5);
      expect(machine.timeUntilChange(at(1)), const Duration(seconds: 3));
      expect(machine.tick(at(3.9)), RideChromeMode.moving);
      expect(machine.tick(at(4)), RideChromeMode.stopped);
      expect(machine.timeUntilChange(at(4)), isNull);
    });

    test('a clock set backwards does not wedge the machine', () {
      feed(100, 5);
      feed(0, 5);
      expect(feed(5, 5), RideChromeMode.moving);
    });

    test('a ride started on the move is moving at once', () {
      feed(0, 10, rideStarted: false);
      expect(feed(6, 10, rideStarted: false), RideChromeMode.preStart);
      expect(feed(7, 10), RideChromeMode.moving);
    });
  });

  group('RideChromeVisibility', () {
    test('moving keeps only what a rider needs on the move', () {
      final chrome = RideChromeVisibility.forMode(RideChromeMode.moving);
      expect(chrome.showLeaveButton, isFalse);
      expect(chrome.showInAppClock, isFalse);
      expect(chrome.showSpeedLimitSetupChip, isFalse);
      expect(chrome.showDefaultMiniMap, isFalse);
      expect(chrome.showCompass, isFalse);
      expect(chrome.showSaveCurrentSpot, isFalse);
      expect(chrome.showTellGroupButton, isFalse);
      expect(chrome.showCompactMergedStatusStrip, isTrue);
      expect(chrome.showSosButton, isTrue);
      expect(chrome.showReportButton, isTrue);
    });

    test('moving: the leader can tell the group, a pinned mini-map stays', () {
      final chrome = RideChromeVisibility.forMode(
        RideChromeMode.moving,
        isLeader: true,
        userPinnedMiniMap: true,
      );
      expect(chrome.showTellGroupButton, isTrue);
      expect(chrome.showDefaultMiniMap, isTrue);
      expect(
        RideChromeVisibility.forMode(
          RideChromeMode.moving,
          isLeader: true,
        ).showDefaultMiniMap,
        isFalse,
      );
    });

    test('the moving compass shows only when rotated off north', () {
      for (final (heading, shown) in [
        (0.0, false),
        (5.0, false),
        (-5.0, false),
        (5.1, true),
        (-5.1, true),
        (180.0, true),
        (358.0, false),
        (354.0, true),
        (360.0, false),
      ]) {
        expect(
          RideChromeVisibility.forMode(
            RideChromeMode.moving,
            mapHeadingDegrees: heading,
          ).showCompass,
          shown,
          reason: '$heading',
        );
      }
    });

    test('stopped brings back leaving, saving and the compass', () {
      final chrome = RideChromeVisibility.forMode(RideChromeMode.stopped);
      expect(chrome.showLeaveButton, isTrue);
      expect(chrome.showSaveCurrentSpot, isTrue);
      expect(chrome.showCompass, isTrue);
      expect(chrome.showDefaultMiniMap, isFalse);
      for (final (leader, tec) in [(true, false), (false, true)]) {
        expect(
          RideChromeVisibility.forMode(
            RideChromeMode.stopped,
            isLeader: leader,
            isTailEndCharlie: tec,
          ).showDefaultMiniMap,
          isTrue,
        );
      }
    });

    test('pre-start is the compact bar, never the centred card', () {
      final chrome = RideChromeVisibility.forMode(RideChromeMode.preStart);
      expect(chrome.showPreStartBar, isTrue);
      expect(chrome.showEmptyRouteOverlayCard, isFalse);
      expect(chrome.showReportButton, isFalse);
      expect(chrome.showSaveCurrentSpot, isFalse);
      expect(chrome.showLeaveButton, isTrue);
    });

    test('SOS is available in every mode', () {
      for (final mode in RideChromeMode.values) {
        expect(RideChromeVisibility.forMode(mode).showSosButton, isTrue);
      }
    });

    test('compares by value, so a host can skip an unchanged rebuild', () {
      RideChromeVisibility moving({bool leader = false}) =>
          RideChromeVisibility.forMode(RideChromeMode.moving, isLeader: leader);
      expect(moving(), moving());
      expect(moving().hashCode, moving().hashCode);
      expect(moving(), isNot(moving(leader: true)));
    });
  });
}
