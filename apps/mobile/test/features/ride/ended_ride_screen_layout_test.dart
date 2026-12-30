import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/controllers/distance_unit_controller.dart';
import 'package:ride_relay/controllers/ride_controller.dart';
import 'package:ride_relay/data/in_memory_event_store.dart';
import 'package:ride_relay/data/in_memory_session_store.dart';
import 'package:ride_relay/features/ride/ended_ride_screen.dart';
import 'package:ride_relay/services/nearby_bridge.dart';
import 'package:ride_relay/services/transport_evidence_ledger.dart';

/// What a rider meets first when a ride is over: sharing it and leaving. How the
/// links behaved is there for whoever asks.
void main() {
  Future<RideController> ended({bool simulation = false}) async {
    var id = 0;
    final controller = RideController(
      InMemoryEventStore(),
      InMemorySessionStore(),
      const _FakeNearbyBridge(),
      idFactory: () => 'id-${id++}',
      random: Random(7),
    );
    await controller.initialize();
    if (simulation) {
      await controller.createSimulationRide();
    } else {
      await controller.createRide('Oliver');
    }
    await controller.startRide();
    await controller.endRide();
    return controller;
  }

  late RideController ride;
  late RideController simulation;
  // Outside the test's fake clock, which would otherwise hold the 24-hour expiry
  // timer an ended ride sets.
  setUp(() async {
    ride = await ended();
    simulation = await ended(simulation: true);
  });
  tearDown(() {
    ride.dispose();
    simulation.dispose();
  });

  Future<void> pump(
    WidgetTester tester,
    RideController controller, {
    Future<void> Function()? onRemoveRide,
    VoidCallback? onSetAside,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: EndedRideScreen(
          controller: controller,
          distanceUnits: DistanceUnitController.forLocale(
            const Locale('en', 'GB'),
          ),
          transportEvidence: TransportEvidenceLedger(
            localRiderId: controller.session!.localRiderId,
          ),
          onRemoveRide: onRemoveRide,
          onSetAside: onSetAside,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sharing comes before the sync details, which start closed', (
    tester,
  ) async {
    await pump(tester, ride);

    final summary = tester.getRect(find.text('Share ride summary'));
    final recap = tester.getRect(find.text('Share ride recap image'));
    final details = find.byKey(const Key('sync-relay-details'));
    expect(recap.top, greaterThan(summary.top));
    expect(recap.bottom, lessThan(844), reason: 'no scrolling to share');
    expect(tester.getRect(details).top, greaterThan(recap.bottom));

    expect(find.byKey(const Key('bluetooth-verdict-card')), findsNothing);
    await tester.ensureVisible(details);
    await tester.tap(find.text('Sync & relay details'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bluetooth-verdict-card')), findsOneWidget);
  });

  testWidgets('there is one way back to the map, named and always on screen', (
    tester,
  ) async {
    var left = 0;
    await pump(tester, ride, onSetAside: () => left++);

    expect(find.text('Back to the map'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to the map'));
    expect(left, 1);
  });

  testWidgets('the way back fits a small phone at twice the text size', (
    tester,
  ) async {
    await pump(tester, ride, size: const Size(320, 568), textScale: 2);
    expect(tester.takeException(), isNull);
    final exit = find.byKey(const Key('leave-ended-ride-screen-button'));
    expect(exit.hitTestable(), findsOneWidget);
    expect(tester.getRect(exit).left, greaterThanOrEqualTo(0));
  });

  testWidgets('a finished simulation is closed, not filed or resumed', (
    tester,
  ) async {
    var removed = 0;
    var setAside = 0;
    await pump(
      tester,
      simulation,
      onRemoveRide: () async => removed++,
      onSetAside: () => setAside++,
    );

    expect(find.text('Simulation finished'), findsOneWidget);
    expect(find.textContaining('already saved'), findsNothing);
    expect(find.textContaining('Relay recovery'), findsNothing);
    expect(find.byKey(const Key('reopen-ended-ride-button')), findsNothing);

    await tester.tap(find.text('Leave simulation'));
    await tester.pumpAndSettle();
    expect(removed, 1);
    expect(setAside, 0);
  });

  testWidgets('360dp at 1.3x scale uses compact AppBar exit without overflow', (
    tester,
  ) async {
    await pump(tester, ride, size: const Size(360, 640), textScale: 1.3);
    expect(tester.takeException(), isNull);
    final exit = find.byKey(const Key('leave-ended-ride-screen-button'));
    expect(exit, findsOneWidget);
    expect(
      find.descendant(of: exit, matching: find.text('Map')),
      findsOneWidget,
    );
  });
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
