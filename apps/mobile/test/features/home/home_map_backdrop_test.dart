import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/controllers/foreground_location_controller.dart';
import 'package:ride_relay/controllers/map_style_mode_controller.dart';
import 'package:ride_relay/controllers/ride_diagnostics_controller.dart';
import 'package:ride_relay/controllers/speed_limit_display_controller.dart';
import 'package:ride_relay/controllers/spoken_guidance_controller.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/completed_ride.dart';
import 'package:ride_relay/domain/completed_ride_store.dart';
import 'package:ride_relay/domain/geo_point.dart' as rider_domain;
import 'package:ride_relay/controllers/shared_route_controller.dart'
    show PendingInAppRoute;
import 'package:ride_relay/domain/imported_route.dart'
    show
        GeoPoint,
        ImportedRoute,
        RouteManeuver,
        RoutePath,
        RoutePathKind,
        RoutePreferences;
import 'package:ride_relay/domain/rider_location.dart';
import 'package:ride_relay/features/home/home_map_backdrop.dart';
import 'package:ride_relay/features/map/ride_map_feature.dart';
import 'package:ride_relay/domain/ride_role.dart';
import 'package:ride_relay/domain/route_authority.dart';
import 'package:ride_relay/data/ride_diagnostics_log_store.dart';
import 'package:ride_relay/services/device_location_source.dart';
import 'package:ride_relay/services/navigation_guidance.dart';
import 'package:ride_relay/services/ride_diagnostics_configuration.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:ride_relay/services/route_rejoin_planner.dart';
import 'package:ride_relay/services/solo_navigation_reroute.dart';
import 'package:ride_relay/services/spoken_audio_mode.dart';
import 'package:ride_relay/services/spoken_guidance.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late MapStyleModeController mapStyleMode;
  late SpeedLimitDisplayController speedLimitDisplay;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    mapStyleMode = await MapStyleModeController.load();
    speedLimitDisplay = SpeedLimitDisplayController.inMemory();
  });

  Future<void> pump(
    WidgetTester tester, {
    required ForegroundLocationController location,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: HomeMapBackdrop(
          mapStyleMode: mapStyleMode,
          speedLimitDisplay: speedLimitDisplay,
          distanceUnit: DistanceUnit.kilometres,
          enableNativeServices: false,
          locationController: location,
        ),
      ),
    ),
  );

  testWidgets('opening the app never asks for location (#405)', (tester) async {
    // The whole point of opening on the map is that it is useful before the
    // rider has decided anything. Meeting them with a permission prompt before
    // the app has shown what it is for would trade one gate for another.
    final platform = _RecordingLocationPlatform();
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await pump(tester, location: location);
    await tester.pumpAndSettle();

    expect(
      platform.permissionRequests,
      0,
      reason: 'the backdrop must resume, never request, on open',
    );
    expect(find.byKey(const Key('home-show-my-location')), findsOneWidget);
  });

  testWidgets('the rider can ask for their location themselves', (
    tester,
  ) async {
    final platform = _RecordingLocationPlatform();
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await pump(tester, location: location);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-show-my-location')));
    await tester.pumpAndSettle();

    expect(platform.permissionRequests, 1);
  });

  testWidgets('a rider who already granted access is not asked again', (
    tester,
  ) async {
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await pump(tester, location: location);
    await tester.pumpAndSettle();

    expect(platform.permissionRequests, 0);
    expect(platform.currentPositionRequests, 1);
    expect(
      platform.streamSubscriptions,
      0,
      reason: 'idle home browsing must not hold the Android ride wake lock',
    );
  });

  testWidgets('free roam preserves the complete navigation fix (#655)', (
    tester,
  ) async {
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeMapBackdrop(
            mapStyleMode: mapStyleMode,
            speedLimitDisplay: speedLimitDisplay,
            distanceUnit: DistanceUnit.kilometres,
            locationController: location,
            navigating: true,
          ),
        ),
      ),
    );
    await tester.pump();

    final recordedAt = DateTime.utc(2026, 8, 23, 14, 30);
    platform.emit(
      LocationSample(
        position: const rider_domain.GeoPoint(
          latitude: 51.46765,
          longitude: -2.50679,
        ),
        recordedAt: recordedAt,
        accuracyMeters: 4.5,
        speedMetersPerSecond: 13.25,
        headingDegrees: 287,
      ),
    );
    await tester.pump();

    final map = tester.widget<RideMapFeature>(
      find.byKey(const Key('home-map')),
    );
    final fix = map.navigationPosition?.value;
    expect(fix, isNotNull);
    expect(fix!.point.latitude, 51.46765);
    expect(fix.point.longitude, -2.50679);
    expect(fix.recordedAt, recordedAt);
    expect(fix.speedMetersPerSecond, 13.25);
    expect(fix.headingDegrees, 287);
    expect(fix.accuracyMeters, 4.5);
  });

  testWidgets('Where To navigation is saved automatically when it stops', (
    tester,
  ) async {
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);
    final archive = InMemoryCompletedRideStore();
    final diagnosticsStore = _BlockingDiagnosticsStore();
    addTearDown(diagnosticsStore.release);
    final diagnostics = RideDiagnosticsController.inMemory(
      switchedOn: true,
      logStore: diagnosticsStore,
    );
    addTearDown(diagnostics.dispose);
    final spokenEngine = _RecordingSpokenEngine();
    final spokenGuidance = SpokenGuidanceController.inMemory(
      enabled: true,
      engine: () => spokenEngine,
    );
    addTearDown(spokenGuidance.dispose);
    CompletedRide? archived;
    var navigating = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => HomeMapBackdrop(
            mapStyleMode: mapStyleMode,
            speedLimitDisplay: speedLimitDisplay,
            distanceUnit: DistanceUnit.kilometres,
            locationController: location,
            rideDiagnostics: diagnostics,
            spokenGuidance: spokenGuidance,
            completedRideStore: archive,
            localDisplayName: 'Oliver',
            navigating: navigating,
            onRouteChanged: (route) =>
                setState(() => navigating = route != null),
            onNavigationArchived: (ride) => archived = ride,
          ),
        ),
      ),
    );
    await tester.pump();

    final route = ImportedRoute(
      id: 'where-to',
      name: 'To Tuckers Grave',
      importedAt: DateTime.utc(2026, 8, 23),
      sourceFileName: 'where-to.gpx',
      paths: const [
        RoutePath(
          kind: RoutePathKind.route,
          points: [
            GeoPoint(latitude: 51.4627, longitude: -2.5084),
            GeoPoint(latitude: 51.2949, longitude: -2.3579),
          ],
        ),
      ],
      waypoints: const [],
    );
    tester
        .widget<RideMapFeature>(find.byKey(const Key('home-map')))
        .onRouteChanged!(route);
    await tester.pump();

    final start = DateTime.utc(2026, 8, 23, 10);
    platform.emit(
      LocationSample(
        position: const rider_domain.GeoPoint(
          latitude: 51.4627,
          longitude: -2.5084,
        ),
        recordedAt: start,
        accuracyMeters: 4,
        speedMetersPerSecond: 10,
        headingDegrees: 120,
      ),
    );
    await tester.pump();
    platform.emit(
      LocationSample(
        position: const rider_domain.GeoPoint(
          latitude: 51.4617,
          longitude: -2.5064,
        ),
        recordedAt: start.add(const Duration(seconds: 10)),
        accuracyMeters: 4,
        speedMetersPerSecond: 10,
        headingDegrees: 120,
      ),
    );
    await tester.pump();

    const maneuver = RouteManeuver(
      position: GeoPoint(latitude: 51.4615, longitude: -2.5060),
      type: 'turn',
      modifier: 'left',
      name: 'Station Road',
    );
    const guidance = NavigationGuidance(
      maneuver: maneuver,
      distanceMeters: 20,
      instruction: ManeuverInstruction(
        maneuver: maneuver,
        kind: ManeuverKind.turn,
        direction: ManeuverDirection.left,
        text: 'Turn left',
        standaloneText: 'Turn left onto Station Road',
      ),
    );
    tester
        .widget<RideMapFeature>(find.byKey(const Key('home-map')))
        .onNavigationGuidanceChanged!(guidance);
    await tester.pump();

    tester
        .widget<RideMapFeature>(find.byKey(const Key('home-map')))
        .onRouteChanged!(null);
    await tester.pump();
    if (RideDiagnosticsConfiguration.enabled) {
      expect(
        archived,
        isNull,
        reason: 'the archive callback waits until diagnostics are durable',
      );
    }
    diagnosticsStore.release();
    await tester.pump(const Duration(seconds: 1));

    final stored = await archive.list();
    expect(stored, hasLength(1));
    expect(stored.single.title, 'To Tuckers Grave');
    expect(stored.single.traveledRoute?.paths.single.points, hasLength(2));
    expect(identical(archived, stored.single), isTrue);
    final logs = await diagnosticsStore.list();
    if (RideDiagnosticsConfiguration.enabled) {
      expect(logs, hasLength(1));
      expect(logs.single.rideId, stored.single.rideId);
      expect(logs.single.text, contains('Ride:  PERSONAL'));
      expect(logs.single.text, contains('personal navigation started'));
      expect(logs.single.text, contains('LOCATION'));
      expect(logs.single.text, contains('speed 10.0 m/s (22 mph)'));
      expect(logs.single.text, contains('MANOEUVRE'));
      expect(logs.single.text, contains('SPOKEN'));
      expect(logs.single.text, contains('personal navigation completed'));
    } else {
      expect(logs, isEmpty);
    }
  });

  testWidgets('riding on alone is filed as one ride with the group ride', (
    tester,
  ) async {
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);
    final archive = InMemoryCompletedRideStore();
    final groupStart = DateTime.utc(2026, 10, 4, 9);
    await archive.save(
      CompletedRide(
        rideId: 'group-ride',
        rideCode: '123456',
        rideName: 'To the cafe',
        localDisplayName: 'Oliver',
        localRole: RideRole.rider,
        startedAt: groupStart,
        endedAt: groupStart.add(const Duration(hours: 1)),
        archivedAt: groupStart.add(const Duration(hours: 1)),
        riderCount: 4,
        eventCount: 40,
        totalDistanceMeters: 30000,
        markerSessions: const [],
        plannedRoute: null,
        traveledRoute: null,
      ),
    );
    final route = ImportedRoute(
      id: 'group-route',
      name: 'To the cafe',
      importedAt: DateTime.utc(2026, 10, 4),
      sourceFileName: 'group-route.gpx',
      paths: const [
        RoutePath(
          kind: RoutePathKind.track,
          points: [
            GeoPoint(latitude: 52.0, longitude: -1.0),
            GeoPoint(latitude: 52.3, longitude: -1.0),
          ],
        ),
      ],
      waypoints: const [],
    );
    final reported = <String?>[];
    var navigating = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => HomeMapBackdrop(
            mapStyleMode: mapStyleMode,
            speedLimitDisplay: speedLimitDisplay,
            distanceUnit: DistanceUnit.kilometres,
            locationController: location,
            completedRideStore: archive,
            localDisplayName: 'Oliver',
            navigating: navigating,
            // Handed over by the group ride the rider left (#896).
            pendingInAppRoute: PendingInAppRoute(
              route: route,
              reviewed: true,
              continuesRideId: 'group-ride',
            ),
            onRouteChanged: (route) =>
                setState(() => navigating = route != null),
            onPersonalNavigationChanged: reported.add,
          ),
        ),
      ),
    );
    await tester.pump();

    tester
        .widget<RideMapFeature>(find.byKey(const Key('home-map')))
        .onRouteChanged!(route);
    await tester.pump();
    expect(reported.single, startsWith('free-roam-'));

    tester
        .widget<RideMapFeature>(find.byKey(const Key('home-map')))
        .onRouteChanged!(null);
    await tester.pump(const Duration(seconds: 1));

    expect(reported.last, isNull);
    final stored = await archive.list();
    expect(stored, hasLength(1));
    expect(stored.single.rideId, reported.first);
    expect(stored.single.legs.map((leg) => leg.rideId), [
      'group-ride',
      reported.first,
    ]);
    expect(stored.single.startedAt, groupStart);
    expect(stored.single.riderCount, 4);
  });

  testWidgets(
    'active Where To navigation checkpoints on background and finishes later',
    (tester) async {
      final platform = _RecordingLocationPlatform(
        granted: DeviceLocationPermission.always,
      );
      addTearDown(platform.closeStreams);
      final location = _RecordingLocationController(
        DeviceLocationSource(platform),
        (_) async {},
      );
      addTearDown(location.dispose);
      final archive = InMemoryCompletedRideStore();
      var navigating = false;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => HomeMapBackdrop(
              mapStyleMode: mapStyleMode,
              speedLimitDisplay: speedLimitDisplay,
              distanceUnit: DistanceUnit.kilometres,
              locationController: location,
              completedRideStore: archive,
              navigating: navigating,
              onRouteChanged: (route) =>
                  setState(() => navigating = route != null),
            ),
          ),
        ),
      );
      await tester.pump();

      final map = tester.widget<RideMapFeature>(
        find.byKey(const Key('home-map')),
      );
      map.onRouteChanged!(
        ImportedRoute(
          id: 'checkpoint-route',
          name: 'Checkpoint route',
          importedAt: DateTime.utc(2026, 8, 31),
          sourceFileName: 'where-to.gpx',
          paths: const [
            RoutePath(
              kind: RoutePathKind.route,
              points: [
                GeoPoint(latitude: 51.4627, longitude: -2.5084),
                GeoPoint(latitude: 51.4500, longitude: -2.4800),
              ],
            ),
          ],
          waypoints: const [],
        ),
      );
      await tester.pump();

      final start = DateTime.utc(2026, 8, 31, 20);
      void emit(double latitude, double longitude, int seconds) {
        platform.emit(
          LocationSample(
            position: rider_domain.GeoPoint(
              latitude: latitude,
              longitude: longitude,
            ),
            recordedAt: start.add(Duration(seconds: seconds)),
            accuracyMeters: 4,
            speedMetersPerSecond: 10,
            headingDegrees: 120,
          ),
        );
      }

      emit(51.4627, -2.5084, 0);
      await tester.pump();
      emit(51.4617, -2.5064, 10);
      await tester.pump();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      var stored = await archive.list();
      expect(stored, hasLength(1));
      final rideId = stored.single.rideId;
      expect(stored.single.traveledRoute?.paths.single.points, hasLength(2));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(location.restarts, 1);
      emit(51.4607, -2.5044, 20);
      await tester.pump();
      expect(
        tester
            .widget<RideMapFeature>(find.byKey(const Key('home-map')))
            .navigationPosition
            ?.value
            ?.point
            .latitude,
        51.4607,
        reason: 'the resumed sampler must deliver the rest of the ride',
      );
      tester
          .widget<RideMapFeature>(find.byKey(const Key('home-map')))
          .onRouteChanged!(null);
      await tester.pump();

      stored = await archive.list();
      expect(stored, hasLength(1), reason: 'the final save replaces its draft');
      expect(stored.single.rideId, rideId);
      expect(stored.single.traveledRoute?.paths.single.points, hasLength(3));
    },
  );

  testWidgets(
    'one iOS background transition writes one long-route checkpoint',
    (tester) async {
      final platform = _RecordingLocationPlatform(
        granted: DeviceLocationPermission.always,
      );
      addTearDown(platform.closeStreams);
      final location = _RecordingLocationController(
        DeviceLocationSource(platform),
        (_) async {},
      );
      addTearDown(location.dispose);
      final archive = _RecordingCompletedRideStore();
      var navigating = false;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => HomeMapBackdrop(
              mapStyleMode: mapStyleMode,
              speedLimitDisplay: speedLimitDisplay,
              distanceUnit: DistanceUnit.kilometres,
              locationController: location,
              completedRideStore: archive,
              navigating: navigating,
              onRouteChanged: (route) =>
                  setState(() => navigating = route != null),
            ),
          ),
        ),
      );
      await tester.pump();

      tester
          .widget<RideMapFeature>(find.byKey(const Key('home-map')))
          .onRouteChanged!(
        ImportedRoute(
          id: 'mra-long-route',
          name: 'Day 1 To Chateauroux',
          importedAt: DateTime.utc(2026, 9, 15),
          sourceFileName: '1-Day-1-To-Chateauroux.gpx',
          paths: [
            RoutePath(
              kind: RoutePathKind.track,
              points: List.generate(
                5490,
                (index) => GeoPoint(
                  latitude: 46.80 + index * 0.00001,
                  longitude: 1.70 + index * 0.00001,
                ),
              ),
            ),
          ],
          waypoints: const [],
        ),
      );
      await tester.pump();

      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }

      expect(
        archive.saveCalls,
        1,
        reason:
            'iOS reports inactive, hidden and paused for one departure; the '
            '5,490-point route must only be serialized and flushed once',
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
      }
      expect(
        archive.saveCalls,
        2,
        reason: 'a later departure needs a new save',
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    },
  );

  testWidgets('diagnostics enabled mid-navigation attach to that navigation', (
    tester,
  ) async {
    final diagnosticsStore = InMemoryRideDiagnosticsLogStore();
    final diagnostics = RideDiagnosticsController.inMemory(
      switchedOn: false,
      logStore: diagnosticsStore,
    );
    addTearDown(diagnostics.dispose);
    if (!RideDiagnosticsConfiguration.enabled) {
      expect(diagnostics.isOn, isFalse);
      return;
    }
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeMapBackdrop(
          mapStyleMode: mapStyleMode,
          speedLimitDisplay: speedLimitDisplay,
          distanceUnit: DistanceUnit.kilometres,
          locationController: location,
          rideDiagnostics: diagnostics,
          completedRideStore: InMemoryCompletedRideStore(),
          navigating: true,
        ),
      ),
    );
    await tester.pump();
    final map = tester.widget<RideMapFeature>(
      find.byKey(const Key('home-map')),
    );
    map.onRouteChanged!(
      ImportedRoute(
        id: 'late-diagnostics-route',
        name: 'Late diagnostics route',
        importedAt: DateTime.utc(2026, 8, 23),
        sourceFileName: 'where-to.gpx',
        paths: const [
          RoutePath(
            kind: RoutePathKind.route,
            points: [
              GeoPoint(latitude: 51.4627, longitude: -2.5084),
              GeoPoint(latitude: 51.2949, longitude: -2.3579),
            ],
          ),
        ],
        waypoints: const [],
      ),
    );
    await diagnostics.setEnabled(true);
    await tester.pump();
    platform.emit(
      LocationSample(
        position: const rider_domain.GeoPoint(
          latitude: 51.4627,
          longitude: -2.5084,
        ),
        recordedAt: DateTime.utc(2026, 8, 23, 11),
        accuracyMeters: 5,
        speedMetersPerSecond: 8,
        headingDegrees: 90,
      ),
    );
    await tester.pump();
    tester
        .widget<RideMapFeature>(find.byKey(const Key('home-map')))
        .onRouteChanged!(null);
    await tester.pump(const Duration(seconds: 1));

    final logs = await diagnosticsStore.list();
    expect(logs, hasLength(1));
    expect(
      logs.single.text,
      contains('recording started during an active personal navigation'),
    );
    expect(logs.single.text, contains('LOCATION'));
    expect(logs.single.text, contains('personal navigation completed'));
  });

  testWidgets('free-roam navigation speaks while the phone is locked (#726)', (
    tester,
  ) async {
    final engine = _RecordingSpokenEngine();
    final spoken = SpokenGuidanceController.inMemory(
      enabled: true,
      engine: () => engine,
    );
    addTearDown(spoken.dispose);
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeMapBackdrop(
          mapStyleMode: mapStyleMode,
          speedLimitDisplay: speedLimitDisplay,
          spokenGuidance: spoken,
          distanceUnit: DistanceUnit.kilometres,
          locationController: location,
          navigating: true,
        ),
      ),
    );
    await tester.pump();
    expect(
      engine.configured,
      isTrue,
      reason:
          'the selected speech path must be ready before the phone is locked',
    );
    platform.emit(
      LocationSample(
        position: const rider_domain.GeoPoint(
          latitude: 51.46765,
          longitude: -2.50679,
        ),
        recordedAt: DateTime.utc(2026, 8, 23, 15),
        accuracyMeters: 4,
        speedMetersPerSecond: 10,
        headingDegrees: 270,
      ),
    );
    await tester.pump();

    const maneuver = RouteManeuver(
      position: GeoPoint(latitude: 51.46765, longitude: -2.5070),
      type: 'turn',
      modifier: 'left',
      name: 'Station Road',
    );
    const guidance = NavigationGuidance(
      maneuver: maneuver,
      distanceMeters: 20,
      instruction: ManeuverInstruction(
        maneuver: maneuver,
        kind: ManeuverKind.turn,
        direction: ManeuverDirection.left,
        text: 'Turn left',
        standaloneText: 'Turn left onto Station Road',
      ),
    );
    final map = tester.widget<RideMapFeature>(
      find.byKey(const Key('home-map')),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    map.onNavigationGuidanceChanged!(guidance);
    await tester.pump();

    expect(engine.spoken, ['Turn left onto Station Road']);
  });
  testWidgets('Where To reroutes a rider who leaves the route (#940)', (
    tester,
  ) async {
    final engine = _RecordingSpokenEngine();
    final spoken = SpokenGuidanceController.inMemory(
      enabled: true,
      engine: () => engine,
    );
    addTearDown(spoken.dispose);
    final platform = _RecordingLocationPlatform(
      granted: DeviceLocationPermission.always,
    );
    addTearDown(platform.closeStreams);
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);
    final routing = _ForwardLoopRouting();

    await tester.pumpWidget(
      MaterialApp(
        home: HomeMapBackdrop(
          mapStyleMode: mapStyleMode,
          speedLimitDisplay: speedLimitDisplay,
          spokenGuidance: spoken,
          distanceUnit: DistanceUnit.kilometres,
          locationController: location,
          navigating: true,
          soloReroute: () => SoloNavigationReroute(
            planner: RouteRejoinPlanner(
              routingService: routing,
              thresholds: RouteRejoinThresholds.solo,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    RideMapFeature map() =>
        tester.widget<RideMapFeature>(find.byKey(const Key('home-map')));
    map().onRouteChanged!(
      ImportedRoute(
        id: 'where-to-reroute',
        name: 'Where To',
        importedAt: DateTime.utc(2026, 10, 10),
        sourceFileName: 'where-to.gpx',
        paths: const [
          RoutePath(
            kind: RoutePathKind.route,
            points: [
              GeoPoint(latitude: 51, longitude: -1),
              GeoPoint(latitude: 51, longitude: -0.9),
            ],
          ),
        ],
        waypoints: const [],
      ),
    );
    await tester.pump();
    expect(map().rejoinNavigationRoute, isNotNull);
    expect(map().rejoinNavigationRoute!.value, isNull);

    // On the route heading east, then away from it northwards.
    for (final (latitude, longitude, heading) in [
      (51.0, -0.999, 90.0),
      (51.0, -0.998, 90.0),
      (51.0014, -0.9978, 0.0),
      (51.0028, -0.9977, 0.0),
      (51.0042, -0.9976, 0.0),
    ]) {
      platform.emit(
        LocationSample(
          position: rider_domain.GeoPoint(
            latitude: latitude,
            longitude: longitude,
          ),
          recordedAt: DateTime.now().toUtc(),
          accuracyMeters: 5,
          speedMetersPerSecond: 15,
          headingDegrees: heading,
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    expect(engine.spoken, ['Off route. Recalculating directions.']);
    expect(routing.calls, 1);
    expect(map().rejoinNavigationRoute!.value, isNotNull);
    expect(map().rejoinNavigationRoute!.value!.maneuvers, isNotEmpty);
  });

  testWidgets('the free-roam map is the rider\'s own, not a follower\'s (#576)', (
    tester,
  ) async {
    // This backdrop used to pass `canEditRoute: false` — the flag that means
    // "somebody else leads this ride". There is no ride here and no leader, so
    // every route action inherited a refusal with no group behind it: adding a
    // café in free roam failed with "Only the ride leader can replace the group
    // route". The authority is the assertion because it is the thing that was
    // wrong; what it permits is covered in ride_map_feature_test.dart.
    final platform = _RecordingLocationPlatform();
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeMapBackdrop(
            mapStyleMode: mapStyleMode,
            speedLimitDisplay: speedLimitDisplay,
            distanceUnit: DistanceUnit.kilometres,
            locationController: location,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      tester
          .widget<RideMapFeature>(find.byKey(const Key('home-map')))
          .routeAuthority,
      RouteAuthority.personal,
    );
  });

  testWidgets('free roam follows a route without a ride to hold it (#600)', (
    tester,
  ) async {
    // The whole of #600 in one assertion. Free roam used to answer "where do
    // you want to go" by creating a ride — a coordination mode, a code, a
    // lobby — because the map only turned its guidance on for a ride that had
    // started. The route arrives here on its own now, and the map is told it
    // is navigating without any ride being true.
    final platform = _RecordingLocationPlatform();
    final location = ForegroundLocationController(
      DeviceLocationSource(platform),
      (_) async {},
    );
    addTearDown(location.dispose);
    final token = Object();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeMapBackdrop(
            mapStyleMode: mapStyleMode,
            speedLimitDisplay: speedLimitDisplay,
            distanceUnit: DistanceUnit.kilometres,
            locationController: location,
            pendingInAppRoute: PendingInAppRoute(
              route: ImportedRoute(
                id: 'bath',
                name: 'Bath, Somerset',
                importedAt: DateTime.utc(2026, 8, 17, 9),
                sourceFileName: 'search',
                paths: const [
                  RoutePath(
                    kind: RoutePathKind.route,
                    points: [
                      GeoPoint(latitude: 51.44, longitude: -2.58),
                      GeoPoint(latitude: 51.38, longitude: -2.36),
                    ],
                  ),
                ],
                waypoints: const [],
              ),
              reviewNotes: const ['Toll road avoided.'],
            ),
            changeRouteRequestToken: token,
            navigating: true,
          ),
        ),
      ),
    );
    await tester.pump();

    final map = tester.widget<RideMapFeature>(
      find.byKey(const Key('home-map')),
    );
    expect(map.pendingInAppRoute?.route.name, 'Bath, Somerset');
    expect(map.pendingInAppRoute?.reviewNotes, ['Toll road avoided.']);
    // Without the token the map treats the route as one it has already taken
    // and never opens the review.
    expect(map.changeRouteRequestToken, same(token));
    // Navigating, and no ride: the two used to be the same flag, so guidance
    // out here was only reachable by creating one.
    expect(map.navigating, isTrue);
    expect(map.rideStarted, isFalse);
  });

  // #572, #573.
  group(
    'the host hands its top band to the map rather than painting over it',
    () {
      HostMapChrome chrome() => HostMapChrome(
        title: const Text('Where to?'),
        actions: [
          IconButton(
            key: const Key('host-settings'),
            tooltip: 'Settings',
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      );

      testWidgets('the map is given the chrome, not covered by it', (
        tester,
      ) async {
        final platform = _RecordingLocationPlatform();
        final location = ForegroundLocationController(
          DeviceLocationSource(platform),
          (_) async {},
        );
        addTearDown(location.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: HomeMapBackdrop(
                mapStyleMode: mapStyleMode,
                speedLimitDisplay: speedLimitDisplay,
                distanceUnit: DistanceUnit.kilometres,
                locationController: location,
                hostChrome: chrome(),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          tester
              .widget<RideMapFeature>(find.byKey(const Key('home-map')))
              .hostChrome,
          isNotNull,
          reason: 'painting it over the map is what buried the layer menu',
        );
      });

      testWidgets('"Show my location" keeps clear of the bar and of the dock', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final location = ForegroundLocationController(
          DeviceLocationSource(_RecordingLocationPlatform()),
          (_) async {},
        );
        addTearDown(location.dispose);

        Future<Rect> button({required bool navigating}) async {
          await tester.pumpWidget(
            MaterialApp(
              home: HomeMapBackdrop(
                mapStyleMode: mapStyleMode,
                speedLimitDisplay: speedLimitDisplay,
                distanceUnit: DistanceUnit.kilometres,
                enableNativeServices: false,
                locationController: location,
                hostChrome: chrome(),
                navigating: navigating,
              ),
            ),
          );
          await tester.pumpAndSettle();
          return tester.getRect(find.byKey(const Key('home-show-my-location')));
        }

        final browsing = await button(navigating: false);
        expect(
          browsing.bottom,
          lessThan(tester.getRect(find.text('Where to?')).top),
        );
        // Following a route, the foot of the map is the ride dock: Menu, and
        // Stop navigating at a standstill. The button used to sit on both. The
        // dock is never a third of the screen, and nor is the turn card.
        final following = await button(navigating: true);
        expect(following.bottom, lessThan(852 * 2 / 3));
        expect(following.top, greaterThan(852 / 3));
      });

      testWidgets('a build with no platform map keeps its search field and its '
          'way into Settings', (tester) async {
        // The chrome reaches riders through the map's AppBar now. A build
        // without the platform plugins must not therefore lose it entirely.
        final platform = _RecordingLocationPlatform();
        final location = ForegroundLocationController(
          DeviceLocationSource(platform),
          (_) async {},
        );
        addTearDown(location.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: HomeMapBackdrop(
              mapStyleMode: mapStyleMode,
              speedLimitDisplay: speedLimitDisplay,
              distanceUnit: DistanceUnit.kilometres,
              enableNativeServices: false,
              locationController: location,
              hostChrome: chrome(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Where to?'), findsOneWidget);
        expect(find.byKey(const Key('host-settings')), findsOneWidget);
        expect(
          tester
              .getRect(find.text('Where to?'))
              .overlaps(tester.getRect(find.byKey(const Key('host-settings')))),
          isFalse,
        );
      });
    },
  );

  // #577. Free roam lost the rider's position and offered no way back: the
  // recovery control was hidden on `sharing`, which says only that sampling
  // was requested, and nothing restarted the sampler after a background trip.
  group('free roam can be found again without restarting the app', () {
    testWidgets('resuming idle home refreshes one fix without a ride stream', (
      tester,
    ) async {
      final platform = _RecordingLocationPlatform(
        granted: DeviceLocationPermission.always,
      );
      addTearDown(platform.closeStreams);
      // The controller's own restart is exercised by the ride shell, which has
      // called it since #205. What was missing here, and all this asserts, is
      // that free roam asks for it at all.
      final location = _RecordingLocationController(
        DeviceLocationSource(platform),
        (_) async {},
      );
      addTearDown(location.dispose);

      await pump(tester, location: location);
      await tester.pumpAndSettle();
      expect(location.restarts, 0);
      expect(location.refreshes, 1);

      // Through the binding, so forgetting `addObserver` fails here too.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(location.restarts, 0);
      expect(location.refreshes, 2);
    });

    testWidgets(
      'idle home obtains a fix without starting the background sampler',
      (tester) async {
        final platform = _RecordingLocationPlatform(
          granted: DeviceLocationPermission.always,
        );
        final location = ForegroundLocationController(
          DeviceLocationSource(platform),
          (_) async {},
        );
        addTearDown(location.dispose);

        await pump(tester, location: location);
        await tester.pumpAndSettle();

        expect(location.sharing, isFalse);
        expect(location.latestSample, isNotNull);
        expect(platform.streamSubscriptions, 0);
        expect(find.byKey(const Key('home-show-my-location')), findsNothing);
      },
    );

    testWidgets('an authorised rider is restored onto the map on launch', (
      tester,
    ) async {
      final platform = _RecordingLocationPlatform(
        granted: DeviceLocationPermission.always,
      );
      addTearDown(platform.closeStreams);
      final position = ValueNotifier<GeoPoint?>(null);
      addTearDown(position.dispose);
      final location = ForegroundLocationController(
        DeviceLocationSource(platform),
        (_) async {},
      );
      addTearDown(location.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeMapBackdrop(
              mapStyleMode: mapStyleMode,
              speedLimitDisplay: speedLimitDisplay,
              distanceUnit: DistanceUnit.kilometres,
              enableNativeServices: false,
              locationController: location,
              position: position,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(position.value?.latitude, 51.46);
      expect(position.value?.longitude, -2.59);
      expect(find.byKey(const Key('home-show-my-location')), findsNothing);
      expect(platform.streamSubscriptions, 0);
    });
  });
}

/// Answers like a road network would: forwards along the rider's heading,
/// across, and onto the planned route heading south.
class _ForwardLoopRouting implements RoadRoutingService {
  var calls = 0;

  @override
  Future<RoadRouteResult> routeThrough(
    List<GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) async {
    calls += 1;
    final from = waypoints.first;
    final to = waypoints.last;
    final turn = GeoPoint(
      latitude: from.latitude + 0.001,
      longitude: from.longitude,
    );
    final across = GeoPoint(latitude: turn.latitude, longitude: to.longitude);
    return RoadRouteResult(
      points: [from, turn, across, to],
      distanceMeters: 1000,
      duration: const Duration(minutes: 2),
      maneuvers: [
        RoadRouteManeuver(position: turn, type: 'turn', modifier: 'right'),
        RoadRouteManeuver(position: across, type: 'turn', modifier: 'right'),
        RoadRouteManeuver(position: to, type: 'arrive'),
      ],
    );
  }
}

class _RecordingSpokenEngine implements SpokenGuidanceEngine {
  final spoken = <String>[];
  bool configured = false;

  @override
  Future<void> configure() async => configured = true;

  @override
  Future<void> speak(
    String phrase, {
    SpokenAudioClass audioClass = SpokenAudioClass.navigation,
  }) async => spoken.add(phrase);

  @override
  Future<void> stop() async {}
}

class _BlockingDiagnosticsStore implements RideDiagnosticsLogStore {
  final _inner = InMemoryRideDiagnosticsLogStore();
  final _release = Completer<void>();

  void release() {
    if (!_release.isCompleted) _release.complete();
  }

  @override
  Future<void> write({required String rideId, required String text}) async {
    await _release.future;
    await _inner.write(rideId: rideId, text: text);
  }

  @override
  Future<String?> read(String rideId) => _inner.read(rideId);

  @override
  Future<List<RideDiagnosticsLog>> list() => _inner.list();

  @override
  Future<RideDiagnosticsLog?> latest() => _inner.latest();
}

class _RecordingCompletedRideStore implements CompletedRideStore {
  final _inner = InMemoryCompletedRideStore();
  int saveCalls = 0;

  @override
  Future<void> save(CompletedRide ride) async {
    saveCalls += 1;
    await _inner.save(ride);
  }

  @override
  Future<List<CompletedRide>> list() => _inner.list();

  @override
  Future<void> delete(String rideId) => _inner.delete(rideId);
}

/// Records that the backdrop asked for a restart, without standing up the
/// platform stream machinery an actual restart would need. Whether a restart
/// works is `ForegroundLocationController`'s business; whether free roam asks
/// for one is this widget's, and is what #577 was.
class _RecordingLocationController extends ForegroundLocationController {
  _RecordingLocationController(super.source, super.onSample);

  int restarts = 0;
  int refreshes = 0;

  @override
  Future<void> restartAfterForegroundResume() async => restarts += 1;

  @override
  Future<void> refreshIfAuthorized() async => refreshes += 1;
}

/// Counts prompts. The test is about *when* a prompt happens, so the count is
/// the assertion rather than an incidental detail.
class _RecordingLocationPlatform implements DeviceLocationPlatform {
  _RecordingLocationPlatform({this.granted = DeviceLocationPermission.denied});

  final DeviceLocationPermission granted;
  int permissionRequests = 0;
  int currentPositionRequests = 0;

  static final current = LocationSample(
    position: const rider_domain.GeoPoint(latitude: 51.46, longitude: -2.59),
    recordedAt: DateTime.utc(2026, 9, 5, 9),
    accuracyMeters: 5,
  );

  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<DeviceLocationPermission> checkPermission() async => granted;

  @override
  Future<DeviceLocationPermission> requestPermission() async {
    permissionRequests += 1;
    return granted;
  }

  @override
  Future<DeviceLocationPermission> requestBackgroundPermission() async {
    permissionRequests += 1;
    return granted;
  }

  @override
  Future<LocationSample?> lastKnownPosition() async => null;

  @override
  Future<LocationSample> currentPosition() async {
    currentPositionRequests += 1;
    return current;
  }

  /// Counts how many times a native stream was created. A restart is a new
  /// subscription, which is the observable difference (#577).
  int streamSubscriptions = 0;
  final _streams = <StreamController<LocationSample>>[];

  /// Open and silent, which is the state under test: a live subscription that
  /// has delivered nothing. `Stream.empty()` completes at once, and the source
  /// then leaves `sampling` — the opposite of the case being reproduced.
  @override
  Stream<LocationSample> positionStream() {
    streamSubscriptions += 1;
    final controller = StreamController<LocationSample>();
    _streams.add(controller);
    return controller.stream;
  }

  void emit(LocationSample sample) {
    for (final controller in _streams) {
      controller.add(sample);
    }
  }

  Future<void> closeStreams() async {
    for (final controller in _streams) {
      await controller.close();
    }
  }
}
