import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/navigation_guidance.dart';
import 'package:ride_relay/services/navigation_language.dart';
import 'package:ride_relay/services/road_routing.dart';
import 'package:ride_relay/services/spoken_guidance_schedule.dart';

void main() {
  tearDown(() {
    NavigationLanguage.currentLocale = const Locale('en', 'GB');
  });

  ImportedRoute sampleRoute({
    ({String language, String text, String? verbal})? localizedTurn,
  }) => ImportedRoute(
    id: 'route-1',
    name: 'Test Loop',
    importedAt: DateTime.utc(2026, 12, 30),
    sourceFileName: 'test.gpx',
    paths: const [
      RoutePath(
        name: 'Track',
        kind: RoutePathKind.track,
        points: [
          GeoPoint(latitude: 51.45, longitude: -2.59),
          GeoPoint(latitude: 51.46, longitude: -2.59),
          GeoPoint(latitude: 51.46, longitude: -2.58),
        ],
      ),
    ],
    waypoints: const [],
    maneuvers: [
      RoadRouteManeuver(
        position: const GeoPoint(latitude: 51.455, longitude: -2.59),
        type: 'turn',
        modifier: 'left',
        localizedInstruction: localizedTurn,
      ),
      const RouteManeuver(
        position: GeoPoint(latitude: 51.46, longitude: -2.585),
        type: 'roundabout',
        exitNumber: 2,
      ),
      const RouteManeuver(
        position: GeoPoint(latitude: 51.46, longitude: -2.58),
        type: 'arrive',
      ),
    ],
  );

  test('prefers matching Valhalla localized instruction when non-English', () {
    NavigationLanguage.currentLocale = const Locale('de');
    final route = sampleRoute(
      localizedTurn: (
        language: 'de-DE',
        text: 'Links abbiegen auf B48',
        verbal: 'Links auf die B48 abbiegen',
      ),
    );
    const planner = NavigationGuidancePlanner();
    final steps = planner.instructions(route);

    expect(steps.first.instruction.text, 'Links abbiegen auf B48');
    expect(
      steps.first.instruction.standaloneText,
      'Links auf die B48 abbiegen',
    );
    // Fallback ARB turn phrases cover maneuvers without provider text.
    expect(steps[1].instruction.text, contains('2'));
    expect(steps.last.instruction.text, 'Ziel erreicht');
  });

  test('invalidates cached instructions immediately when locale changes', () {
    final route = sampleRoute();
    const planner = NavigationGuidancePlanner();

    NavigationLanguage.currentLocale = const Locale('en', 'GB');
    final enSteps = planner.instructions(route);
    expect(enSteps.first.instruction.text, 'Turn left');

    NavigationLanguage.currentLocale = const Locale('ja');
    final jaSteps = planner.instructions(route);
    expect(jaSteps.first.instruction.text, '左折してください');
    expect(jaSteps.last.instruction.text, '目的地に到着しました');

    NavigationLanguage.currentLocale = const Locale('ar');
    final arSteps = planner.instructions(route);
    expect(arSteps.first.instruction.text, 'انعطف يساراً');
  });

  test(
    'spoken guidance schedule avoids injecting English connectors for non-English locales',
    () {
      NavigationLanguage.currentLocale = const Locale('de');
      final announcement = nextGuidanceAnnouncement(
        maneuverIdentity: 'm-1',
        instructionText: 'Links abbiegen',
        followingInstructionText: 'Rechts abbiegen',
        distanceToManeuverMeters: 300,
        speedMetersPerSecond: 15,
        alreadySpokenKeys: const {},
        metersSincePreviousManeuver: 500,
        distanceFormatter: (_) => '300 m',
      );

      expect(announcement, isNotNull);
      expect(announcement!.phrase, '300 m, Links abbiegen. Rechts abbiegen');
      expect(announcement.phrase.contains('In '), isFalse);
      expect(announcement.phrase.contains('then'), isFalse);
    },
  );
}
