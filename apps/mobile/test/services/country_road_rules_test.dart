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
        ('GB IM JE GG FR ES PT AD GI '
                'DE CH AT IT BE NL LU IE MC SM LI MT '
                'NO SE DK FI IS PL CZ SK HU SI HR GR CY RO BG RS BA ME AL MK EE LV LT TR '
                'US CA MX AU NZ JP KR TW SG HK TH VN MY ID IN AE OM ZA MA NA '
                'AR CL BR CO PE UY EC CR PA')
            .split(' '),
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
        expect(p.standardPetrolGrade, isIn(['', 'e5', 'e10']));
        if (p.supportsLiveFuelPrices) expect(p.standardPetrolGrade, isNotEmpty);
        expect(p.motorcycleAdvisories, isNotEmpty);
        expect(
          p.supportsLiveFuelPrices,
          {'GB', 'FR', 'ES', 'IT'}.contains(entry.key),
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

  test('only reviewed policies enable alerts or fixed sites', () {
    for (final entry in profiles.entries) {
      final expected = switch (entry.key) {
        'GB' || 'AT' => EnforcementAlertPolicy.allowed,
        'ES' || 'IT' => EnforcementAlertPolicy.fixedCamerasOnly,
        _ => EnforcementAlertPolicy.prohibited,
      };
      expect(entry.value.enforcementPolicy, expected, reason: entry.key);
    }
    expect(profiles['DE']!.enforcementLegalNote, contains('§23'));
    expect(profiles['CH']!.enforcementLegalNote, contains('57b'));
    expect(profiles['CH']!.motorcycleAdvisories.join(), contains('CHF 40'));
    expect(profiles['BE']!.motorcycleAdvisories.join(), contains('2026'));
    expect(profiles['IT']!.fuelSourceNote, contains('MIMIT'));
    expect(profiles['IT']!.standardPetrolGrade, 'e5');
    expect(profiles['IT']!.motorcycleAdvisories.join(), contains('Tutor'));
  });

  test('metric left-hand markets and local sign styles', () {
    for (final code in 'IE MT CY AU NZ JP SG HK TH MY ID IN ZA NA'.split(' ')) {
      final p = profiles[code]!;
      expect(p.drivingSide, RoadDrivingSide.left, reason: code);
      expect(p.distanceUnit, DistanceUnit.kilometres, reason: code);
      expect(p.speedUnit, SpeedUnit.kilometresPerHour, reason: code);
    }
    expect(profiles['JP']!.speedSignStyle, SpeedSignStyle.japanCircle);
    expect(profiles['IE']!.defaultMotorcycleLimits.rural, isNull);
    expect(
      profiles['IE']!.defaultMotorcycleLimits.legalNotes,
      contains('60 km/h'),
    );
    expect(
      profiles['NL']!.defaultMotorcycleLimits.legalNotes,
      contains('06:00'),
    );
    expect(profiles['CA']!.motorcycleAdvisories.join(), contains('Montréal'));
    expect(profiles['MX']!.motorcycleAdvisories.join(), contains('topes'));
    expect(profiles['MX']!.distanceUnit, DistanceUnit.kilometres);
    expect(profiles['US']!.distanceUnit, DistanceUnit.miles);
  });

  test('motorcycle-specific caps, seasonal limits and vignettes', () {
    for (final (code, limit) in [
      ('PL', 140),
      ('BG', 140),
      ('TR', 100),
      ('CY', 100),
      ('IN', 80),
    ]) {
      expect(
        profiles[code]!.defaultMotorcycleLimits.motorway,
        limit,
        reason: code,
      );
    }
    expect(profiles['BG']!.defaultMotorcycleLimits.legalNotes, contains('A2'));
    expect(profiles['TR']!.motorcycleAdvisories.join(), contains('HGS'));
    expect(profiles['ZA']!.defaultMotorcycleLimits.urban, 60);
    for (final code in ['CZ', 'SK', 'RO', 'BG']) {
      expect(profiles[code]!.tollSystem, TollSystem.none);
      expect(profiles[code]!.motorcycleAdvisories.join(), contains('exempt'));
    }
    for (final code in ['HU', 'SI']) {
      expect(profiles[code]!.tollSystem, TollSystem.vignette);
    }
    expect(profiles['HU']!.motorcycleAdvisories.join(), contains('D1M'));
    for (final code in ['FI', 'LT']) {
      expect(
        profiles[code]!.defaultMotorcycleLimits.legalNotes,
        contains('winter'),
      );
    }
  });

  test(
    'blanket bans are distinct from displacement and plate restrictions',
    () {
      final kr = profiles['KR']!;
      expect(kr.motorwaysProhibitedForMotorcycles, isTrue);
      expect(kr.defaultMotorcycleLimits.motorway, isNull);
      expect(kr.motorwayMinimumCc, isNull);
      expect(kr.motorcycleAdvisories.join(), contains('car-only'));
      for (final (code, threshold) in [
        ('GB', 50),
        ('ES', 50),
        ('PT', 50),
        ('ZA', 50),
        ('JP', 125),
        ('TW', 550),
      ]) {
        expect(profiles[code]!.motorwaysProhibitedForMotorcycles, isFalse);
        expect(profiles[code]!.motorwayMinimumCc, threshold, reason: code);
      }
      expect(
        profiles['JP']!.motorcycleAdvisories.join(),
        contains('125 cc or less'),
      );
      expect(
        profiles['JP']!.motorcycleAdvisories.join(),
        contains('two-stage'),
      );
      for (final plate in ['green', 'white', 'yellow', 'red']) {
        expect(
          profiles['TW']!.motorcycleAdvisories.join().toLowerCase(),
          contains(plate),
        );
      }
      expect(profiles['MA']!.motorcycleAdvisories.join(), contains('Melilla'));
    },
  );

  test('US state exceptions distinguish splitting from limited filtering', () {
    expect(UsStateMotorcycleRules.lookup(' ca ')!.laneSplittingAllowed, isTrue);
    for (final code in ['UT', 'MT', 'CO', 'MN', 'AZ']) {
      final rule = UsStateMotorcycleRules.lookup(code)!;
      expect(rule.laneSplittingAllowed, isFalse, reason: code);
      expect(rule.laneFilteringAllowed, isTrue, reason: code);
      expect(rule.filteringConditions, contains('mph'));
    }
    expect(
      UsStateMotorcycleRules.lookup('NY')!.rightTurnOnRedNote,
      contains('New York City'),
    );
    expect(UsStateMotorcycleRules.lookup('NY')!.laneFilteringAllowed, isFalse);
    expect(UsStateMotorcycleRules.lookup(null), isNull);
    expect(UsStateMotorcycleRules.lookup('XX'), isNull);
    expect(UsStateMotorcycleRules.hovNote, contains('23 U.S.C. 166(b)(2)'));
    expect(
      profiles['US']!.motorcycleAdvisories,
      contains(UsStateMotorcycleRules.hovNote),
    );
  });

  test('currencies stay local across the Americas, Asia, Oceania and Africa', () {
    for (final market
        in ('US:USD CA:CAD MX:MXN AU:AUD NZ:NZD JP:JPY KR:KRW TW:TWD '
                'SG:SGD HK:HKD TH:THB VN:VND MY:MYR ID:IDR IN:INR AE:AED OM:OMR '
                'ZA:ZAR MA:MAD NA:NAD AR:ARS CL:CLP BR:BRL CO:COP PE:PEN UY:UYU '
                'EC:USD CR:CRC PA:USD')
            .split(' ')) {
      final parts = market.split(':');
      expect(profiles[parts.first]!.currencyCode, parts.last, reason: market);
    }
  });

  test(
    'every bundled road has offline conventions without invented limits',
    () async {
      final roads = (await RoadJurisdictionCatalogue.load()).jurisdictions;
      expect(roads.length, greaterThanOrEqualTo(190));
      final seen = <String>{};
      for (final road in roads) {
        final p = CountryRoadRulesRegistry.fallbackFor(road);
        final code = road.countryCode;
        expect(seen.add(code), isTrue, reason: code);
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
        expect(p.motorwayMinimumCc, isNull);
        expect(p.motorwaysProhibitedForMotorcycles, isFalse);
        expect(p.standardPetrolGrade, isEmpty);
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
