import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/controllers/rider_profile_controller.dart';
import 'package:ride_relay/domain/bike_profile.dart';
import 'package:ride_relay/domain/rider_color.dart';
import 'package:ride_relay/features/map/motorcycle_icon.dart';
import 'package:ride_relay/features/settings/rider_profile_sheet.dart';
import 'package:ride_relay/services/bike_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'motorcycle settings validate noise and save independent choices',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final rider = await RiderProfileController.load();
      addTearDown(rider.dispose);
      await rider.save(
        displayName: 'Rider',
        motorcycleStyle: rider.motorcycleStyle,
        riderColor: rider.riderColor,
      );
      final store = await BikeProfileStore.load();
      await store.save(
        const BikeProfile(
          emissionBadge: BikeEmissionBadge.euro3,
          stationaryNoiseDb: 95,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: tecTheme(),
          home: Scaffold(
            body: RiderProfileSheet(
              riderProfile: rider,
              currentRideActive: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      final field = find.widgetWithText(TextField, 'Stationary noise U.1 (dB)');
      expect(tester.widget<TextField>(field).controller!.text, '95');
      final save = find.byKey(const Key('save-rider-profile'));
      for (final value in ['59', '131']) {
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        await tester.pumpAndSettle();
        await tap(save);
        expect(
          find.text('Enter a value from 60 to 130 dB.').hitTestable(),
          findsOneWidget,
        );
        expect((await BikeProfileStore.load()).profile.stationaryNoiseDb, 95);
      }
      await tester.enterText(field, '');
      await tester.pumpAndSettle();
      await tap(find.byType(DropdownButtonFormField<BikeDisplacementClass>));
      await tester.tap(find.text(BikeDisplacementClass.light125.label).last);
      await tester.pumpAndSettle();
      await tap(
        find.byType(DropdownButtonFormField<RoadSuitabilityPreference>),
      );
      await tester.tap(
        find.text(RoadSuitabilityPreference.gravelAdventureOk.label).last,
      );
      await tester.pumpAndSettle();
      await tap(find.text('Stay on main roads in cities'));
      await tap(save);
      expect(
        (await BikeProfileStore.load()).profile,
        const BikeProfile(
          displacementClass: BikeDisplacementClass.light125,
          emissionBadge: BikeEmissionBadge.euro3,
          roadSuitability: RoadSuitabilityPreference.gravelAdventureOk,
          stayOnMainUrbanRoads: true,
        ),
      );
    },
  );

  testWidgets('Rider Profile saves white, custom initials and chosen ink', (
    tester,
  ) async {
    final profile = await RiderProfileController.load();
    await profile.save(
      displayName: 'Oliver Holt',
      motorcycleStyle: MotorcycleIconStyle.scrambler,
      riderColor: RiderColor.green,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: RiderProfileSheet(
            riderProfile: profile,
            currentRideActive: false,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('profile-symbol-initials')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('rider-custom-initials')),
      'OH3',
    );
    await tester.pump();
    final whiteInk = find.byKey(const Key('profile-symbol-initials-ink-white'));
    await tester.ensureVisible(whiteInk);
    await tester.tap(whiteInk);
    final whiteBadge = find.byKey(const Key('profile-colour-white'));
    await tester.ensureVisible(whiteBadge);
    await tester.tap(whiteBadge);
    final save = find.byKey(const Key('save-rider-profile'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(profile.riderSymbol.storageValue, 'initials:v1:T0gz:white');
    expect(profile.riderColor, RiderColor.white);
    expect(
      (await RiderProfileController.load()).riderSymbol,
      profile.riderSymbol,
    );
  });
}
