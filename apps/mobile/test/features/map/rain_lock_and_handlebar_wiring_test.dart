import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/geo_point.dart' as awareness_geo;
import 'package:ride_relay/domain/hazard.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/domain/quick_message.dart';
import 'package:ride_relay/domain/route_store.dart';
import 'package:ride_relay/features/map/discovery_layer_toggles.dart';
import 'package:ride_relay/features/map/ride_map.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:ride_relay/services/gpx_import_source.dart';
import 'package:ride_relay/services/handlebar_controller.dart';
import 'package:ride_relay/services/offline_tile_cache.dart';
import 'package:ride_relay/services/rain_lock_controller.dart';
import 'package:ride_relay/services/received_quick_message.dart';
import 'package:ride_relay/services/route_importer.dart';
import 'package:ride_relay/services/route_weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'maplibre_recording_harness.dart';

/// The rain lock, the handlebar controller, the rain radar and the bend and
/// sunset notices, as the riding map wires them together.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('rain lock', () {
    testWidgets('blocks the map and the dock, but SOS is still one tap', (
      tester,
    ) async {
      final lock = RainLockController();
      addTearDown(lock.dispose);
      final rider = _Rider();
      await _pumpMap(tester, rider, rainLock: lock);
      final camera = _map(tester);
      lock.lock();
      await tester.pump();
      final before = camera.camera.center;

      await tester.dragFrom(const Offset(195, 400), const Offset(120, 90));
      await tester.pump();
      expect(camera.camera.center, before, reason: 'a wet drag moves nothing');

      await tester.tap(
        find.byKey(const Key('report-sighting-button')),
        warnIfMissed: false,
      );
      await tester.tap(
        find.byKey(const Key('leave-ride-button')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(rider.reports, 0);
      expect(rider.leaves, 0);

      await tester.tap(find.byKey(const Key('emergency-alert-button')));
      await tester.pump();
      expect(rider.sos, 1);
      expect(lock.locked, isTrue, reason: 'asking for help unlocks nothing');
      await _finish(tester);
    });

    testWidgets('its pill stands on the dock, clear of the map and of SOS', (
      tester,
    ) async {
      for (final size in const [
        Size(390, 844),
        Size(360, 640),
        Size(844, 390),
      ]) {
        final lock = RainLockController();
        addTearDown(lock.dispose);
        await _pumpMap(tester, _Rider(), rainLock: lock, size: size);
        final dock = find.byKey(const Key('ride-dock'));
        final before = tester.getRect(dock);
        lock.lock();
        await tester.pump();
        await tester.pump();
        final pill = tester.getRect(find.byKey(const Key('rain-lock-pill')));
        final sos = tester.getRect(
          find.byKey(const Key('emergency-alert-button')),
        );
        expect(pill.height, 72, reason: '$size');
        expect(tester.getRect(dock), before, reason: 'the dock stays put');
        expect(pill.bottom, lessThanOrEqualTo(before.top), reason: '$size');
        expect(before.top - pill.bottom, lessThan(24), reason: '$size');
        expect(pill.overlaps(sos), isFalse, reason: '$size');
        expect(pill.contains(size.center(Offset.zero)), isFalse);
        tester.takeException();
        await _finish(tester);
      }
    });

    testWidgets('fades what it switches off, and never SOS', (tester) async {
      final lock = RainLockController();
      addTearDown(lock.dispose);
      await _pumpMap(tester, _Rider(), rainLock: lock);
      double opacityOf(String key) => tester
          .widgetList<Opacity>(
            find.ancestor(
              of: find.descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(Text),
              ),
              matching: find.byType(Opacity),
            ),
          )
          .fold(1, (total, widget) => total * widget.opacity);

      for (final locked in [false, true, false]) {
        locked ? lock.lock() : lock.unlock();
        await tester.pump();
        for (final key in ['report-sighting-button', 'leave-ride-button']) {
          expect(opacityOf(key), locked ? 0.45 : 1, reason: '$key $locked');
        }
        expect(opacityOf('emergency-alert-button'), 1);
      }
      await _finish(tester);
    });

    testWidgets('SOS gets through held sideways too', (tester) async {
      final lock = RainLockController()..lock();
      addTearDown(lock.dispose);
      final rider = _Rider();
      await _pumpMap(tester, rider, rainLock: lock, size: const Size(844, 390));

      await tester.tap(find.byKey(const Key('emergency-alert-button')));
      await tester.pump();
      expect(rider.sos, 1);
      tester.takeException();
      await _finish(tester);
    });

    testWidgets('a tap does not unlock it and a 1.5 second hold does', (
      tester,
    ) async {
      final lock = RainLockController()..lock();
      addTearDown(lock.dispose);
      await _pumpMap(tester, _Rider(), rainLock: lock);
      expect(find.text('Rain lock · Hold 1.5 s to unlock'), findsOneWidget);

      final pill = find.byKey(const Key('rain-lock-pill'));
      await tester.tap(pill);
      await tester.pump(const Duration(seconds: 2));
      expect(lock.locked, isTrue);

      final hold = await tester.startGesture(tester.getCenter(pill));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      await hold.up();
      await tester.pump();
      expect(lock.locked, isFalse);
      expect(pill, findsNothing);
      await _finish(tester);
    });

    testWidgets('a map given no controller has a lock of its own', (
      tester,
    ) async {
      await _pumpMap(tester, _Rider());
      expect(find.byKey(const Key('rain-lock-barrier')), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pump();
      expect(find.byKey(const Key('rain-lock-barrier')), findsOneWidget);
      await _finish(tester);
    });
  });

  group('handlebar controller', () {
    testWidgets('zooms, reports, mutes and takes the lock on and off', (
      tester,
    ) async {
      final lock = RainLockController();
      addTearDown(lock.dispose);
      final rider = _Rider();
      await _pumpMap(tester, rider, rainLock: lock);
      final camera = _map(tester);

      final zoom = camera.camera.zoom;
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.pump();
      expect(camera.camera.zoom, closeTo(zoom - 1, 0.001));
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pump();
      expect(camera.camera.zoom, closeTo(zoom, 0.001));

      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      expect(rider.mutes, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      expect(lock.locked, isTrue);
      // The lock is for the glass. A pressed button is meant.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pump();
      expect(rider.reports, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      expect(lock.locked, isFalse);
      await _finish(tester);
    });

    testWidgets('a pan is north on the screen and recentre comes back', (
      tester,
    ) async {
      await _pumpMap(tester, _Rider());
      final camera = _map(tester);
      final before = camera.camera.center;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(camera.camera.center.latitude, greaterThan(before.latitude));

      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(camera.camera.center.latitude, closeTo(before.latitude, 0.02));
      await _finish(tester);
    });

    testWidgets('a layout chosen in Settings works on the way back', (
      tester,
    ) async {
      await _pumpMap(tester, _Rider());
      final camera = _map(tester);
      final zoom = camera.camera.zoom;
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      final settings = await HandlebarControllerPreferences.load();
      addTearDown(settings.dispose);
      await settings.setPreset(HandlebarControllerPreset.disabled);
      navigator.pop();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.pump();
      expect(camera.camera.zoom, zoom, reason: 'switched off in Settings');
      await _finish(tester);
    });

    testWidgets('acknowledge answers the rider asking for help', (
      tester,
    ) async {
      final rider = _Rider();
      await _pumpMap(tester, rider, alerts: [_sosFromKate]);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(rider.acknowledged, ['kate-sos']);
      await _finish(tester);
    });
  });

  group('rain radar', () {
    testWidgets('is off, and asks for nothing until it is turned on', (
      tester,
    ) async {
      final requests = <Uri>[];
      await _pumpMap(tester, _Rider(), radar: _radar(requests));
      await tester.pump(const Duration(minutes: 11));
      expect(requests, isEmpty);
      expect(find.byKey(const Key('rain-radar-layer')), findsNothing);

      // From the sheet the ride menu opens, which is not the map's own.
      await RainRadarLayerPreference.save(true);
      await tester.pump();
      await tester.pump();
      expect(requests, hasLength(1));
      final tiles = tester.widget<TileLayer>(
        find.descendant(
          of: find.byKey(const Key('rain-radar-layer')),
          matching: find.byType(TileLayer),
        ),
      );
      expect(tiles.urlTemplate, contains('/v2/radar/frame/256/'));
      expect(tiles.maxNativeZoom, 7);
      expect(tiles.tileDisplay, const TileDisplay.instantaneous(opacity: 0.55));

      await RainRadarLayerPreference.save(false);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('rain-radar-layer')), findsNothing);
      await tester.pump(const Duration(minutes: 30));
      expect(requests, hasLength(1));
      await _finish(tester);
    });

    testWidgets('says so once when there is no signal', (tester) async {
      SharedPreferences.setMockInitialValues({
        RainRadarLayerPreference.preferenceKey: true,
      });
      await _pumpMap(
        tester,
        _Rider(),
        radar: RainRadarLayerService(
          client: MockClient((_) async => throw const SocketException('off')),
        ),
      );
      expect(find.textContaining('Rain radar is unavailable'), findsOneWidget);
      expect(find.byKey(const Key('rain-radar-layer')), findsNothing);

      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Rain radar is unavailable'), findsNothing);
      await tester.pump(const Duration(minutes: 5));
      await tester.pump();
      expect(find.textContaining('Rain radar is unavailable'), findsNothing);
      await _finish(tester);
    });

    testWidgets('the toggle is off by default and remembered', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: RainRadarLayerToggle())),
      );
      await tester.pump();
      final toggle = find.byKey(const Key('rain-radar-layer-toggle'));
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      await tester.tap(toggle);
      await tester.pump();
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(await RainRadarLayerPreference.load(), isTrue);
    });

    testWidgets(
      'is drawn on the native map as well, and only when on',
      (tester) async {
        final requests = <Uri>[];
        final calls = await recordMapLibreStyleSetUp(
          tester,
          _mapApp(
            _Rider(),
            radar: _radar(requests),
            basemap: const BasemapConfiguration(
              styleUrl: 'https://tiles.example.test/style.json',
              attribution: 'Example contributors',
            ),
          ),
        );
        List<MethodCall> radarCalls() => [
          for (final call in calls)
            if ('${call.arguments}'.contains('ride-relay-rain-radar')) call,
        ];
        expect(radarCalls(), isEmpty);
        expect(requests, isEmpty);

        await RainRadarLayerPreference.save(true);
        for (var turn = 0; turn < 10; turn += 1) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(radarCalls().map((call) => call.method), [
          'style#addSource',
          'rasterLayer#add',
        ]);
        expect(
          (radarCalls().last.arguments as Map)['belowLayerId'],
          'ride-relay-discovery-line-casing',
        );

        await RainRadarLayerPreference.save(false);
        for (var turn = 0; turn < 10; turn += 1) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(radarCalls().skip(2).map((call) => call.method), [
          'style#removeLayer',
          'style#removeSource',
        ]);
        await _finish(tester);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });

  group('bend and sunset notices', () {
    testWidgets('a hairpin is named on the way in and gone once passed', (
      tester,
    ) async {
      final position = ValueNotifier<MapNavigationPosition?>(null);
      addTearDown(position.dispose);
      await _pumpMap(tester, _Rider(), route: _hairpin, position: position);
      final glance = find.byKey(const Key('hairpin-glance'));

      Future<void> rideTo(double latitude, double longitude, int second) async {
        position.value = MapNavigationPosition(
          point: GeoPoint(latitude: latitude, longitude: longitude),
          recordedAt: _start.add(Duration(seconds: second)),
          speedMetersPerSecond: 14,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }

      await rideTo(51.4605, -2.5, 0);
      expect(glance, findsNothing, reason: 'about 900 m short of it');
      await rideTo(51.4660, -2.5, 40);
      expect(glance, findsOneWidget);
      expect(find.textContaining('Hairpin right in '), findsOneWidget);
      final alone = tester.getSize(glance);
      expect(alone.height, lessThanOrEqualTo(56), reason: 'one line');
      await rideTo(51.4650, -2.4996, 80);
      expect(glance, findsNothing);
      await _finish(tester);
    });

    testWidgets('a hairpin to the left says left', (tester) async {
      final position = ValueNotifier<MapNavigationPosition?>(null);
      addTearDown(position.dispose);
      await _pumpMap(
        tester,
        _Rider(),
        // The same road ridden the other way.
        route: _routeOf(
          'hairpin-left',
          _hairpin.paths.single.points.reversed.toList(),
        ),
        position: position,
      );
      position.value = MapNavigationPosition(
        point: const GeoPoint(latitude: 51.4660, longitude: -2.4996),
        recordedAt: _start,
        speedMetersPerSecond: 14,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('Hairpin left in '), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('arriving after dark is said at a standstill, by day it is '
        'not, and a rider who needs help outranks it', (tester) async {
      final note = find.byKey(const Key('sunset-eta-note'));
      Future<void> pumpAt(
        DateTime clock, {
        List<RideQuickMessageAlert> alerts = const [],
      }) async {
        final position = ValueNotifier<MapNavigationPosition?>(null);
        addTearDown(position.dispose);
        await _pumpMap(
          tester,
          _Rider(),
          position: position,
          clock: () => clock,
          route: _withDuration,
          alerts: alerts,
        );
        for (var second = 0; second < 3; second += 1) {
          position.value = MapNavigationPosition(
            point: const GeoPoint(latitude: 51.46, longitude: -2.5),
            recordedAt: _start.add(Duration(seconds: second)),
            speedMetersPerSecond: 0,
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await pumpAt(DateTime.utc(2026, 12, 21, 20));
      expect(note, findsOneWidget);
      expect(find.textContaining('After dark (sunset '), findsOneWidget);
      await _finish(tester);

      await pumpAt(DateTime.utc(2026, 12, 21, 20), alerts: [_sosFromKate]);
      expect(note, findsNothing);
      await _finish(tester);

      await pumpAt(DateTime.utc(2026, 6, 21, 11));
      expect(note, findsNothing);
      await _finish(tester);
    });
  });
}

final _start = DateTime.utc(2026, 7, 27, 12);

class _Rider {
  int sos = 0;
  int leaves = 0;
  int reports = 0;
  int mutes = 0;
  final acknowledged = <String>[];
}

final _sosFromKate = RideQuickMessageAlert(
  message: ReceivedQuickMessage(
    eventId: 'kate-sos',
    senderRiderId: 'kate',
    senderDisplayName: 'Kate',
    label: QuickMessage.emergencyStop.label,
    priority: QuickMessage.emergencyStop.priority,
    raisedAt: _start,
    raisedFromLocalRider: false,
    message: QuickMessage.emergencyStop,
    raisedAtPosition: const awareness_geo.GeoPoint(
      latitude: 51.46,
      longitude: -2.5,
    ),
  ),
);

RainRadarLayerService _radar(List<Uri> requests) => RainRadarLayerService(
  client: MockClient((request) async {
    requests.add(request.url);
    return http.Response(
      jsonEncode({
        'radar': {
          'past': [
            {
              'time': DateTime.now().millisecondsSinceEpoch ~/ 1000 - 300,
              'path': '/v2/radar/frame',
            },
          ],
        },
      }),
      200,
    );
  }),
);

MapController _map(WidgetTester tester) => MapController.of(
  tester.element(
    find
        .descendant(
          of: find.byType(FlutterMap),
          matching: find.byType(MarkerLayer),
        )
        .first,
  ),
);

Widget _mapApp(
  _Rider rider, {
  RainLockController? rainLock,
  RainRadarLayerService? radar,
  List<RideQuickMessageAlert> alerts = const [],
  ImportedRoute? route,
  ValueNotifier<MapNavigationPosition?>? position,
  DateTime Function()? clock,
  BasemapConfiguration basemap = const BasemapConfiguration(),
}) {
  final directory = Directory.systemTemp.createTempSync('rain-lock-wiring');
  addTearDown(() => directory.deleteSync(recursive: true));
  final messages = ValueNotifier(alerts);
  addTearDown(messages.dispose);
  final here = ValueNotifier<GeoPoint?>(
    position == null ? const GeoPoint(latitude: 51.46, longitude: -2.5) : null,
  );
  addTearDown(here.dispose);
  return MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    home: RideMapScreen(
      key: UniqueKey(),
      routeStore: InMemoryRouteStore(route ?? _route),
      routeImporter: RouteImporter(source: const _NoFileSource()),
      offlineTileCache: OfflineTileCache(
        rootDirectory: directory,
        configuration: basemap,
        httpClient: MockClient((_) async => http.Response('', 404)),
      ),
      currentPosition: here,
      navigationPosition: position,
      rainLockController: rainLock,
      rainRadarService: radar,
      clock: clock,
      quickMessageAlerts: messages,
      onToggleMute: () => rider.mutes += 1,
      onAcknowledgeQuickMessage: (message) async =>
          rider.acknowledged.add(message.eventId),
      onEmergencyAlert: () async => rider.sos += 1,
      onLeaveRide: () async => rider.leaves += 1,
      onReportHazard: (HazardType _) async => rider.reports += 1,
    ),
  );
}

Future<void> _pumpMap(
  WidgetTester tester,
  _Rider rider, {
  RainLockController? rainLock,
  RainRadarLayerService? radar,
  List<RideQuickMessageAlert> alerts = const [],
  ImportedRoute? route,
  ValueNotifier<MapNavigationPosition?>? position,
  DateTime Function()? clock,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _mapApp(
      rider,
      rainLock: rainLock,
      radar: radar,
      alerts: alerts,
      route: route,
      position: position,
      clock: clock,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Takes the map down and lets what it had started run out.
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 11));
  await tester.pump();
}

final _route = _routeOf('rain-lock', const [
  GeoPoint(latitude: 51.46, longitude: -2.5),
  GeoPoint(latitude: 51.47, longitude: -2.49),
]);

final _withDuration = _routeOf('sunset', const [
  GeoPoint(latitude: 51.46, longitude: -2.5),
  GeoPoint(latitude: 51.47, longitude: -2.49),
], duration: const Duration(minutes: 10));

/// North for a kilometre, right round, and back south 28 m to the east.
final _hairpin = _routeOf('hairpin', [
  for (var step = 0; step <= 50; step += 1)
    GeoPoint(latitude: 51.46 + step * 0.00018, longitude: -2.5),
  for (var step = 50; step >= 0; step -= 1)
    GeoPoint(latitude: 51.46 + step * 0.00018, longitude: -2.4996),
]);

ImportedRoute _routeOf(
  String id,
  List<GeoPoint> points, {
  Duration? duration,
}) => ImportedRoute(
  id: id,
  name: id,
  importedAt: DateTime.utc(2026, 7, 27),
  sourceFileName: '$id.gpx',
  paths: [RoutePath(kind: RoutePathKind.track, points: points)],
  waypoints: const [],
  plannedDuration: duration,
);

class _NoFileSource implements GpxImportSource {
  const _NoFileSource();

  @override
  Future<PickedGpxFile?> pickGpxFile() async => null;
}
