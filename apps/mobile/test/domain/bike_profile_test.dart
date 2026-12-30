import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/bike_profile.dart';
import 'package:ride_relay/services/bike_profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const bike = BikeProfile(
    displacementClass: BikeDisplacementClass.mid250,
    emissionBadge: BikeEmissionBadge.euro3,
    stationaryNoiseDb: 96,
    roadSuitability: RoadSuitabilityPreference.gravelAdventureOk,
    stayOnMainUrbanRoads: true,
  );

  test('motorway and turn rules are independent of surface tolerance', () {
    for (final roads in RoadSuitabilityPreference.values) {
      for (final engine in BikeDisplacementClass.values) {
        final profile = BikeProfile(
          displacementClass: engine,
          roadSuitability: roads,
        );
        final small =
            engine == BikeDisplacementClass.moped50 ||
            engine == BikeDisplacementClass.light125;
        final whitePlate = small || engine == BikeDisplacementClass.mid250;
        for (final country in [null, 'GB', 'US', 'FR', 'JP']) {
          expect(profile.mustAvoidMotorwaysInCountry(country), small);
        }
        expect(profile.mustAvoidMotorwaysInCountry(' kr '), isTrue);
        expect(profile.mustAvoidMotorwaysInCountry('TW'), whitePlate);
        expect(
          profile.mustAvoidMotorwaysInCountry('PH'),
          engine != BikeDisplacementClass.large400Plus,
        );
        expect(
          profile.requiresTwoStageTurnsIn('JP'),
          engine == BikeDisplacementClass.moped50,
        );
        expect(profile.requiresTwoStageTurnsIn('tw'), whitePlate);
        expect(profile.requiresTwoStageTurnsIn(null), isFalse);
      }
    }
  });

  test('stationary noise and emissions have independent thresholds', () {
    expect(const BikeProfile().exceedsTirolNoiseLimit, isFalse);
    expect(
      const BikeProfile(stationaryNoiseDb: 95).exceedsTirolNoiseLimit,
      isFalse,
    );
    expect(bike.exceedsTirolNoiseLimit, isTrue);
    for (final badge in BikeEmissionBadge.values) {
      expect(
        BikeProfile(emissionBadge: badge).isLikelyRestrictedInLowEmissionZones,
        [BikeEmissionBadge.preEuro3, BikeEmissionBadge.euro3].contains(badge),
      );
    }
  });

  test('profile round trips and invalid values use safe defaults', () {
    final restored = BikeProfile.fromJson(bike.toJson());
    expect(restored, bike);
    expect(restored.hashCode, bike.hashCode);
    expect(
      BikeProfile.fromJson({
        'displacementClass': 'invalid',
        'emissionBadge': 12,
        'stationaryNoiseDb': 131,
        'roadSuitability': 'invalid',
        'stayOnMainUrbanRoads': 'yes',
      }),
      const BikeProfile(),
    );
  });

  test('in-memory store is isolated', () async {
    final store = BikeProfileStore.inMemory();
    await store.save(bike);
    expect(store.profile, bike);
    expect(BikeProfileStore.inMemory().hasProfile, isFalse);
    await store.clear();
    expect(store.profile, const BikeProfile());
  });

  test('damaged local data can be replaced, loaded and cleared', () async {
    SharedPreferences.setMockInitialValues({BikeProfileStore.storageKey: '{'});
    final store = await BikeProfileStore.load();
    expect(store.hasProfile, isFalse);
    await store.save(bike);
    final restored = await BikeProfileStore.load();
    expect(restored.profile, bike);
    await restored.clear();
    expect((await BikeProfileStore.load()).hasProfile, isFalse);
  });
}
