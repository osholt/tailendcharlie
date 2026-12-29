import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/features/pro/tec_pro_sheet.dart';
import 'package:ride_relay/services/entitlements/tec_entitlements.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0D1117),
    ),
    home: Scaffold(body: child),
  );

  testWidgets('reassures that joining, safety and markers stay free', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const TecProSheet(monetisationEnabled: false)),
    );

    expect(find.text('Tail End Charlie Pro'), findsWidgets);
    expect(find.byKey(const Key('tec-pro-always-free-banner')), findsOneWidget);
    expect(
      find.textContaining('Always free for every rider & group'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Joining a ride, safety alerts'),
      findsOneWidget,
    );
    expect(find.textContaining('never require Pro'), findsOneWidget);
  });

  testWidgets('shows the open-beta unlock copy when monetisation is off', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const TecProSheet(monetisationEnabled: false)),
    );

    expect(find.byKey(const Key('tec-pro-beta-copy')), findsOneWidget);
    expect(
      find.text(
        'All features are unlocked during open beta. Pro plans will activate via the App Store / Google Play at public launch.',
      ),
      findsOneWidget,
    );
    expect(find.text('Available at public launch'), findsOneWidget);
    expect(find.text('Restore purchases'), findsOneWidget);
  });

  testWidgets('highlights the annual plan and lists every launch price', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const TecProSheet(monetisationEnabled: true)));

    expect(find.byKey(const Key('tec-pro-beta-copy')), findsNothing);
    expect(find.textContaining('£29.99/yr'), findsOneWidget);
    expect(find.textContaining('14-day trial'), findsOneWidget);
    expect(find.textContaining('£19.99'), findsOneWidget);
    expect(find.textContaining('£3.99'), findsOneWidget);
    expect(find.textContaining('£79.99'), findsOneWidget);
    expect(find.byKey(const Key('tec-pro-plan-proAnnual')), findsOneWidget);
    expect(find.text('Continue with Annual'), findsOneWidget);
    expect(find.text('Always free'), findsOneWidget);
    expect(find.text('TEC Pro'), findsNothing);
    expect(find.text('Join and lead group rides'), findsOneWidget);
    expect(find.text('Live EV charger status'), findsOneWidget);
  });

  testWidgets('restore purchases reports the beta state without charging', (
    tester,
  ) async {
    var restored = false;
    await tester.pumpWidget(
      wrap(
        TecProSheet(
          monetisationEnabled: false,
          onRestorePurchases: () async {
            restored = true;
          },
        ),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('tec-pro-restore')));
    await tester.tap(find.byKey(const Key('tec-pro-restore')));
    await tester.pumpAndSettle();

    expect(restored, isTrue);
    expect(find.text('Nothing to restore during open beta.'), findsOneWidget);
  });

  testWidgets('selecting a plan notifies the caller when charging is on', (
    tester,
  ) async {
    TecPlanProduct? chosen;
    await tester.pumpWidget(
      wrap(
        TecProSheet(
          monetisationEnabled: true,
          onSelectPlan: (product) => chosen = product,
        ),
      ),
    );

    await tester.ensureVisible(
      find.byKey(const Key('tec-pro-plan-proLifetime')),
    );
    await tester.tap(find.byKey(const Key('tec-pro-plan-proLifetime')));
    await tester.pump();
    expect(chosen, TecPlanProduct.proLifetime);
    expect(find.text('Continue with Lifetime Supporter'), findsOneWidget);
  });
}
