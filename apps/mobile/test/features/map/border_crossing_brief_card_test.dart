import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/features/map/border_crossing_brief_card.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required List<String> countryCodes,
    String? homeCountryCode,
    bool showSingleCountry = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: tecTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BorderCrossingBriefCard(
              countryCodes: countryCodes,
              homeCountryCode: homeCountryCode,
              showSingleCountry: showSingleCountry,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('hides a domestic-only route unless asked to show it', (
    tester,
  ) async {
    await pumpCard(tester, countryCodes: const ['GB'], homeCountryCode: 'GB');
    expect(find.byType(BorderCrossingBriefCard), findsOneWidget);
    expect(find.textContaining('Road rules'), findsNothing);
    expect(find.text('United Kingdom'), findsNothing);
  });

  testWidgets('shows a single-country summary when requested', (tester) async {
    await pumpCard(
      tester,
      countryCodes: const ['GB'],
      homeCountryCode: 'GB',
      showSingleCountry: true,
    );
    expect(find.text('Road rules · United Kingdom'), findsOneWidget);
    expect(find.text('United Kingdom'), findsOneWidget);
  });

  testWidgets('highlights foreign countries and expands glanceable rows', (
    tester,
  ) async {
    await pumpCard(
      tester,
      countryCodes: const ['GB', 'FR', 'CH', 'AT', 'ES', 'IT', 'DE'],
      homeCountryCode: 'GB',
    );

    expect(find.text('Border crossings · 6 countries'), findsOneWidget);
    expect(find.text('France'), findsOneWidget);
    expect(find.text('Switzerland'), findsOneWidget);
    expect(find.text('United Kingdom'), findsNothing);
    expect(find.text('CH CHF 40 vignette'), findsNothing);

    await tester.tap(find.byKey(const Key('border-crossing-brief-toggle')));
    await tester.pumpAndSettle();

    expect(find.text('Drive on right · km/h'), findsWidgets);
    expect(find.text('FR Péage Class 5'), findsOneWidget);
    expect(find.text('CH CHF 40 vignette'), findsOneWidget);
    expect(find.text('AT digital vignette'), findsOneWidget);
    expect(find.text('ES AP- tolls vary'), findsOneWidget);
    expect(find.text('Crit\'Air'), findsOneWidget);
    expect(find.text('ES ZBE foreign registration'), findsOneWidget);
    expect(find.text('IT ZTL'), findsOneWidget);
    expect(find.text('DE Umweltplakette'), findsOneWidget);
    expect(find.text('Cameras & alerts prohibited'), findsWidgets);
    expect(find.text('Fixed cameras only'), findsWidgets);
    expect(find.text('Alerts allowed'), findsOneWidget);
    expect(find.text('SP95-E10 · 112'), findsOneWidget);
    expect(find.text('Gasolina 95 E5 · 112'), findsOneWidget);
    expect(find.text('Super E5 · 112'), findsOneWidget);
  });

  test('brief builder maps driving side, units and fuel labels', () {
    final briefs = BorderCrossingBrief.forRoute(
      countryCodes: const ['GB', 'FR'],
      homeCountryCode: 'FR',
    );
    expect(briefs, hasLength(1));
    expect(briefs.single.drivingAndUnits, 'Drive on left · mph');
    expect(briefs.single.fuelAndEmergency, 'Unleaded E10 · 999');
    expect(briefs.single.enforcementSummary, 'Alerts allowed');
  });
}
