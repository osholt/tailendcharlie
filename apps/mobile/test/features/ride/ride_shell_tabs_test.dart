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
import 'package:ride_relay/controllers/ride_push_notification_controller.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/domain/ride_event.dart';
import 'package:ride_relay/domain/rider_location.dart';
import 'package:ride_relay/features/ride/active_ride_shell.dart';
import 'package:ride_relay/services/situation_event_factory.dart';
import 'package:ride_relay/services/nearby_bridge.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the active ride's tabs go: which one a push opens (#920), and when the
/// bar gives its space to the map.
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

  group('a tapped push', () {
    for (final simulation in [false, true]) {
      for (final (category, tab) in [
        (PushCategory.safety, 'Map'),
        (PushCategory.leaderBroadcast, 'Map'),
        (PushCategory.groupAlert, 'Map'),
        ('status', 'Ride'),
        ('administrative', 'Ride'),
        ('somethingTheRelayAddsLater', 'Ride'),
        ('', 'Ride'),
      ]) {
        test('"$category" opens $tab, simulation: $simulation', () {
          final index = pushOpenDestinationIndex(
            isSimulation: simulation,
            request: PushOpenRequest(
              rideId: 'ride-1',
              eventId: 'event-1',
              category: category,
            ),
          );
          expect(rideDestinations(simulation: simulation)[index].label, tab);
          if (tab == 'Map') expect(index, 0);
        });
      }
    }
  });

  testWidgets('a started ride with no route hides the bar once it has a fix, '
      'and keeps a way back', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = await _controller();
    addTearDown(controller.dispose);
    final distanceUnits = DistanceUnitController.forLocale(
      const Locale('en', 'GB'),
    );
    addTearDown(distanceUnits.dispose);
    await controller.createRide('Oliver');
    await tester.pumpWidget(_app(controller, distanceUnits));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    // The lobby's page and its bar are the same colour.
    final divider = find.byKey(const Key('lobby-navigation-divider'));
    expect(tester.getSize(divider).height, 1);
    expect(
      tester.getBottomLeft(divider).dy,
      tester.getTopLeft(find.byType(NavigationBar)).dy,
    );

    // A real fix from this phone, by the journal it would be recorded in: the
    // native location stream does not exist in a test.
    final session = controller.session!;
    await tester.runAsync(() async {
      await controller.startRide();
      final now = DateTime.now();
      final location = RiderLocation(
        riderId: session.localRiderId,
        displayName: session.displayName,
        role: session.role,
        sample: LocationSample(
          position: const GeoPoint(latitude: 51.5, longitude: -2.5),
          recordedAt: now,
          accuracyMeters: 5,
          speedMetersPerSecond: 15,
        ),
        receivedAt: now,
      );
      controller.ingestStoredEvent(
        SituationEventFactory(
          session: session,
          clock: () => now,
          idFactory: () => 'fix-1',
        ).create(
          type: RideEventType.riderLocationUpdated,
          payload: {'location': location.toJson()},
          expiresAt: now.add(const Duration(minutes: 30)),
        ),
      );
    });
    // Reopened as a relaunch would be, so the journal is read back.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(controller, distanceUnits));
    await tester.pumpAndSettle();

    expect(controller.rideStarted, isTrue);
    expect(controller.authoritativeRoute, isNull);
    expect(find.byType(NavigationBar), findsNothing);
    final menu = find.byKey(const Key('ride-menu-button'));
    expect(menu, findsOneWidget);

    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride-menu-destination-1')));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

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
