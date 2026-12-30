import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/auto_ride_recorder_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Moves north by approximately [meters] from [origin].
GeoPoint _northOf(GeoPoint origin, double meters) => GeoPoint(
  latitude: origin.latitude + meters / 111_320.0,
  longitude: origin.longitude,
);

void main() {
  group('AutoRideRecorderPreferences', () {
    test(
      'defaults to OFF with 1000 m start distance and 10 min idle timeout',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await AutoRideRecorderPreferences.load();
        final settings = prefs.read();

        expect(settings.enabled, isFalse);
        expect(settings.minStartDistanceMeters, 1000.0);
        expect(settings.stopIdleTimeout, const Duration(minutes: 10));
      },
    );

    test('persists custom settings and validates invalid inputs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await AutoRideRecorderPreferences.load();

      await prefs.save(
        const AutoRideRecorderSettings(
          enabled: true,
          minStartDistanceMeters: 1500,
          stopIdleTimeout: Duration(minutes: 15),
        ),
      );

      final reloaded = prefs.read();
      expect(reloaded.enabled, isTrue);
      expect(reloaded.minStartDistanceMeters, 1500);
      expect(reloaded.stopIdleTimeout, const Duration(minutes: 15));

      await expectLater(
        prefs.setMinStartDistanceMeters(0),
        throwsArgumentError,
      );
      await expectLater(
        prefs.setStopIdleTimeout(Duration.zero),
        throwsArgumentError,
      );

      await prefs.reset();
      expect(prefs.read(), AutoRideRecorderSettings.defaults);
    });
  });

  group('AutoRideRecorderStateMachine', () {
    const start = GeoPoint(latitude: 51.5000, longitude: -2.5000);
    final t0 = DateTime.utc(2026, 7, 10, 9, 0, 0);

    test(
      'never triggers when disabled or when manual/group ride is active',
      () {
        // Disabled by default.
        final disabledMachine = AutoRideRecorderStateMachine();
        for (var i = 0; i < 6; i += 1) {
          final update = disabledMachine.onSample(
            point: _northOf(start, i * 300.0),
            speedMetersPerSecond: 15.0,
            timestamp: t0.add(Duration(seconds: i * 20)),
          );
          expect(update.state, AutoRideRecorderState.idle);
          expect(update.promotedToRecording, isFalse);
        }

        // Enabled, but suppressed by active manual recording.
        final manualSuppressed = AutoRideRecorderStateMachine(
          settings: const AutoRideRecorderSettings(enabled: true),
          manualRecordingActive: true,
        );
        final manualUpdate = manualSuppressed.onSample(
          point: _northOf(start, 1500),
          speedMetersPerSecond: 18.0,
          timestamp: t0,
        );
        expect(manualUpdate.state, AutoRideRecorderState.idle);

        // Enabled, but suppressed by active group ride.
        final groupSuppressed = AutoRideRecorderStateMachine(
          settings: const AutoRideRecorderSettings(enabled: true),
          groupRideActive: true,
        );
        final groupUpdate = groupSuppressed.onSample(
          point: _northOf(start, 1500),
          speedMetersPerSecond: 18.0,
          timestamp: t0,
        );
        expect(groupUpdate.state, AutoRideRecorderState.idle);
      },
    );

    test(
      'buffers at >= 4.5 m/s, promotes at 1000 m with backfill, pauses at lights, and finalises after idle timeout',
      () {
        final machine = AutoRideRecorderStateMachine(
          settings: const AutoRideRecorderSettings(enabled: true),
        );

        // Walking the bike out at 2.0 m/s stays idle.
        var update = machine.onSample(
          point: start,
          speedMetersPerSecond: 2.0,
          timestamp: t0,
        );
        expect(update.state, AutoRideRecorderState.idle);

        // Pull away at 5.0 m/s -> enters buffering.
        update = machine.onSample(
          point: start,
          speedMetersPerSecond: 5.0,
          timestamp: t0.add(const Duration(seconds: 10)),
        );
        expect(update.state, AutoRideRecorderState.buffering);
        expect(update.promotedToRecording, isFalse);

        // 400 m -> still buffering.
        update = machine.onSample(
          point: _northOf(start, 400),
          speedMetersPerSecond: 12.0,
          timestamp: t0.add(const Duration(seconds: 40)),
        );
        expect(update.state, AutoRideRecorderState.buffering);

        // 800 m -> still buffering.
        update = machine.onSample(
          point: _northOf(start, 800),
          speedMetersPerSecond: 14.0,
          timestamp: t0.add(const Duration(seconds: 70)),
        );
        expect(update.state, AutoRideRecorderState.buffering);

        // 1100 m -> promotes to recording AND backfills all 4 buffered points!
        update = machine.onSample(
          point: _northOf(start, 1100),
          speedMetersPerSecond: 15.0,
          timestamp: t0.add(const Duration(seconds: 90)),
        );
        expect(update.state, AutoRideRecorderState.recording);
        expect(update.promotedToRecording, isTrue);
        expect(update.backfilledStartPoints, hasLength(4));
        expect(update.backfilledStartPoints.first.latitude, start.latitude);
        expect(update.recordedPoints, hasLength(4));
        expect(update.recordedDistanceMeters, greaterThanOrEqualTo(1000));

        // Traffic light stop (< 1.0 m/s) for 2 minutes -> pauses, does NOT finalise.
        update = machine.onSample(
          point: _northOf(start, 1500),
          speedMetersPerSecond: 0.2,
          timestamp: t0.add(const Duration(minutes: 2)),
        );
        expect(update.state, AutoRideRecorderState.paused);
        expect(update.shouldFinalise, isFalse);

        update = machine.onSample(
          point: _northOf(start, 1500),
          speedMetersPerSecond: 0.0,
          timestamp: t0.add(const Duration(minutes: 4)),
        );
        expect(update.state, AutoRideRecorderState.paused);
        expect(update.shouldFinalise, isFalse);

        // Light turns green -> resumes recording cleanly.
        update = machine.onSample(
          point: _northOf(start, 1900),
          speedMetersPerSecond: 12.0,
          timestamp: t0.add(const Duration(minutes: 5)),
        );
        expect(update.state, AutoRideRecorderState.recording);
        expect(update.shouldFinalise, isFalse);

        // Rider parks at café (< 1.0 m/s) and stays stationary for 10 minutes.
        update = machine.onSample(
          point: _northOf(start, 2000),
          speedMetersPerSecond: 0.0,
          timestamp: t0.add(const Duration(minutes: 6)),
        );
        expect(update.state, AutoRideRecorderState.paused);

        update = machine.onSample(
          point: _northOf(start, 2000),
          speedMetersPerSecond: 0.0,
          timestamp: t0.add(const Duration(minutes: 15, seconds: 59)),
        );
        expect(update.state, AutoRideRecorderState.paused);
        expect(update.shouldFinalise, isFalse);

        update = machine.onSample(
          point: _northOf(start, 2000),
          speedMetersPerSecond: 0.0,
          timestamp: t0.add(const Duration(minutes: 16)),
        );
        expect(update.state, AutoRideRecorderState.readyToFinalise);
        expect(update.shouldFinalise, isTrue);

        final track = machine.consumeFinalisedTrack();
        expect(track.length, greaterThanOrEqualTo(6));
        expect(track.first.latitude, start.latitude);
        expect(machine.state, AutoRideRecorderState.idle);
      },
    );

    test('discards short buffer if rider stops before reaching 1000 m', () {
      final machine = AutoRideRecorderStateMachine(
        settings: const AutoRideRecorderSettings(enabled: true),
      );
      machine.onSample(point: start, speedMetersPerSecond: 6.0, timestamp: t0);
      machine.onSample(
        point: _northOf(start, 300),
        speedMetersPerSecond: 0.0,
        timestamp: t0.add(const Duration(seconds: 30)),
      );
      final afterTimeout = machine.onSample(
        point: _northOf(start, 300),
        speedMetersPerSecond: 0.0,
        timestamp: t0.add(const Duration(minutes: 11)),
      );
      expect(afterTimeout.state, AutoRideRecorderState.idle);
      expect(afterTimeout.shouldFinalise, isFalse);
      expect(machine.bufferedPoints, isEmpty);
    });
  });
}
