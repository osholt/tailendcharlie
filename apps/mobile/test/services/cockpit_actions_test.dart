import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/android_auto_navigation_projection.dart';
import 'package:ride_relay/services/carplay_bridge.dart';
import 'package:ride_relay/services/carplay_navigation_projection.dart';

/// Skip stop and Rejoin, between the phone and whichever car it is in.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/cockpit-actions');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<Object?> press(String method, [Object? arguments]) {
    final response = Completer<Object?>();
    messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      (data) => response.complete(
        data == null ? null : channel.codec.decodeEnvelope(data),
      ),
    );
    return response.future;
  }

  Map<String, Object?> androidEvent(String type) => {
    'type': type,
    'routeId': 'route',
    'navigationSessionId': 'route:android-navigation',
    'projectionSequence': 1,
  };

  test('an action that is not offered is not sent at all', () {
    expect(projectCockpitActions(), isEmpty);
    expect(
      projectCockpitActions(
        canSkipNextStop: true,
        nextStopName: 'Cafe',
        offRoute: true,
        canRejoinRoute: true,
      ),
      {
        'canSkipNextStop': true,
        'nextStopName': 'Cafe',
        'offRoute': true,
        'canRejoinRoute': true,
      },
    );
  });

  test('Android Auto gets them beside the actions it already had', () {
    Map<Object?, Object?> actions({bool offered = false}) =>
        projectAndroidAutoNavigationV2(
              sourceId: 'cockpit',
              sequence: 1,
              generatedAt: DateTime.utc(2026, 9, 2),
              ridePhase: 'activeRide',
              route: null,
              navigationEnabled: true,
              guidance: null,
              distanceUnit: DistanceUnit.miles,
              localeIdentifier: 'en-GB',
              speedMetersPerSecond: null,
              journeyProgress: null,
              routeProgress: null,
              followRider: true,
              canPlanRoute: true,
              canFreeRoam: false,
              canStartPreparedRide: false,
              alert: null,
              canSkipNextStop: offered,
              nextStopName: offered ? 'Cafe' : null,
              offRoute: offered,
              canRejoinRoute: offered,
            )['actions']!
            as Map<Object?, Object?>;

    expect(actions().keys, isNot(contains('canSkipNextStop')));
    expect(actions(offered: true), {
      ...actions(),
      'canSkipNextStop': true,
      'nextStopName': 'Cafe',
      'offRoute': true,
      'canRejoinRoute': true,
    });
  });

  test('a stop coming into range does not wait for the throttle', () async {
    final snapshots = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'updateSnapshot') {
        snapshots.add(call.arguments as Map<Object?, Object?>);
      }
      return null;
    });
    var now = DateTime.utc(2026, 8, 2, 12);
    final bridge = CarPlayBridge(channel: channel, clock: () => now);
    addTearDown(bridge.dispose);
    Future<void> publish({String? stop}) {
      now = now.add(const Duration(milliseconds: 100));
      return bridge.publish(
        session: null,
        riderLocations: const [],
        routeAlerts: const [],
        activeHazards: const [],
        canSkipNextStop: stop != null,
        nextStopName: stop,
      );
    }

    await publish();
    expect(snapshots.single.containsKey('actions'), isFalse);
    await publish(stop: 'Cafe');
    await publish(stop: 'Cafe');
    expect(snapshots, hasLength(2), reason: 'the same stop is not news');
    expect(snapshots.last['actions'], {
      'canSkipNextStop': true,
      'nextStopName': 'Cafe',
    });
    await publish(stop: 'Fuel');
    await publish();
    expect(snapshots, hasLength(4));
    expect(snapshots.last.containsKey('actions'), isFalse);
  });

  test('free roam projects active directions without group controls', () async {
    final snapshots = <Map>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'updateSnapshot') snapshots.add(call.arguments as Map);
      return null;
    });
    final bridge = CarPlayBridge(channel: channel);
    addTearDown(bridge.dispose);
    final route = ImportedRoute(
      id: 'solo',
      name: 'Solo',
      importedAt: DateTime.utc(2026),
      sourceFileName: 'solo.gpx',
      paths: const [],
      waypoints: const [],
    );
    for (final enabled in [true, false]) {
      await bridge.publish(
        session: null,
        riderLocations: const [],
        routeAlerts: const [],
        activeHazards: const [],
        route: route,
        surfaceMode: CarPlaySurfaceMode.home,
        canSkipNextStop: true,
        navigationEnabled: enabled,
      );
      expect(snapshots.last['surfaceMode'], 'home');
      for (final key in ['carplayNavigation', 'androidAutoNavigation']) {
        expect(
          snapshots.last[key]['navigationLifecycle']['phase'] == 'navigating',
          enabled,
        );
      }
    }
    expect(snapshots, hasLength(2));
  });

  test('both cars press the same two buttons', () async {
    final pressed = <String>[];
    final otherEvents = <AndroidAutoNavigationHostEvent>[];
    final bridge = CarPlayBridge(
      channel: channel,
      onSkipNextStopRequested: () async => pressed.add('skip'),
      onRejoinRouteRequested: () async => pressed.add('rejoin'),
      onAndroidAutoNavigationHostEvent: (event) async => otherEvents.add(event),
    );
    addTearDown(bridge.dispose);
    const done = {'ok': true, 'error': null};

    expect(await press('skipNextStop'), done);
    expect(await press('rejoinRoute'), done);
    expect(
      await press(
        'androidAutoNavigationEvent',
        androidEvent('skipNextStopRequested'),
      ),
      done,
    );
    expect(
      await press(
        'androidAutoNavigationEvent',
        androidEvent('rejoinRouteRequested'),
      ),
      done,
    );
    expect(pressed, ['skip', 'rejoin', 'skip', 'rejoin']);
    expect(otherEvents, isEmpty);
  });

  test('a refusal says why, and a fault says only that it failed', () async {
    Object failure = const FormatException('There is no stop to skip.');
    final bridge = CarPlayBridge(
      channel: channel,
      onSkipNextStopRequested: () async => throw failure,
    );
    addTearDown(bridge.dispose);

    expect(await press('skipNextStop'), {
      'ok': false,
      'error': 'There is no stop to skip.',
    });
    failure = StateError('internal detail');
    expect(await press('skipNextStop'), {
      'ok': false,
      'error': 'Could not skip that stop.',
    });
    // Nobody is listening for this one.
    final unavailable = await press('rejoinRoute') as Map;
    expect(unavailable['ok'], isFalse);
    expect(unavailable['error'], isNotEmpty);
  });
}
