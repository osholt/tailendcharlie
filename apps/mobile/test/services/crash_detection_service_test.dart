import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/crash_detection_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('is off until the rider turns it on, and then remembered', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await CrashDetectionPreferences.load();
    expect(preferences.enabled, isFalse);
    await preferences.setEnabled(true);
    expect((await CrashDetectionPreferences.load()).enabled, isTrue);
  });

  group('CrashDetectionEngine', () {
    final start = DateTime.utc(2026, 6, 1, 12);
    late CrashDetectionEngine engine;
    late List<CrashDetectionState> states;

    /// Seconds since the start of the ride.
    void sample(double at, {double g = 1, required double speed}) =>
        engine.addSample(
          MotionSample(
            timestamp: start.add(Duration(milliseconds: (at * 1000).round())),
            accelG: g,
            speedMetersPerSecond: speed,
          ),
        );

    void still(int from, int to) {
      for (var at = from; at <= to; at++) {
        sample(at.toDouble(), speed: 0);
      }
    }

    void tick(int at) => engine.tick(start.add(Duration(seconds: at)));

    /// Rides, hits something at 1 s, is stopped from 2 s, and is counting down
    /// from 12 s.
    void crash() {
      sample(0, speed: 20);
      sample(1, g: 6, speed: 20);
      still(2, 12);
    }

    setUp(() {
      engine = CrashDetectionEngine();
      states = [];
      engine.addListener(() => states.add(engine.state));
    });
    tearDown(() => engine.dispose());

    test('impact, stop and ten still seconds start the countdown', () {
      sample(0, speed: 20);
      sample(1, g: 4, speed: 6);
      expect(engine.state, isA<CrashImpactDetected>());
      still(2, 11);
      expect(engine.state, isA<CrashImpactDetected>());
      still(12, 12);
      expect(engine.state, const CrashCountdownActive(30));
    });

    test('counts down and escalates once at zero', () {
      crash();
      tick(13);
      expect(engine.state, const CrashCountdownActive(29));
      tick(41);
      expect(engine.state, const CrashCountdownActive(1));
      tick(42);
      tick(43);
      engine.escalate();
      expect(engine.state, isA<CrashEscalated>());
      expect(states.whereType<CrashEscalated>(), hasLength(1));
    });

    test('"send now" escalates only a running countdown', () {
      engine.escalate();
      expect(engine.state, isA<CrashIdle>());
      crash();
      engine.escalate();
      expect(engine.state, isA<CrashEscalated>());
    });

    test('ignores a bike dropped in a car park', () {
      still(0, 5);
      sample(6, g: 9, speed: 0);
      still(7, 30);
      expect(states, isEmpty);
    });

    test('ignores a jolt just under the threshold, or just too slow', () {
      sample(0, speed: 20);
      sample(1, g: 3.99, speed: 20);
      sample(10, speed: 5.99);
      sample(11, g: 9, speed: 5.99);
      expect(states, isEmpty);
    });

    test('counts an impact read just after location saw the stop', () {
      sample(0, speed: 20);
      sample(1, g: 6, speed: 0);
      expect(engine.state, isA<CrashImpactDetected>());
    });

    test('forgets a pothole the bike rode away from', () {
      sample(0, speed: 20);
      sample(1, g: 5, speed: 20);
      for (var at = 2; at <= 10; at++) {
        sample(at.toDouble(), speed: 20);
      }
      expect(engine.state, isA<CrashIdle>());
      still(11, 40);
      expect(engine.state, isA<CrashIdle>());
    });

    test('forgets an impact when the bike sets off again', () {
      sample(0, speed: 20);
      sample(1, g: 5, speed: 20);
      still(2, 6);
      sample(7, speed: 8);
      expect(engine.state, isA<CrashIdle>());
    });

    test('moving about restarts the stillness and in the end calls it off', () {
      sample(0, speed: 20);
      sample(1, g: 5, speed: 20);
      still(2, 9);
      sample(10, speed: 1.5);
      still(11, 20);
      expect(engine.state, isA<CrashImpactDetected>());
      sample(20.5, g: 2.5, speed: 0);
      still(21, 30);
      expect(engine.state, isA<CrashImpactDetected>());
      sample(30.5, speed: 2);
      still(31, 45);
      expect(engine.state, isA<CrashIdle>());
      expect(states.whereType<CrashCountdownActive>(), isEmpty);
    });

    test('an unknown speed is not a stop, and does not undo one', () {
      sample(0, speed: 20);
      sample(1, g: 5, speed: 20);
      for (var at = 2; at <= 10; at++) {
        sample(at.toDouble(), speed: -1);
      }
      expect(engine.state, isA<CrashIdle>());

      sample(20, speed: 20);
      sample(21, g: 5, speed: 20);
      sample(22, speed: 0);
      for (var at = 23; at <= 32; at++) {
        sample(at.toDouble(), speed: double.nan);
      }
      expect(engine.state, isA<CrashCountdownActive>());
    });

    test('cancel passes through cancelled to idle and holds off 30 s', () {
      crash();
      states.clear();
      engine.cancel();
      expect(states, [isA<CrashCancelled>(), isA<CrashIdle>()]);
      expect(engine.isCoolingDown, isTrue);

      sample(41, speed: 20);
      sample(41.9, g: 8, speed: 20);
      expect(engine.state, isA<CrashIdle>());
      sample(42, g: 8, speed: 20);
      expect(engine.isCoolingDown, isFalse);
      expect(engine.state, isA<CrashImpactDetected>());
    });

    test('cancelling nothing does not hide the next crash', () {
      engine.cancel();
      expect(states, isEmpty);
      crash();
      expect(engine.state, isA<CrashCountdownActive>());
    });

    test('setting the clock back does not stop the countdown', () {
      crash();
      final earlier = start.subtract(const Duration(hours: 1));
      engine.tick(earlier);
      expect(engine.state, const CrashCountdownActive(30));
      engine.tick(earlier.add(const Duration(seconds: 30)));
      expect(engine.state, isA<CrashEscalated>());
    });

    test('the stillness window can be changed', () {
      engine.dispose();
      engine = CrashDetectionEngine(
        config: const CrashDetectionConfig(
          stillnessWindow: Duration(seconds: 4),
        ),
      );
      sample(0, speed: 20);
      sample(1, g: 5, speed: 20);
      still(2, 6);
      expect(engine.state, isA<CrashCountdownActive>());
    });

    test('reset forgets the ride', () {
      crash();
      engine.reset();
      expect(engine.state, isA<CrashIdle>());
      expect(engine.isCoolingDown, isFalse);
      sample(13, g: 9, speed: 0);
      expect(engine.state, isA<CrashIdle>());
    });
  });
}
