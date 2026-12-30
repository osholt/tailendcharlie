import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/ride_relay_app.dart';
import 'package:ride_relay/controllers/completed_rides_controller.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/map_style_mode_controller.dart';
import 'package:ride_relay/controllers/ride_code_preference_controller.dart';
import 'package:ride_relay/controllers/ride_controller.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/controllers/shared_route_controller.dart';
import 'package:ride_relay/controllers/speed_limit_display_controller.dart';
import 'package:ride_relay/data/in_memory_event_store.dart';
import 'package:ride_relay/data/in_memory_session_store.dart';
import 'package:ride_relay/domain/completed_ride_store.dart';
import 'package:ride_relay/domain/recorded_route_store.dart';
import 'package:ride_relay/services/nearby_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Leaving a Ride Lab simulation, through the real shell. Its own file because a
/// simulation does not share a process well with other shell tests.
void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _riderProfile = await RiderProfileController.load();
    await _riderProfile.completeOnboarding(
      displayName: 'Oliver',
      motorcycleStyle: _riderProfile.motorcycleStyle,
      riderColor: _riderProfile.riderColor,
      educationSkipped: false,
      rideChoice: OnboardingRideChoice.create,
    );
    _riderProfile.takePendingRideChoice();
    _sharedRoutes = await SharedRouteController.load();
    _speedLimitDisplay = SpeedLimitDisplayController.inMemory();
    _mapStyleMode = await MapStyleModeController.load();
    _rideCodePreference = RideCodePreferenceController.memory();
    _completedRides = await CompletedRidesController.load(
      InMemoryCompletedRideStore(),
    );
  });

  testWidgets('one step leaves a simulation, and never mentions a group or a '
      'kept recording', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = await _controller();
    await controller.createSimulationRide();
    addTearDown(controller.dispose);
    final distanceUnits = DistanceUnitController.forLocale(
      const Locale('en', 'GB'),
    );
    addTearDown(distanceUnits.dispose);
    await tester.pumpWidget(_app(controller, distanceUnits));
    for (
      var attempt = 0;
      attempt < 60 &&
          find.byIcon(Icons.two_wheeler_outlined).evaluate().isEmpty;
      attempt += 1
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byIcon(Icons.two_wheeler_outlined));
    await tester.pump(const Duration(milliseconds: 500));

    final leave = find.byKey(const Key('ride-actions-leave-or-end'));
    await tester.scrollUntilVisible(
      leave,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(of: leave, matching: find.text('Leave simulation')),
      findsOneWidget,
    );
    await tester.ensureVisible(leave);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(leave);
    await tester.pump(const Duration(milliseconds: 500));

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    for (final wrong in ['everyone', 'group', 'Library']) {
      expect(
        find.descendant(of: dialog, matching: find.textContaining(wrong)),
        findsNothing,
        reason: wrong,
      );
    }
    await tester.tap(find.byKey(const Key('leave-simulation')));
    for (
      var attempt = 0;
      attempt < 40 && controller.hasActiveRide;
      attempt += 1
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Straight out: no second confirmation and no ride-ended screen.
    expect(controller.hasActiveRide, isFalse);
    expect(find.text('Ride summary ready'), findsNothing);

    await _tearDown(tester);
  });
}

/// A simulation never settles on its own: let the ride it was still setting up
/// finish and its timers fire before the test's invariants are checked.
Future<void> _tearDown(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

late RiderProfileController _riderProfile;
late SharedRouteController _sharedRoutes;
late SpeedLimitDisplayController _speedLimitDisplay;
late MapStyleModeController _mapStyleMode;
late RideCodePreferenceController _rideCodePreference;
late CompletedRidesController _completedRides;
final _recordedRoutes = InMemoryRecordedRouteStore();

RideRelayApp _app(
  RideController controller,
  DistanceUnitController distanceUnits,
) => RideRelayApp(
  controller: controller,
  distanceUnits: distanceUnits,
  mapStyleMode: _mapStyleMode,
  rideCodePreference: _rideCodePreference,
  riderProfile: _riderProfile,
  sharedRoutes: _sharedRoutes,
  speedLimitDisplay: _speedLimitDisplay,
  recordedRoutes: _recordedRoutes,
  completedRides: _completedRides,
  enableNativeServices: false,
);

Future<RideController> _controller() async {
  final controller = RideController(
    InMemoryEventStore(),
    InMemorySessionStore(),
    const _FakeNearbyBridge(),
  );
  await controller.initialize();
  return controller;
}

class _FakeNearbyBridge extends NearbyBridge {
  const _FakeNearbyBridge();

  @override
  Future<NearbyCapabilities> capabilities() async => const NearbyCapabilities(
    platform: 'test',
    nativeBridgeReady: true,
    nearbyApiLinked: false,
    status: 'phase0',
  );
}
