import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/domain/completed_ride_store.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/route_store.dart';
import 'package:ride_relay/features/map/ride_map.dart';
import 'package:ride_relay/services/auto_ride_recorder_policy.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/gpx_import_source.dart';
import 'package:ride_relay/services/offline_tile_cache.dart';
import 'package:ride_relay/services/route_importer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The map with nobody else on it: what it records unasked, and what it asks
/// before deleting.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Map layers keeps clear of the location prompt before a fix', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final position = ValueNotifier<MapNavigationPosition?>(null);
    addTearDown(position.dispose);
    await _pumpMap(tester, position: position);

    final layers = find.byKey(const Key('free-roam-layers-button'));
    final locate = find.byKey(const Key('free-roam-locate-button'));
    final before = tester.getRect(layers);
    expect(layers.hitTestable(), findsOneWidget);
    expect(locate, findsNothing);

    position.value = MapNavigationPosition(
      point: const GeoPoint(latitude: 51.46, longitude: -2.59),
      recordedAt: _start,
      accuracyMeters: 5,
      speedMetersPerSecond: 0,
    );
    await tester.pumpAndSettle();
    // Home uses the lower slot for “Show my location” until the first fix.
    expect(before.bottom, lessThan(tester.getRect(locate).top));
    expect(tester.getRect(layers), before);
    expect(layers.hitTestable(), findsOneWidget);
    expect(locate.hitTestable(), findsOneWidget);
    await _close(tester);
  });

  group('automatic recording', () {
    late InMemoryCompletedRideStore rides;
    late ValueNotifier<MapNavigationPosition?> position;
    var second = 0;

    setUp(() {
      rides = InMemoryCompletedRideStore();
      position = ValueNotifier(null);
      second = 0;
    });
    tearDown(() => position.dispose());

    /// Due north at 20 m/s, one fix a second.
    Future<void> ride(WidgetTester tester, int seconds) async {
      for (var step = 0; step < seconds; step += 1, second += 1) {
        position.value = MapNavigationPosition(
          point: GeoPoint(latitude: 51.4 + second * 0.00018, longitude: -2.5),
          recordedAt: _start.add(Duration(seconds: second)),
          accuracyMeters: 5,
          speedMetersPerSecond: 20,
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    Future<void> open(
      WidgetTester tester, {
      required bool enabled,
      bool navigating = false,
      bool freeRoam = true,
    }) async {
      SharedPreferences.setMockInitialValues({
        if (enabled) AutoRideRecorderPreferences.enabledKey: true,
      });
      await _pumpMap(
        tester,
        rides: rides,
        position: position,
        navigating: navigating,
        freeRoam: freeRoam,
      );
    }

    testWidgets('is off until it is asked for', (tester) async {
      await open(tester, enabled: false);
      await ride(tester, 80);
      await _close(tester);
      expect(await rides.list(), isEmpty);
    });

    testWidgets('keeps a ride past a kilometre, from its first metre', (
      tester,
    ) async {
      await open(tester, enabled: true);
      await ride(tester, 40);
      expect(find.text('Recording this ride on this phone.'), findsNothing);
      await ride(tester, 40);
      expect(find.text('Recording this ride on this phone.'), findsOneWidget);
      await _close(tester);

      final saved = (await rides.list()).single;
      expect(saved.recordingComplete, isTrue);
      expect(saved.riderCount, 1);
      expect(saved.totalDistanceMeters, closeTo(79 * 20, 15));
      expect(saved.startedAt, _start);
      expect(saved.traveledRoute?.paths.single.points, hasLength(80));
    });

    testWidgets('a shunt round the car park is not a ride', (tester) async {
      await open(tester, enabled: true);
      await ride(tester, 20);
      await _close(tester);
      expect(await rides.list(), isEmpty);
    });

    testWidgets('leaves navigation and group rides to their own recorders', (
      tester,
    ) async {
      await open(tester, enabled: true, navigating: true);
      await ride(tester, 80);
      await _close(tester);
      await open(tester, enabled: true, freeRoam: false);
      await ride(tester, 80);
      await _close(tester);
      expect(await rides.list(), isEmpty);
    });

    testWidgets('a parked bike sends nothing, and the ride still ends', (
      tester,
    ) async {
      await open(tester, enabled: true);
      await ride(tester, 80);
      await tester.pump(const Duration(minutes: 9));
      expect(await rides.list(), isEmpty);
      await tester.pump(const Duration(minutes: 2));
      expect(await rides.list(), hasLength(1));
      await _close(tester);
      expect(await rides.list(), hasLength(1));
    });

    testWidgets('leaving the app keeps what there is, as the same ride', (
      tester,
    ) async {
      await open(tester, enabled: true);
      await ride(tester, 80);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      final checkpoint = (await rides.list()).single;
      expect(checkpoint.recordingComplete, isFalse);

      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await ride(tester, 20);
      await _close(tester);
      final finished = (await rides.list()).single;
      expect(finished.rideId, checkpoint.rideId);
      expect(finished.recordingComplete, isTrue);
      expect(
        finished.totalDistanceMeters,
        greaterThan(checkpoint.totalDistanceMeters),
      );
    });

    testWidgets('switched on in Settings, it works on the way back', (
      tester,
    ) async {
      await open(tester, enabled: false);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      await (await AutoRideRecorderPreferences.load()).setEnabled(true);
      navigator.pop();
      await tester.pumpAndSettle();
      await ride(tester, 80);
      await _close(tester);
      expect(await rides.list(), hasLength(1));
    });
  });

  testWidgets('downloaded maps are deleted only after a confirmation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.flutter.io/maplibre_gl');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'getListOfRegions' ? '[]' : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final cache = await _pumpMap(tester);
    Future<void> ask() async {
      await tester.tap(find.byKey(const Key('free-roam-layers-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Proof-of-concept'), findsNothing);
      expect(find.byKey(const Key('layers-send-suggestions')), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      final clear = find.byKey(const Key('layers-clear-offline-tiles'));
      final close = find.byKey(const Key('sheet-close-button'));
      final header = tester.getCenter(close);
      await tester.scrollUntilVisible(
        clear,
        200,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(close), header);
      await tester.tap(clear);
      await tester.pumpAndSettle();
    }

    await ask();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cache.clears, 0);

    await ask();
    final confirm = find.byKey(const Key('confirm-clear-offline-tiles'));
    expect(
      find.descendant(of: confirm, matching: find.text('Clear map data')),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(confirm).style?.backgroundColor?.resolve({}),
      TecColors.danger,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(cache.clears, 1);
    await _close(tester);
  });
}

final _start = DateTime.utc(2026, 7, 27, 12);

class _CountingCache extends OfflineTileCache {
  _CountingCache({
    required super.rootDirectory,
    required super.configuration,
    required super.httpClient,
  });

  int clears = 0;

  @override
  Future<void> clearAll() async => clears += 1;
}

Future<_CountingCache> _pumpMap(
  WidgetTester tester, {
  CompletedRideStore? rides,
  ValueNotifier<MapNavigationPosition?>? position,
  bool navigating = false,
  bool freeRoam = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final directory = Directory.systemTemp.createTempSync('free-roam');
  addTearDown(() => directory.deleteSync(recursive: true));
  final cache = _CountingCache(
    rootDirectory: directory,
    configuration: const BasemapConfiguration(),
    httpClient: MockClient((_) async => http.Response('', 404)),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: tecTheme(),
      home: RideMapScreen(
        key: UniqueKey(),
        routeStore: InMemoryRouteStore(),
        routeImporter: RouteImporter(source: const _NoFileSource()),
        offlineTileCache: cache,
        navigationPosition: position,
        completedRideStore: rides,
        distanceUnit: DistanceUnit.miles,
        rideStarted: false,
        navigating: navigating,
        hostChrome: freeRoam
            ? HostMapChrome(title: const Text('Search'))
            : null,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return cache;
}

/// Takes the map down and lets what it had started run out.
Future<void> _close(WidgetTester tester) async {
  // The camera follows a moving rider, and a map cannot be disposed while it is
  // still gliding.
  await tester.pumpAndSettle();
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 11));
  await tester.pump();
}

class _NoFileSource implements GpxImportSource {
  const _NoFileSource();

  @override
  Future<PickedGpxFile?> pickGpxFile() async => null;
}
