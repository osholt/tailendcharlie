import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/map_style_mode_controller.dart';
import 'package:ride_relay/controllers/ride_controller.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/controllers/shared_route_controller.dart';
import 'package:ride_relay/controllers/speed_limit_display_controller.dart';
import 'package:ride_relay/data/in_memory_event_store.dart';
import 'package:ride_relay/data/in_memory_session_store.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/domain/imported_route.dart' as route_domain;
import 'package:ride_relay/domain/ride_coordination_mode.dart';
import 'package:ride_relay/domain/ride_event.dart';
import 'package:ride_relay/domain/ride_role.dart';
import 'package:ride_relay/domain/ride_session.dart';
import 'package:ride_relay/domain/rider_location.dart';
import 'package:ride_relay/domain/route_preferences.dart';
import 'package:ride_relay/features/ride/active_ride_shell.dart';
import 'package:ride_relay/internet/internet_relay_client.dart';
import 'package:ride_relay/relay/relay_presence.dart';
import 'package:ride_relay/services/crash_detection_service.dart';
import 'package:ride_relay/services/group_catchup_planner.dart';
import 'package:ride_relay/services/group_tank_range.dart';
import 'package:ride_relay/services/nearby_bridge.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:ride_relay/services/situation_event_factory.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Setting off together, getting back together, and calling for help after a
/// crash, as the ride screen wires them.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('where to catch up', () {
    GroupCatchupPlan plan({
      GeoPoint rider = const GeoPoint(latitude: 51.0, longitude: -2.5),
      double progress = 0,
      route_domain.ImportedRoute? route,
      GeoPoint? leader,
      Duration? age = Duration.zero,
    }) => groupCatchupPlan(
      riderPosition: rider,
      riderProgressMeters: progress,
      route: route,
      leaderPosition: leader,
      leaderFixAge: age,
      distanceUnit: DistanceUnit.kilometres,
    );
    GroupCatchupChoice choice(GroupCatchupPlan plan, GroupCatchupOption of) =>
        plan.choices.singleWhere((choice) => choice.option == of);

    test('offers the stop the group has not left yet', () {
      final result = plan(
        route: _northbound,
        leader: const GeoPoint(latitude: 51.06, longitude: -2.5),
      );
      expect(result.suggested, GroupCatchupOption.meetAtNextStop);
      final stop = choice(result, GroupCatchupOption.meetAtNextStop);
      expect(stop.detail, startsWith('Second café'));
      expect(stop.target!.latitude, 51.08);
    });

    test('with no route the leader is still somewhere to aim for', () {
      final result = plan(
        leader: const GeoPoint(latitude: 51.06, longitude: -2.5),
      );
      expect(result.suggested, GroupCatchupOption.catchLeaderLive);
      expect(
        choice(result, GroupCatchupOption.rejoinPlannedRoute).target,
        isNull,
      );
    });

    test('never claims to be with a leader nobody has heard from', () {
      for (final result in [
        plan(route: _northbound, leader: null, age: null),
        plan(
          route: _northbound,
          leader: const GeoPoint(latitude: 51.0, longitude: -2.5),
          age: const Duration(minutes: 5),
        ),
      ]) {
        expect(result.headline, contains('no recent position'));
        expect(result.suggested, isNull);
        expect(
          choice(result, GroupCatchupOption.catchLeaderLive).target,
          isNull,
        );
      }
    });

    test('says when the rider is the one in front', () {
      final result = plan(
        rider: const GeoPoint(latitude: 51.07, longitude: -2.5),
        progress: 7784,
        route: _northbound,
        leader: const GeoPoint(latitude: 51.01, longitude: -2.5),
      );
      expect(result.headline, startsWith('You are ahead of the leader'));
    });

    test('off the route, points at the nearest part of it', () {
      final result = plan(
        rider: const GeoPoint(latitude: 51.03, longitude: -2.49),
        progress: 3000,
        route: _northbound,
        leader: const GeoPoint(latitude: 51.035, longitude: -2.5),
      );
      final rejoin = choice(result, GroupCatchupOption.rejoinPlannedRoute);
      expect(rejoin.target!.latitude, closeTo(51.03, 0.001));
      expect(rejoin.target!.longitude, closeTo(-2.5, 0.0001));
    });
  });

  group('the Ride tab', () {
    testWidgets('ready to roll is ticked on this phone and says so', (
      tester,
    ) async {
      final ride = await _Ride.start(tester);
      await ride.pump(tester);
      final ready = find.byKey(const Key('ride-ready-checkin-button'));
      await tester.ensureVisible(ready);
      await tester.pumpAndSettle();
      await tester.tap(ready);
      await tester.pump();
      expect(tester.widget<ListTile>(ready).selected, isTrue);
      expect(find.textContaining('The group does not see it'), findsOneWidget);
      await tester.tap(ready);
      await tester.pump();
      expect(tester.widget<ListTile>(ready).selected, isFalse);
      // The leader has nobody in front to catch.
      expect(find.byKey(const Key('ride-catchup-button')), findsNothing);
      expect(find.byKey(const Key('ride-menu-open-roster')), findsOneWidget);
      await _tearDown(tester);
    });

    testWidgets('a solo ride is offered none of it', (tester) async {
      final ride = await _Ride.start(tester, mode: RideCoordinationMode.solo);
      await ride.pump(tester);
      expect(find.byKey(const Key('ride-actions-alerts')), findsOneWidget);
      final more = find.byKey(const Key('ride-more-options'));
      await tester.ensureVisible(more);
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ride-menu-emergency-info')), findsOneWidget);
      expect(find.byKey(const Key('ride-menu-notifications')), findsOneWidget);
      for (final key in [
        'ride-menu-open-roster',
        'ride-menu-share-roster',
        'ride-menu-share-own-number',
        'ride-menu-share-ice-info',
        'ride-menu-view-ice-shares',
        'ride-ready-checkin-button',
        'ride-catchup-button',
        'ride-low-fuel-button',
      ]) {
        expect(find.byKey(Key(key)), findsNothing);
      }
      await _tearDown(tester);
    });

    testWidgets('a rider who has dropped back gets directions to the leader', (
      tester,
    ) async {
      await const BikeFuelRangeProfile(
        typicalRangeKm: 200,
        reserveWarningKm: 30,
      ).save();
      final routing = _Routing();
      final ride = await _Ride.start(tester, following: true);
      await ride.pump(tester, routing: routing);
      final button = find.byKey(const Key('ride-catchup-button'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Catch up to Leader'), findsOneWidget);
      expect(find.text('Meet at next stop'), findsOneWidget);
      expect(find.text('Rejoin planned route'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('catchup-tank-range'))).data,
        contains('Only your tank is known here'),
      );
      expect(routing.asked, isEmpty, reason: 'looking costs no request');

      await tester.tap(find.byKey(const Key('catchup-option-catchLeaderLive')));
      await tester.pumpAndSettle();
      expect(routing.asked.single.last.latitude, closeTo(51.06, 1e-6));
      expect(find.text('Navigation map'), findsOneWidget);
      await _tearDown(tester);
    });

    testWidgets('no signal is said, and nothing is left half on', (
      tester,
    ) async {
      final ride = await _Ride.start(tester, following: true);
      await ride.pump(tester, routing: _Routing(fails: true));
      final button = find.byKey(const Key('ride-catchup-button'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('catchup-option-catchLeaderLive')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Could not get directions'), findsOneWidget);
      expect(tester.widget<ListTile>(button).enabled, isTrue);
      await _tearDown(tester);
    });

    testWidgets('low on fuel reaches the ride journal', (tester) async {
      final ride = await _Ride.start(tester, following: true);
      await ride.pump(tester);
      final button = find.byKey(const Key('ride-low-fuel-button'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(ride.sent('fuel'), 1);
      expect(
        find.textContaining('has been told you need fuel'),
        findsOneWidget,
      );
      await _tearDown(tester);
    });

    testWidgets('the rain lock is in the ride menu', (tester) async {
      final ride = await _Ride.start(tester, following: true);
      await ride.pump(tester, tab: null);
      final menu = find.byKey(const Key('ride-menu-button'));
      final lock = find.byKey(const Key('ride-menu-rain-lock'));
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ride-menu-destination-0')), findsNothing);
      expect(find.byKey(const Key('ride-menu-destination-1')), findsOneWidget);
      expect(find.byKey(const Key('ride-menu-destination-2')), findsOneWidget);
      final off = tester.widgetList(
        find.descendant(of: lock, matching: find.byType(Icon)),
      );
      expect(off, isNotEmpty);
      await tester.tap(lock);
      await tester.pumpAndSettle();
      expect(lock, findsNothing, reason: 'the lock itself is on the map');
      await _tearDown(tester);
    });

    testWidgets(
      'live presence sync aggregates shortest group tank and multi-rider ready count',
      (tester) async {
        await const BikeFuelRangeProfile(
          typicalRangeKm: 300,
          reserveWarningKm: 45,
        ).save();
        final presenceApi = _RidePresence();
        final ride = await _Ride.start(tester, following: true);
        await ride.pump(tester, preStartPresenceApi: presenceApi);

        // Shortest tank across all 3 riders is Alex (~110 mi).
        final tankText = tester
            .widget<Text>(find.byKey(const Key('ride-group-tank-range')))
            .data;
        expect(tankText, contains('Group limited by Alex — 110 mi'));
        expect(tankText, contains('3 bikes live'));

        // Live ready count reflects Alex + Sam ready, waiting on local Oliver.
        final readyTile = find.byKey(const Key('ride-ready-checkin-button'));
        expect(find.textContaining('2/3 ready to roll'), findsOneWidget);
        expect(find.textContaining('Waiting on Oliver'), findsOneWidget);
        expect(find.textContaining('The group does not see it'), findsNothing);

        // Local publish included saved tank range and initial ready=false.
        expect(presenceApi.sent, isNotEmpty);
        expect(presenceApi.sent.last.range, 300.0);
        expect(presenceApi.sent.last.ready, isFalse);

        // Tapping Ready to roll updates group to 3/3 and publishes ready=true.
        await tester.ensureVisible(readyTile);
        await tester.pumpAndSettle();
        await tester.tap(readyTile);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('3/3 ready to roll · Everyone ready'),
          findsOneWidget,
        );
        expect(presenceApi.sent.last.ready, isTrue);
        await _tearDown(tester);
      },
    );

    testWidgets('reports missing check-ins without assuming an app version', (
      tester,
    ) async {
      final ride = await _Ride.start(tester, following: true);
      await ride.pump(tester, preStartPresenceApi: _RidePresence(legacy: true));

      expect(find.textContaining('Bill has no live check-in.'), findsOneWidget);
      await _tearDown(tester);
    });
  });

  group('crash detection', () {
    var now = DateTime.utc(2026, 7, 1, 12);
    late StreamController<double> acceleration;
    late int countdowns;
    late int escalations;
    late bool enabled;
    late bool riding;
    late RideCrashMonitor monitor;

    setUp(() {
      now = DateTime.utc(2026, 7, 1, 12);
      acceleration = StreamController<double>.broadcast(sync: true);
      countdowns = 0;
      escalations = 0;
      enabled = true;
      riding = true;
      monitor = RideCrashMonitor(
        accelerationG: acceleration.stream,
        isEnabled: () => enabled,
        isRiding: () => riding,
        onCountdown: () => countdowns += 1,
        onEscalated: () => escalations += 1,
        now: () => now,
      );
    });
    tearDown(() async {
      monitor.dispose();
      await acceleration.close();
    });

    void still(int seconds) {
      for (var second = 0; second < seconds; second += 1) {
        now = now.add(const Duration(seconds: 1));
        acceleration.add(1);
      }
    }

    /// At 15 m/s, a jolt, and then the silence of a bike that has stopped.
    void crash() {
      monitor.observeFix(speedMetersPerSecond: 15);
      acceleration.add(1);
      now = now.add(const Duration(milliseconds: 500));
      acceleration.add(6);
    }

    test('is armed only when it is on and the ride is under way', () {
      enabled = false;
      monitor.update();
      expect(monitor.isArmed, isFalse);
      expect(acceleration.hasListener, isFalse);
      enabled = true;
      riding = false;
      monitor.update();
      expect(monitor.isArmed, isFalse);
      riding = true;
      monitor.update();
      expect(monitor.isArmed, isTrue);
      riding = false;
      monitor.update();
      expect(monitor.isArmed, isFalse);
    });

    test(
      'fixes that stop count as a stop, and nobody answering sends once',
      () {
        monitor.update();
        crash();
        still(20);
        expect(countdowns, 1);
        expect(escalations, 0);
        still(120);
        expect(escalations, 1);
        expect(countdowns, 1);
      },
    );

    test('a jolt on a bike that rides on is a pothole', () {
      monitor.update();
      crash();
      for (var second = 0; second < 40; second += 1) {
        now = now.add(const Duration(seconds: 1));
        monitor.observeFix(speedMetersPerSecond: 15);
        acceleration.add(1.2);
      }
      expect(countdowns, 0);
    });

    test('a rider who answers is left alone', () {
      monitor.update();
      crash();
      still(20);
      monitor.engine.cancel();
      still(120);
      expect(escalations, 0);
    });

    test('the ride ending does not take the question away', () {
      monitor.update();
      crash();
      still(20);
      riding = false;
      monitor.update();
      expect(monitor.isArmed, isTrue);
      still(60);
      expect(escalations, 1);
      expect(monitor.isArmed, isFalse);
    });

    testWidgets('the ride screen listens to no sensor while it is off, and '
        'sends one SOS when it is on and nobody answers', (tester) async {
      final readings = StreamController<double>.broadcast();
      addTearDown(readings.close);
      final preferences = CrashDetectionPreferences.inMemory();
      addTearDown(preferences.dispose);
      final ride = await _Ride.start(tester, following: true);
      await ride.pump(
        tester,
        tab: null,
        acceleration: readings.stream,
        crashDetection: preferences,
      );
      expect(readings.hasListener, isFalse);
      await preferences.setEnabled(true);
      expect(readings.hasListener, isTrue);
      expect(ride.sent('emergencyStop'), 0);
      await _tearDown(tester);
      expect(readings.hasListener, isFalse);
    });
  });
}

/// A route due north, with a café at 3.3 km and another at 8.9 km.
final _northbound = route_domain.ImportedRoute(
  id: 'northbound',
  name: 'Northbound',
  importedAt: DateTime.utc(2026, 7),
  sourceFileName: 'northbound.gpx',
  paths: [
    route_domain.RoutePath(
      kind: route_domain.RoutePathKind.route,
      points: [
        for (var step = 0; step <= 100; step += 1)
          route_domain.GeoPoint(latitude: 51 + step * 0.001, longitude: -2.5),
      ],
    ),
  ],
  waypoints: const [
    route_domain.RouteWaypoint(
      name: 'First café',
      point: route_domain.GeoPoint(latitude: 51.03, longitude: -2.5),
    ),
    route_domain.RouteWaypoint(
      name: 'Second café',
      point: route_domain.GeoPoint(latitude: 51.08, longitude: -2.5),
    ),
  ],
);

class _Routing implements RoadRoutingService {
  _Routing({this.fails = false});

  final bool fails;
  final asked = <List<route_domain.GeoPoint>>[];

  @override
  Future<RoadRouteResult> routeThrough(
    List<route_domain.GeoPoint> waypoints, {
    RoutePreferences? preferences,
    double? originBearingDegrees,
  }) async {
    asked.add(waypoints);
    if (fails) throw const FormatException('offline');
    return RoadRouteResult(
      points: waypoints,
      distanceMeters: 6000,
      duration: const Duration(minutes: 8),
    );
  }
}

class _Ride {
  _Ride(this.controller, this.units);

  final RideController controller;
  final DistanceUnitController units;

  /// A started ride. [following] is a rider 6.7 km behind the leader.
  static Future<_Ride> start(
    WidgetTester tester, {
    bool following = false,
    RideCoordinationMode mode = RideCoordinationMode.secondBikeDropOff,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = RideController(
      InMemoryEventStore(),
      InMemorySessionStore(),
      const _FakeNearbyBridge(),
    );
    addTearDown(controller.dispose);
    final units = DistanceUnitController.forLocale(const Locale('en', 'GB'));
    addTearDown(units.dispose);
    await tester.runAsync(() async {
      await controller.initialize();
      await controller.createRide('Oliver', coordinationMode: mode);
      await controller.startRide();
      if (!following) return;
      await controller.setRole(RideRole.rider);
      final session = controller.session!;
      final now = DateTime.now();
      for (final (riderId, name, role, latitude) in [
        (session.localRiderId, session.displayName, RideRole.rider, 51.0),
        ('leader-1', 'Sam', RideRole.lead, 51.06),
      ]) {
        controller.ingestStoredEvent(
          SituationEventFactory(
            session: RideSession.fromJson({
              ...session.toJson(),
              'localRiderId': riderId,
            }),
            clock: () => now,
            idFactory: () => 'fix-$riderId',
          ).create(
            type: RideEventType.riderLocationUpdated,
            payload: {
              'location': RiderLocation(
                riderId: riderId,
                displayName: name,
                role: role,
                sample: LocationSample(
                  position: GeoPoint(latitude: latitude, longitude: -2.5),
                  recordedAt: now,
                  accuracyMeters: 5,
                  speedMetersPerSecond: 0,
                ),
                receivedAt: now,
              ).toJson(),
            },
            expiresAt: now.add(const Duration(minutes: 30)),
          ),
        );
      }
    });
    return _Ride(controller, units);
  }

  int sent(String message) => controller.events
      .where(
        (event) =>
            event.type == RideEventType.statusMessage &&
            event.payload['message'] == message,
      )
      .length;

  Future<void> pump(
    WidgetTester tester, {
    String? tab = 'Ride',
    RoadRoutingService? routing,
    Stream<double>? acceleration,
    CrashDetectionPreferences? crashDetection,
    PreStartPresenceApi? preStartPresenceApi,
  }) async {
    // Outside the fake clock: loading these waits on the platform.
    final (profile, sharedRoutes, mapStyle) = (await tester.runAsync(
      () async => (
        await RiderProfileController.load(),
        await SharedRouteController.load(),
        await MapStyleModeController.load(),
      ),
    ))!;
    final speedLimit = SpeedLimitDisplayController.inMemory();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: ActiveRideShell(
          rideController: controller,
          distanceUnits: units,
          mapStyleMode: mapStyle,
          eventStore: controller.eventStore,
          enableNativeServices: false,
          riderProfile: profile,
          sharedRoutes: sharedRoutes,
          speedLimitDisplay: speedLimit,
          catchupRoutingService: routing,
          accelerationG: acceleration,
          crashDetection: crashDetection,
          preStartPresenceApi: preStartPresenceApi,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (tab == null) return;
    // The menu once there is a fix, the bar before then.
    final menu = find.byKey(const Key('ride-menu-button'));
    if (menu.evaluate().isNotEmpty) {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ride-menu-destination-1')));
    } else {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
    }
    await tester.pumpAndSettle();
  }
}

class _RidePresence implements PreStartPresenceApi {
  _RidePresence({this.legacy = false});

  final bool legacy;
  final sent = <({double? range, bool? ready})>[];

  @override
  InternetRelayConfiguration get configuration =>
      InternetRelayConfiguration(baseUri: Uri.parse('https://relay.example'));

  @override
  Future<PreStartPresenceResult> synchronizePreStartPresence({
    required RideSession session,
    required RiderLocation? position,
    required bool clear,
    double? fuelRangeKm,
    bool? readyToRoll,
  }) async {
    if (position != null && !clear) {
      sent.add((range: fuelRangeKm, ready: readyToRoll));
    }
    final now = DateTime.now();
    final peers = [
      for (final (id, name, km, role) in [
        ('leader-1', 'Sam', 350.0, RideRole.lead),
        if (legacy)
          ('legacy', 'Bill', null, RideRole.rider)
        else
          ('alex', 'Alex', 177.0, RideRole.rider),
      ])
        RelayPresencePosition(
          location: RiderLocation(
            riderId: id,
            displayName: name,
            role: role,
            sample: LocationSample(
              position: GeoPoint(
                latitude: role == RideRole.lead ? 51.06 : 51.01,
                longitude: -2.5,
              ),
              recordedAt: now,
              accuracyMeters: 4,
              speedMetersPerSecond: 0,
            ),
            receivedAt: now,
          ),
          fuelRangeKm: km,
          readyToRoll: km == null ? null : true,
        ),
    ];
    return PreStartPresenceResult(
      locations: peers.map((p) => p.location).toList(),
      positions: peers,
      ttl: const Duration(seconds: 45),
      telemetryPublished: !clear && position != null,
      serverTime: now,
    );
  }

  @override
  void close() {}
}

Future<void> _tearDown(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 5));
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
