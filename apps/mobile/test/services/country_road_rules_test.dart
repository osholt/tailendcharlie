import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/services/country_road_rules.dart';
import 'package:ride_relay/services/road_jurisdiction.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const profiles = CountryRoadRulesRegistry.profiles;

  test('ISO lookups are canonical, tolerant of case and fail closed', () {
    expect(CountryRoadRulesRegistry.lookup(' es '), same(profiles['ES']));
    for (final code in [null, '', 'UK', 'ESP', 'ZZ']) {
      expect(CountryRoadRulesRegistry.lookup(code), isNull);
    }
    expect(
      profiles.keys,
      unorderedEquals(
        'ES GB IM JE GG FR PT AD GI DE CH AT IT IE BE NL LU US CA'.split(' '),
      ),
    );
    expect(
      () => profiles['ES']!.acceptedSpeedLimits.add(130),
      throwsUnsupportedError,
    );
  });

  test('the Spain profile separates published signs and legal defaults', () {
    final es = profiles['ES']!;
    expect(es.name, 'Spain');
    expect(es.region, CountryRegion.europe);
    expect(es.drivingSide, RoadDrivingSide.right);
    expect(es.distanceUnit, DistanceUnit.kilometres);
    expect(es.speedUnit, SpeedUnit.kilometresPerHour);
    expect(es.speedSignStyle, SpeedSignStyle.viennaCircle);
    expect(es.acceptedSpeedLimits, {
      20,
      30,
      40,
      50,
      60,
      70,
      80,
      90,
      100,
      110,
      120,
    });
    final limits = es.defaultMotorcycleLimits;
    expect((limits.motorway, limits.expressway, limits.rural), (120, 120, 90));
    expect(
      (limits.urban, limits.urbanSingleLane, limits.urbanShared),
      (50, 30, 20),
    );
    expect(limits.legalNotes, contains('March 2022'));
    expect(es.enforcementPolicy, EnforcementAlertPolicy.fixedCamerasOnly);
    expect(es.enforcementLegalNote, contains('DGT'));
    expect(es.tollSystem, TollSystem.mixed);
    expect(es.standardPetrolGrade, 'e5');
    expect(es.currencyCode, 'EUR');
    expect(es.fuelSourceNote, contains('MITECO'));
    for (final topic in [
      'ZBE',
      'Pyrenees',
      'Picos de Europa',
      'Sierra Nevada',
      'mopeds',
    ]) {
      expect(es.motorcycleAdvisories.join(' '), contains(topic));
    }
  });

  test('derestriction requires road evidence and is limited to DE and IM', () {
    expect(
      profiles.values
          .where((p) => p.defaultMotorcycleLimits.allowsUnlimited)
          .map((p) => p.countryCode),
      unorderedEquals(['DE', 'IM']),
    );
    expect(profiles['DE']!.defaultMotorcycleLimits.motorway, isNull);
    expect(
      profiles['DE']!.defaultMotorcycleLimits.legalNotes,
      contains('advisory'),
    );
    expect(profiles['IM']!.defaultMotorcycleLimits.rural, isNull);
  });

  test('European reference limits and enforcement safeguards', () {
    for (final (code, motorway, expressway, rural, urban) in [
      ('FR', 130, 110, 80, 50),
      ('PT', 120, 100, 90, 50),
      ('GB', 70, 70, 60, 30),
      ('CH', 120, 100, 80, 50),
      ('IT', 130, 110, 90, 50),
    ]) {
      final limits = profiles[code]!.defaultMotorcycleLimits;
      expect(
        (limits.motorway, limits.expressway, limits.rural, limits.urban),
        (motorway, expressway, rural, urban),
        reason: code,
      );
    }
    for (final code in ['FR', 'DE', 'CH']) {
      expect(
        profiles[code]!.enforcementPolicy,
        EnforcementAlertPolicy.prohibited,
      );
      expect(profiles[code]!.enforcementLegalNote, isNotEmpty);
    }
    expect(profiles['FR']!.motorcycleAdvisories.join(), contains('Crit'));
    expect(profiles['IT']!.motorcycleAdvisories.join(), contains('ZTL'));
    expect(profiles['AT']!.motorcycleAdvisories.join(), contains('95 dB'));
    for (final code in ['AT', 'CH']) {
      expect(profiles[code]!.tollSystem, TollSystem.vignette);
    }
    expect(profiles['JE']!.acceptedSpeedLimits, contains(15));
    expect(profiles['GG']!.acceptedSpeedLimits, isNot(contains(40)));
  });

  test(
    'the registry has internally consistent signs and fuel integrations',
    () {
      for (final entry in profiles.entries) {
        final p = entry.value;
        expect(p.countryCode, entry.key);
        expect(p.currencyCode, matches(RegExp(r'^[A-Z]{3}$')));
        expect(p.standardPetrolGrade, isIn(['e5', 'e10']));
        expect(p.motorcycleAdvisories, isNotEmpty);
        expect(
          p.supportsLiveFuelPrices,
          {'GB', 'FR', 'ES'}.contains(entry.key),
        );
        expect(p.fuelSourceNote != null, p.supportsLiveFuelPrices);
        final limits = p.defaultMotorcycleLimits;
        for (final limit in [
          limits.motorway,
          limits.expressway,
          limits.rural,
          limits.urban,
          limits.urbanSingleLane,
          limits.urbanShared,
        ].nonNulls) {
          expect(p.acceptedSpeedLimits, contains(limit), reason: p.countryCode);
        }
      }
    },
  );

  test('sign formats and speeds are independent of traffic side', () {
    for (final code in ['US', 'CA']) {
      final p = profiles[code]!;
      expect(p.region, CountryRegion.northAmerica);
      expect(p.speedSignStyle, SpeedSignStyle.mutcdRectangle);
      expect(p.defaultMotorcycleLimits.motorway, isNull);
      expect(p.defaultMotorcycleLimits.urban, isNull);
    }
    expect(profiles['US']!.acceptedSpeedLimits, contains(55));
    expect(profiles['US']!.speedUnit, SpeedUnit.milesPerHour);
    expect(profiles['CA']!.speedUnit, SpeedUnit.kilometresPerHour);
    expect(profiles['GI']!.drivingSide, RoadDrivingSide.right);
    expect(profiles['IE']!.drivingSide, RoadDrivingSide.left);
    for (final code in ['GI', 'IE', 'AD', 'PT', 'CA']) {
      expect(profiles[code]!.speedUnit, SpeedUnit.kilometresPerHour);
      expect(profiles[code]!.distanceUnit, DistanceUnit.kilometres);
    }
  });

  test(
    'every bundled road has offline conventions without invented limits',
    () async {
      final roads = (await RoadJurisdictionCatalogue.load()).jurisdictions;
      expect(roads.length, greaterThanOrEqualTo(184));
      final seen = <String>{};
      for (final road in roads) {
        final p = CountryRoadRulesRegistry.fallbackFor(road);
        final code = road.countryCode;
        seen.add(code);
        expect(p.countryCode, code);
        expect(p.drivingSide, road.drivingSide, reason: code);
        expect(p.distanceUnit, road.distanceUnit, reason: code);
        if (code != 'AQ') expect(p.region, isNotNull, reason: code);
        if (profiles.containsKey(code)) {
          expect(p, same(profiles[code]));
          continue;
        }
        expect(p.acceptedSpeedLimits, isEmpty);
        expect(p.enforcementPolicy, EnforcementAlertPolicy.prohibited);
        expect(p.defaultMotorcycleLimits.allowsUnlimited, isFalse);
        expect(p.defaultMotorcycleLimits.rural, isNull);
        expect(p.supportsLiveFuelPrices, isFalse);
        if (code == 'JP') {
          expect(p.speedSignStyle, SpeedSignStyle.japanCircle);
          expect(p.speedUnit, SpeedUnit.kilometresPerHour);
          expect(p.region, CountryRegion.asia);
        }
        if (code == 'PR') {
          expect(p.distanceUnit, DistanceUnit.kilometres);
          expect(p.speedUnit, SpeedUnit.milesPerHour);
          expect(p.speedSignStyle, SpeedSignStyle.mutcdRectangle);
        }
        if (code == 'FK') expect(p.speedUnit, SpeedUnit.milesPerHour);
      }
      expect(seen, containsAll(profiles.keys));
    },
  );
}
