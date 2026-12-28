import '../domain/distance_unit.dart';

enum RoadDrivingSide { left, right }

/// The offline catalogue implements this contract without bringing Flutter's
/// asset loader into the rules engine.
abstract interface class RoadJurisdiction {
  String get countryCode;
  String get name;
  RoadDrivingSide get drivingSide;
  DistanceUnit get distanceUnit;
  bool contains({required double latitude, required double longitude});
}

enum CountryRegion { europe, northAmerica, oceania, asia, southAmerica, africa }

enum SpeedUnit { milesPerHour, kilometresPerHour }

enum SpeedSignStyle { viennaCircle, mutcdRectangle, japanCircle }

/// App policy for location-specific enforcement warnings. A conservative
/// restriction can apply even where the local law has yet to be reviewed.
enum EnforcementAlertPolicy { allowed, fixedCamerasOnly, prohibited }

enum TollSystem { none, barrierOrElectronic, vignette, mixed, unknown }

/// Reference limits in the country's sign units for ordinary motorcycles.
/// A null value means no single default is safe. It never means unlimited.
/// Even where derestriction is possible it requires explicit road evidence.
class CountryDefaultSpeedLimits {
  const CountryDefaultSpeedLimits({
    this.motorway,
    this.expressway,
    this.rural,
    this.urban,
    this.urbanSingleLane,
    this.urbanShared,
    this.allowsUnlimited = false,
    this.legalNotes,
  });

  final int? motorway;
  final int? expressway;
  final int? rural;
  final int? urban;
  final int? urbanSingleLane;
  final int? urbanShared;
  final bool allowsUnlimited;
  final String? legalNotes;
}

class CountryRoadProfile {
  const CountryRoadProfile({
    required this.countryCode,
    required this.name,
    this.region = CountryRegion.europe,
    this.drivingSide = RoadDrivingSide.right,
    this.distanceUnit = DistanceUnit.kilometres,
    this.speedUnit = SpeedUnit.kilometresPerHour,
    this.speedSignStyle = SpeedSignStyle.viennaCircle,
    required this.acceptedSpeedLimits,
    this.defaultMotorcycleLimits = const CountryDefaultSpeedLimits(),
    this.enforcementPolicy = EnforcementAlertPolicy.prohibited,
    this.enforcementLegalNote,
    this.tollSystem = TollSystem.unknown,
    required this.currencyCode,
    this.standardPetrolGrade = '',
    this.motorwaysProhibitedForMotorcycles = false,
    this.motorwayMinimumCc,
    required this.motorcycleAdvisories,
    this.supportsLiveFuelPrices = false,
    this.fuelSourceNote,
  });

  final String countryCode;
  final String name;
  // Some fallback jurisdictions (e.g. Antarctica) have no matching region.
  final CountryRegion? region;
  final RoadDrivingSide drivingSide;
  final DistanceUnit distanceUnit;
  final SpeedUnit speedUnit;
  final SpeedSignStyle speedSignStyle;

  /// Posted sign values only. Never infer a limit from road class alone.
  final Set<int> acceptedSpeedLimits;
  final CountryDefaultSpeedLimits defaultMotorcycleLimits;
  final EnforcementAlertPolicy enforcementPolicy;
  final String? enforcementLegalNote;
  final TollSystem tollSystem;
  final String currencyCode;

  /// Relay grade key, independent of octane. Empty if no grade is established.
  final String standardPetrolGrade;
  final List<String> motorcycleAdvisories;
  final bool motorwaysProhibitedForMotorcycles;

  /// Statutory displacement boundary, not sufficient evidence of access.
  /// Japan, Portugal and South Africa exclude the boundary itself. Other
  /// countries also restrict rider, vehicle class, route or time of day.
  final int? motorwayMinimumCc;

  /// A relay integration exists. Availability still depends on its operator.
  final bool supportsLiveFuelPrices;
  final String? fuelSourceNote;
}

class UsStateMotorcycleRule {
  const UsStateMotorcycleRule({
    this.laneSplittingAllowed = false,
    this.filteringConditions,
    this.rightTurnOnRedNote,
  });

  final bool laneSplittingAllowed;
  final String? filteringConditions;
  final String? rightTurnOnRedNote;

  bool get laneFilteringAllowed =>
      laneSplittingAllowed || filteringConditions != null;
}

/// Only reviewed exceptions. A missing entry gives no permission to filter.
abstract final class UsStateMotorcycleRules {
  static const hovNote =
      '23 U.S.C. 166(b)(2) permits motorcycles in HOV lanes unless the authority certifies a safety exception.';

  static UsStateMotorcycleRule? lookup(String? stateCode) =>
      _rules[stateCode?.trim().toUpperCase()];

  static const _rules = {
    'CA': UsStateMotorcycleRule(laneSplittingAllowed: true),
    'UT': UsStateMotorcycleRule(
      filteringConditions:
          'Stopped traffic only, at most 15 mph. At least two lanes in your direction, posted at most 45 mph. No freeways or on-ramps.',
    ),
    'MT': UsStateMotorcycleRule(
      filteringConditions:
          'Pass at most 20 mph in a sufficiently wide lane when traffic is stopped or moving below 10 mph.',
    ),
    'CO': UsStateMotorcycleRule(
      filteringConditions:
          'Pass stopped traffic on the left at most 15 mph if space permits. Stay out of opposing lanes and rejoin as traffic moves.',
    ),
    'MN': UsStateMotorcycleRule(
      filteringConditions:
          'At most 25 mph and no more than 15 mph faster than traffic. Check restrictions in work zones, school zones and roundabouts.',
    ),
    'AZ': UsStateMotorcycleRule(
      filteringConditions:
          'Two-wheelers may pass stopped vehicles at most 15 mph on surface roads posted at most 45 mph with two or more lanes in your direction.',
    ),
    'NY': UsStateMotorcycleRule(
      rightTurnOnRedNote:
          'New York City prohibits right turns on red unless a sign expressly permits the turn.',
    ),
  };
}

abstract final class CountryRoadRulesRegistry {
  static CountryRoadProfile? lookup(String? countryCode) =>
      profiles[countryCode?.trim().toUpperCase()];

  static CountryRoadProfile fallbackFor(RoadJurisdiction road) {
    final code = road.countryCode.trim().toUpperCase();
    return lookup(code) ??
        CountryRoadProfile(
          countryCode: code,
          name: road.name,
          drivingSide: road.drivingSide,
          distanceUnit: road.distanceUnit,
          region: _regions[code],
          // A miles journey preference does not guarantee mph signage.
          speedUnit: _mphSigns.contains(code)
              ? SpeedUnit.milesPerHour
              : SpeedUnit.kilometresPerHour,
          speedSignStyle: switch (code) {
            'PR' => SpeedSignStyle.mutcdRectangle,
            _ => SpeedSignStyle.viennaCircle,
          },
          acceptedSpeedLimits: const {},
          defaultMotorcycleLimits: const CountryDefaultSpeedLimits(),
          enforcementPolicy: EnforcementAlertPolicy.prohibited,
          enforcementLegalNote: 'Alerts disabled pending local review.',
          tollSystem: TollSystem.unknown,
          currencyCode: 'XXX',
          standardPetrolGrade: '',
          motorcycleAdvisories: const [
            'Check local signs, tolls and access restrictions.',
          ],
        );
  }

  static const _mphSigns = {
    'AG',
    'AI',
    'BS',
    'BZ',
    'DM',
    'FK',
    'GD',
    'KN',
    'KY',
    'LC',
    'LR',
    'MS',
    'PR',
    'SH',
    'TC',
    'VC',
    'VG',
  };
  static final _regions = <String, CountryRegion>{
    for (final code in 'BY FO MD RU UA VA XK'.split(' '))
      code: CountryRegion.europe,
    for (final code in 'BS BZ CU DO GL GT HN HT JM NI PR SV TT'.split(' '))
      code: CountryRegion.northAmerica,
    for (final code in 'BO FK GY PY SR VE'.split(' '))
      code: CountryRegion.southAmerica,
    for (final code in 'FJ NC PG SB VU WS'.split(' '))
      code: CountryRegion.oceania,
    for (final code
        in 'AF AM AZ BD BH BN BT CN GE IL IQ IR JO KG KH KP KW KZ LA LB LK MM MN MO NP PH PK PS QA SA SY TJ TL TM UZ YE'
            .split(' '))
      code: CountryRegion.asia,
    for (final code
        in 'AO BF BI BJ BW CD CF CG CI CM DJ DZ EG EH ER ET GA GH GM GN GQ GW KE LR LS LY MG ML MR MW MZ NE NG RW SD SL SN SO SS SZ TD TF TG TN TZ UG ZM ZW'
            .split(' '))
      code: CountryRegion.africa,
  };

  static const _metric120 = {10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120};
  static const _metric130 = {..._metric120, 130};
  static const _british = {20, 30, 40, 50, 60, 70};
  static const _unreviewed =
      'Enforcement alerts disabled pending local review.';

  static const profiles = <String, CountryRoadProfile>{
    // Reglamento General de Circulación arts. 38, 48–50 and Ley 18/2021.
    'ES': CountryRoadProfile(
      countryCode: 'ES',
      motorwayMinimumCc: 50,
      name: 'Spain',
      acceptedSpeedLimits: {20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        expressway: 120,
        rural: 90,
        urban: 50,
        urbanSingleLane: 30,
        urbanShared: 20,
        legalNotes:
            'Autopistas and autovías 120. Conventional roads 90. The +20 km/h overtaking allowance ended in March 2022. Urban limits depend on lanes per direction and shared platforms.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.fixedCamerasOnly,
      enforcementLegalNote:
          'Only DGT-published fixed and section cameras. No live police checkpoint warnings. Radar detectors and jammers are prohibited.',
      tollSystem: TollSystem.mixed,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Check Madrid and Barcelona ZBE access and DGT Distintivo Ambiental eligibility. Barcelona requires foreign vehicle registration in advance.',
        'Check seasonal closures in the Pyrenees, Picos de Europa and Sierra Nevada.',
        'No mopeds on autopistas or autovías. Motorcycles, including 125 cc bikes, normally must maintain at least 60 km/h.',
        'Some AP motorways charge tolls. A autovías are generally free.',
      ],
      supportsLiveFuelPrices: true,
      fuelSourceNote:
          'MITECO Geoportal de Hidrocarburos. E5 is Gasolina 95 or 98 when 95 E5 is absent.',
    ),
    'GB': CountryRoadProfile(
      countryCode: 'GB',
      motorwayMinimumCc: 50,
      name: 'United Kingdom',
      drivingSide: RoadDrivingSide.left,
      distanceUnit: DistanceUnit.miles,
      speedUnit: SpeedUnit.milesPerHour,
      acceptedSpeedLimits: _british,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 70,
        expressway: 70,
        rural: 60,
        urban: 30,
        legalNotes:
            '70 on dual carriageways. Restricted roads in Wales generally have a 20 mph limit.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.allowed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'GBP',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Check London ULEZ eligibility and local clean air zones.',
        'Learner motorcyclists and motorcycles under 50 cc cannot use motorways in Great Britain.',
      ],
      supportsLiveFuelPrices: true,
      fuelSourceNote: 'UK Fuel Finder, where configured by the relay operator.',
    ),
    'IM': CountryRoadProfile(
      countryCode: 'IM',
      name: 'Isle of Man',
      drivingSide: RoadDrivingSide.left,
      distanceUnit: DistanceUnit.miles,
      speedUnit: SpeedUnit.milesPerHour,
      acceptedSpeedLimits: {..._british, 10, 15},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        urban: 30,
        allowsUnlimited: true,
        legalNotes:
            'Only explicitly derestricted roads have no general maximum. Follow town, village and temporary limits.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'GBP',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Check TT closures and temporary one-way restrictions on the Mountain Road.',
      ],
    ),
    'JE': CountryRoadProfile(
      countryCode: 'JE',
      name: 'Jersey',
      drivingSide: RoadDrivingSide.left,
      distanceUnit: DistanceUnit.miles,
      speedUnit: SpeedUnit.milesPerHour,
      acceptedSpeedLimits: {10, 15, 20, 25, 30, 35, 40},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 40,
        urban: 30,
        legalNotes: 'Island maximum 40 mph. Signed Green Lanes are 15 mph.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'GBP',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Give priority to walkers, cyclists and horse riders on Green Lanes.',
      ],
    ),
    'GG': CountryRoadProfile(
      countryCode: 'GG',
      name: 'Guernsey',
      drivingSide: RoadDrivingSide.left,
      distanceUnit: DistanceUnit.miles,
      speedUnit: SpeedUnit.milesPerHour,
      acceptedSpeedLimits: {10, 15, 20, 25, 30, 35},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 35,
        legalNotes:
            'Guernsey island maximum 35 mph. Other islands have their own rules.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'GBP',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Take turns at filter-in-turn junctions. Check access before taking a motorcycle to a smaller island.',
      ],
    ),
    'FR': CountryRoadProfile(
      countryCode: 'FR',
      name: 'France',
      acceptedSpeedLimits: {5, 15, ..._metric130},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        expressway: 110,
        rural: 80,
        urban: 50,
        legalNotes:
            'Dry conditions. Lower limits apply in rain and poor visibility. Some rural roads are signed 90.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote:
          'Disable precise camera and enforcement locations under Code de la route R413-15.',
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Check Crit’Air sticker requirements for each ZFE.',
        'Wear approved gloves and check Alpine pass closures.',
      ],
      supportsLiveFuelPrices: true,
      fuelSourceNote: 'prix-carburants.gouv.fr. The relay maps SP98 to E5.',
    ),
    'PT': CountryRoadProfile(
      countryCode: 'PT',
      motorwayMinimumCc: 50,
      name: 'Portugal',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        expressway: 100,
        rural: 90,
        urban: 50,
        legalNotes:
            'For motorcycles over 50 cc without a sidecar. Lower limits apply to other classes.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Motorcycles of 50 cc or less cannot use motorways.',
        'Check electronic toll payment options for foreign plates before riding.',
        'Check Lisbon low-emission zone access.',
      ],
    ),
    'AD': CountryRoadProfile(
      countryCode: 'AD',
      name: 'Andorra',
      acceptedSpeedLimits: {10, 20, 30, 40, 50, 60, 70, 80, 90},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        urban: 50,
        legalNotes:
            'Main roads 90 and secondary roads 60. Check signed limits on passes and in tunnels.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Wear a helmet and gloves. Check snow restrictions at Port d’Envalira and the toll for the Envalira tunnel.',
      ],
    ),
    'GI': CountryRoadProfile(
      countryCode: 'GI',
      name: 'Gibraltar',
      acceptedSpeedLimits: {10, 20, 30, 40, 50},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        urban: 50,
        legalNotes: 'Observe lower signed limits in town and tunnels.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'GIP',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Keep right and read signs in km/h. Check border and tunnel access.',
      ],
    ),
    'DE': CountryRoadProfile(
      countryCode: 'DE',
      name: 'Germany',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 100,
        urban: 50,
        allowsUnlimited: true,
        legalNotes:
            '130 km/h is advisory on unrestricted Autobahn sections. Obey fixed and variable limits.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote:
          'StVO §23(1c) prohibits using enforcement warning functions while driving.',
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Check motorcycle Streckensperrungen, especially on weekends and public holidays.',
      ],
    ),
    'CH': CountryRoadProfile(
      countryCode: 'CH',
      name: 'Switzerland',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        expressway: 100,
        rural: 80,
        urban: 50,
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote:
          'SVG Art. 98a (formerly Art. 57b) restricts enforcement warnings. Remove camera data before entering.',
      tollSystem: TollSystem.vignette,
      currencyCode: 'CHF',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Motorcycles need a CHF 40 annual vignette on designated motorways and expressways.',
        'Check seasonal Alpine pass closures.',
      ],
    ),
    'AT': CountryRoadProfile(
      countryCode: 'AT',
      name: 'Austria',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 100,
        urban: 50,
        legalNotes:
            'Observe signed IG-L limits and 110 km/h night restrictions on the A10, A12, A13 and A14.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.allowed,
      enforcementLegalNote:
          'GPS location warnings are allowed. Jammers are prohibited.',
      tollSystem: TollSystem.vignette,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Check motorcycle vignette coverage and separate section tolls.',
        'From 15 April to 31 October, selected Tirol roads ban motorcycles with registered stationary noise above 95 dB(A). Check weekend diversion closures.',
      ],
    ),
    'IT': CountryRoadProfile(
      countryCode: 'IT',
      name: 'Italy',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        expressway: 110,
        rural: 90,
        urban: 50,
        legalNotes:
            'Rain reduces autostrada limits to 110 km/h and main extraurban limits to 90 km/h.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.fixedCamerasOnly,
      enforcementLegalNote:
          'Use published fixed camera locations only. Radar detectors are prohibited.',
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Check local ZTL permits before entering historic centres.',
        'Check rider age and motorcycle eligibility, autostrada tolls and Tutor average-speed controls.',
      ],
      supportsLiveFuelPrices: true,
      fuelSourceNote:
          'MIMIT Osservaprezzi Carburanti, daily prices under IODL 2.0.',
    ),
    'IE': CountryRoadProfile(
      countryCode: 'IE',
      name: 'Ireland',
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        urban: 50,
        legalNotes:
            'Since February 2025 rural local roads generally have a 60 km/h limit. Regional roads are generally 80 and national roads 100. Follow local signs.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Keep left. Speed signs change from mph to km/h when entering from Northern Ireland.',
      ],
    ),
    'BE': CountryRoadProfile(
      countryCode: 'BE',
      name: 'Belgium',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        legalNotes:
            'Ordinary rural roads generally 70 in Flanders and 90 in Wallonia. Most Brussels streets are 30.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'The Brussels LEZ includes motorcycles from 2026. Check eligibility and register foreign plates where required.',
      ],
    ),
    'NL': CountryRoadProfile(
      countryCode: 'NL',
      name: 'Netherlands',
      acceptedSpeedLimits: {15, ..._metric130},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        expressway: 100,
        rural: 80,
        urban: 50,
        legalNotes:
            'The statutory motorway maximum is 130 km/h. Most sections are limited to 100 km/h from 06:00 to 19:00. Check overhead signs and time plates.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Filtering is allowed in congestion. Follow the Dutch motorcycle filtering code.',
        'Check local motorcycle restrictions on dike roads and electronic tolls on the A24.',
      ],
    ),
    'LU': CountryRoadProfile(
      countryCode: 'LU',
      name: 'Luxembourg',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
        legalNotes: 'Motorway limit drops to 110 km/h in rain.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Watch for changing wet-weather speed limits on motorways.',
      ],
    ),
    'MC': CountryRoadProfile(
      countryCode: 'MC',
      name: 'Monaco',
      acceptedSpeedLimits: {10, 20, 30, 40, 50, 60, 70},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(urban: 50),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'No motorway. Follow signed 30 and 70 km/h sections in the urban network.',
      ],
    ),
    'SM': CountryRoadProfile(
      countryCode: 'SM',
      name: 'San Marino',
      acceptedSpeedLimits: {10, 20, 30, 40, 50, 60, 70},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(rural: 70),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'The network maximum is 70 km/h unless signed lower. There is no motorway.',
      ],
    ),
    'LI': CountryRoadProfile(
      countryCode: 'LI',
      name: 'Liechtenstein',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        expressway: 100,
        rural: 80,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'CHF',
      motorcycleAdvisories: [
        'No domestic motorway. Check Swiss vignette requirements before crossing the border.',
      ],
    ),
    'MT': CountryRoadProfile(
      countryCode: 'MT',
      name: 'Malta',
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Keep left on Malta and Gozo. There is no motorway. Follow posted limits.',
      ],
    ),
    'NO': CountryRoadProfile(
      countryCode: 'NO',
      name: 'Norway',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 100,
        rural: 80,
        urban: 50,
        legalNotes: 'Some motorway sections are signed 110 km/h.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'NOK',
      motorcycleAdvisories: [
        'Use daytime lights and keep a reflective vest within reach.',
      ],
    ),
    'SE': CountryRoadProfile(
      countryCode: 'SE',
      name: 'Sweden',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 70,
        urban: 50,
        legalNotes: 'Motorway limits of 110 or 120 km/h depend on signs.',
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'SEK',
      motorcycleAdvisories: [
        'Check congestion charge exemptions and the Öresund bridge toll.',
      ],
    ),
    'DK': CountryRoadProfile(
      countryCode: 'DK',
      name: 'Denmark',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 80,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'DKK',
      motorcycleAdvisories: [
        'Do not filter between lanes in a traffic jam. Check bridge tolls.',
      ],
    ),
    'FI': CountryRoadProfile(
      countryCode: 'FI',
      name: 'Finland',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 80,
        urban: 50,
        legalNotes:
            'Motorways can be signed 120 km/h in summer and 100 km/h in winter.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Do not filter in traffic. Check seasonal speed signs.',
      ],
    ),
    'IS': CountryRoadProfile(
      countryCode: 'IS',
      name: 'Iceland',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        urban: 50,
        legalNotes:
            'No motorway. Outside towns the maximum is 90 km/h on paved roads and 80 on gravel.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'ISK',
      motorcycleAdvisories: [
        'Check gravel surfaces, weather and closures before departure.',
      ],
    ),
    'PL': CountryRoadProfile(
      countryCode: 'PL',
      name: 'Poland',
      acceptedSpeedLimits: {..._metric130, 140},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 140,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'PLN',
      motorcycleAdvisories: [
        'Check motorway toll sections and local bus-lane permissions.',
      ],
    ),
    'CZ': CountryRoadProfile(
      countryCode: 'CZ',
      name: 'Czechia',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'CZK',
      motorcycleAdvisories: [
        'Motorcycles are exempt from the motorway vignette.',
      ],
    ),
    'SK': CountryRoadProfile(
      countryCode: 'SK',
      name: 'Slovakia',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Motorcycles are exempt from the motorway vignette. Check vehicle classification for combinations.',
      ],
    ),
    'HU': CountryRoadProfile(
      countryCode: 'HU',
      name: 'Hungary',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.vignette,
      currencyCode: 'HUF',
      motorcycleAdvisories: [
        'Check the D1M motorcycle e-vignette before using toll roads. Filter only where permitted in stationary queues.',
      ],
    ),
    'SI': CountryRoadProfile(
      countryCode: 'SI',
      name: 'Slovenia',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.vignette,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Buy a motorcycle e-vignette before entering designated motorways or expressways.',
      ],
    ),
    'HR': CountryRoadProfile(
      countryCode: 'HR',
      name: 'Croatia',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      motorcycleAdvisories: ['Allow for distance-based motorway tolls.'],
    ),
    'GR': CountryRoadProfile(
      countryCode: 'GR',
      name: 'Greece',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Allow for motorway tolls. Check lower limits for motorcycles up to 125 cc and the rider alcohol limit of 0.2 g/L.',
      ],
    ),
    'CY': CountryRoadProfile(
      countryCode: 'CY',
      name: 'Cyprus',
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 100,
        rural: 80,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Keep left and read speed signs in km/h. Enforcement alerts are disabled.',
      ],
    ),
    'RO': CountryRoadProfile(
      countryCode: 'RO',
      name: 'Romania',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
        legalNotes: 'European routes can have a 100 km/h limit.',
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'RON',
      motorcycleAdvisories: ['Motorcycles are exempt from the rovinieta.'],
    ),
    'BG': CountryRoadProfile(
      countryCode: 'BG',
      name: 'Bulgaria',
      acceptedSpeedLimits: {..._metric130, 140},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 140,
        rural: 90,
        urban: 50,
        legalNotes:
            'Road Traffic Act art. 21 (DV 64/2025, from 7 September 2025) sets 140 km/h for A and A2 motorcycles on motorways. Do not infer a posted limit.',
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.none,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Motorcycles are exempt from the vignette. Check the licence category and signs before joining a motorway.',
      ],
    ),
    'RS': CountryRoadProfile(
      countryCode: 'RS',
      name: 'Serbia',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(rural: 80, urban: 50),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'RSD',
      motorcycleAdvisories: [
        'Motorcycles have a zero alcohol limit. Check posted motorway speeds and tolls.',
      ],
    ),
    'BA': CountryRoadProfile(
      countryCode: 'BA',
      name: 'Bosnia and Herzegovina',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 80,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'BAM',
      motorcycleAdvisories: [
        'Check motorway toll sections. Enforcement alerts are disabled.',
      ],
    ),
    'ME': CountryRoadProfile(
      countryCode: 'ME',
      name: 'Montenegro',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 80,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Check tunnel and motorway tolls and lower signed limits.',
      ],
    ),
    'AL': CountryRoadProfile(
      countryCode: 'AL',
      name: 'Albania',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 110,
        rural: 80,
        urban: 40,
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'ALL',
      motorcycleAdvisories: [
        'Watch for lower signed limits when entering towns.',
      ],
    ),
    'MK': CountryRoadProfile(
      countryCode: 'MK',
      name: 'North Macedonia',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 90,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'MKD',
      motorcycleAdvisories: [
        'Allow for motorway toll sections. Enforcement alerts are disabled.',
      ],
    ),
    'EE': CountryRoadProfile(
      countryCode: 'EE',
      name: 'Estonia',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 90,
        urban: 50,
        legalNotes:
            'Some dual carriageways are signed up to 110 km/h in summer.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Check seasonal dual carriageway signs before increasing speed.',
      ],
    ),
    'LV': CountryRoadProfile(
      countryCode: 'LV',
      name: 'Latvia',
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(rural: 90, urban: 50),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Follow posted limits on main roads. There is no general motorway limit.',
      ],
    ),
    'LT': CountryRoadProfile(
      countryCode: 'LT',
      name: 'Lithuania',
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        rural: 90,
        urban: 50,
        legalNotes: 'Motorways 130 km/h in summer and 110 in winter.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'EUR',
      motorcycleAdvisories: [
        'Check winter motorway limits and weather restrictions.',
      ],
    ),
    'TR': CountryRoadProfile(
      countryCode: 'TR',
      name: 'Türkiye',
      region: CountryRegion.asia,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 100,
        expressway: 90,
        rural: 80,
        urban: 50,
        legalNotes:
            'KGM L3 motorcycle limits. Divided roads 90 and motorways 100 km/h. Other motorcycle classes have lower limits.',
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'TRY',
      motorcycleAdvisories: [
        'Register foreign plates for HGS electronic tolls before using toll roads.',
      ],
    ),
    'US': CountryRoadProfile(
      countryCode: 'US',
      name: 'United States',
      region: CountryRegion.northAmerica,
      distanceUnit: DistanceUnit.miles,
      speedUnit: SpeedUnit.milesPerHour,
      speedSignStyle: SpeedSignStyle.mutcdRectangle,
      acceptedSpeedLimits: {
        5,
        10,
        15,
        20,
        25,
        30,
        35,
        40,
        45,
        50,
        55,
        60,
        65,
        70,
        75,
        80,
        85,
      },
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        legalNotes: 'Limits vary by state, road and local ordinance.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: 'Alerts disabled pending state-specific review.',
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'USD',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        UsStateMotorcycleRules.hovNote,
        'Check state helmet and lane filtering laws. Check E-ZPass or regional toll arrangements.',
        'New York City prohibits right turns on red unless expressly signed.',
        'Pumps show AKI octane and prices per US gallon. Check ethanol content separately.',
      ],
    ),
    'CA': CountryRoadProfile(
      countryCode: 'CA',
      name: 'Canada',
      region: CountryRegion.northAmerica,
      speedSignStyle: SpeedSignStyle.mutcdRectangle,
      acceptedSpeedLimits: {15, 25, ..._metric120},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        legalNotes: 'Limits vary by province, territory and municipality.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote:
          'Alerts disabled pending provincial and territorial review.',
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'CAD',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Do not turn right on red on the island of Montréal or where signs prohibit it.',
        'Read MAXIMUM signs in km/h. Check seasonal highway closures and provincial motorcycle rules.',
      ],
    ),
    'MX': CountryRoadProfile(
      countryCode: 'MX',
      name: 'Mexico',
      region: CountryRegion.northAmerica,
      acceptedSpeedLimits: {5, ..._metric120},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        urban: 50,
        legalNotes:
            'Federal highways can be signed up to 110 km/h. Unsigned carreteras are 100 by day and 90 at night. Check local rules.',
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'MXN',
      motorcycleAdvisories: [
        'Check cuota tolls and libre alternatives. Cross topes at no more than 5 km/h.',
      ],
    ),
    'AU': CountryRoadProfile(
      countryCode: 'AU',
      name: 'Australia',
      region: CountryRegion.oceania,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: {..._metric130, 25},
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        legalNotes:
            'Common limits are 50 km/h urban and 100 open, with 110 on signed sections. Limits vary by state.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'AUD',
      motorcycleAdvisories: [
        'Keep left. Check state or territory rules, especially learner and provisional licence caps.',
      ],
    ),
    'NZ': CountryRoadProfile(
      countryCode: 'NZ',
      name: 'New Zealand',
      region: CountryRegion.oceania,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(rural: 100, urban: 50),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'NZD',
      motorcycleAdvisories: [
        'Keep left. Follow lower town and school-zone signs.',
      ],
    ),
    'JP': CountryRoadProfile(
      countryCode: 'JP',
      name: 'Japan',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      speedSignStyle: SpeedSignStyle.japanCircle,
      motorwayMinimumCc: 125,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 100,
        rural: 60,
        urban: 30,
        legalNotes:
            '60 km/h on ordinary roads with a centre line. The 30 km/h rule applies to qualifying unmarked residential roads.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'JPY',
      motorcycleAdvisories: [
        'Motorcycles of 125 cc or less cannot use expressways.',
        'Ordinary mopeds (typically up to 50 cc) use two-stage right turns at signed or qualifying signalised junctions with three or more lanes.',
      ],
    ),
    'KR': CountryRoadProfile(
      countryCode: 'KR',
      name: 'South Korea',
      region: CountryRegion.asia,
      motorwaysProhibitedForMotorcycles: true,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        urban: 50,
        legalNotes:
            'Rural limits vary between 60 and 80 km/h. Watch for 30 km/h side streets.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'KRW',
      motorcycleAdvisories: [
        'Road Traffic Act Art. 63 bans all ordinary motorcycles from expressways and car-only roads, regardless of displacement. Only emergency motorcycles are excepted.',
      ],
    ),
    'TW': CountryRoadProfile(
      countryCode: 'TW',
      name: 'Taiwan',
      region: CountryRegion.asia,
      motorwayMinimumCc: 550,
      acceptedSpeedLimits: _metric120,
      enforcementLegalNote: _unreviewed,
      currencyCode: 'TWD',
      motorcycleAdvisories: [
        'Green plates up to 50 cc, white above 50 through 250, yellow above 250 and below 550, red from 550 cc.',
        'Only eligible red plates may use national freeways on officially announced sections and hours. No passengers or same-lane overtaking. Check separate expressway restrictions.',
      ],
    ),
    'SG': CountryRoadProfile(
      countryCode: 'SG',
      name: 'Singapore',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'SGD',
      motorcycleAdvisories: [
        'Keep left and check Electronic Road Pricing requirements before riding.',
      ],
    ),
    'HK': CountryRoadProfile(
      countryCode: 'HK',
      name: 'Hong Kong',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'HKD',
      motorcycleAdvisories: [
        'Keep left. Check cross-border permits and tunnel tolls.',
      ],
    ),
    'TH': CountryRoadProfile(
      countryCode: 'TH',
      name: 'Thailand',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        expressway: 80,
        rural: 70,
        urban: 60,
        legalNotes: 'Ordinary motorcycle limit on divided roads is 80 km/h.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'THB',
      motorcycleAdvisories: [
        'Check motorcycle access before using a motorway. High-power motorcycle rules differ.',
      ],
    ),
    'VN': CountryRoadProfile(
      countryCode: 'VN',
      name: 'Vietnam',
      region: CountryRegion.asia,
      acceptedSpeedLimits: _metric120,
      enforcementLegalNote: _unreviewed,
      currencyCode: 'VND',
      motorcycleAdvisories: [
        'Check motorcycle restrictions in cities and on expressways. Follow posted limits for your vehicle class.',
      ],
    ),
    'MY': CountryRoadProfile(
      countryCode: 'MY',
      name: 'Malaysia',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 110,
        legalNotes:
            'Rural limits vary from 70 to 90 km/h and urban limits from 50 to 80.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'MYR',
      motorcycleAdvisories: [
        'Keep left and check route-specific motorcycle lanes and restrictions.',
      ],
    ),
    'ID': CountryRoadProfile(
      countryCode: 'ID',
      name: 'Indonesia',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 100,
        rural: 80,
        urban: 50,
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'IDR',
      motorcycleAdvisories: [
        'Keep left and check motorcycle access before using toll roads.',
      ],
    ),
    'IN': CountryRoadProfile(
      countryCode: 'IN',
      name: 'India',
      region: CountryRegion.asia,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 80,
        expressway: 80,
        urban: 60,
        legalNotes:
            '80 km/h on divided roads and expressways only where motorcycles are permitted.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'INR',
      motorcycleAdvisories: [
        'Many access-controlled roads ban motorcycles. Confirm permission for the specific corridor first.',
      ],
    ),
    'AE': CountryRoadProfile(
      countryCode: 'AE',
      name: 'United Arab Emirates',
      region: CountryRegion.asia,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'AED',
      motorcycleAdvisories: [
        'Check emirate-specific lane restrictions and electronic tolls.',
      ],
    ),
    'OM': CountryRoadProfile(
      countryCode: 'OM',
      name: 'Oman',
      region: CountryRegion.asia,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'OMR',
      motorcycleAdvisories: [
        'Check road access and weather before crossing wadis.',
      ],
    ),
    'ZA': CountryRoadProfile(
      countryCode: 'ZA',
      name: 'South Africa',
      region: CountryRegion.africa,
      drivingSide: RoadDrivingSide.left,
      motorwayMinimumCc: 50,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        rural: 100,
        urban: 60,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'ZAR',
      motorcycleAdvisories: [
        'Freeways exclude motorcycles of 50 cc or less and electric motorcycles.',
      ],
    ),
    'MA': CountryRoadProfile(
      countryCode: 'MA',
      name: 'Morocco',
      region: CountryRegion.africa,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 120,
        rural: 100,
        urban: 60,
      ),
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'MAD',
      motorcycleAdvisories: [
        'Allow for autoroute tolls and border formalities at the Ceuta and Melilla crossings.',
      ],
    ),
    'NA': CountryRoadProfile(
      countryCode: 'NA',
      name: 'Namibia',
      region: CountryRegion.africa,
      drivingSide: RoadDrivingSide.left,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'NAD',
      motorcycleAdvisories: [
        'Keep left. Check surface conditions and posted limits on gravel roads.',
      ],
    ),
    'AR': CountryRoadProfile(
      countryCode: 'AR',
      name: 'Argentina',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: _metric130,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        motorway: 130,
        rural: 110,
        legalNotes: 'Urban streets 40 km/h and avenues 60.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'ARS',
      motorcycleAdvisories: [
        'Check urban street and avenue limits separately.',
      ],
    ),
    'CL': CountryRoadProfile(
      countryCode: 'CL',
      name: 'Chile',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        expressway: 120,
        rural: 100,
        urban: 50,
        legalNotes: '120 km/h applies to qualifying multi-lane rural roads.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'CLP',
      motorcycleAdvisories: ['Check signed limits on multi-lane rural roads.'],
    ),
    'BR': CountryRoadProfile(
      countryCode: 'BR',
      name: 'Brazil',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        expressway: 110,
        rural: 100,
        legalNotes:
            'Dual rural highways 110 km/h, single carriageways 100. Urban limits vary from 30 to 80.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'BRL',
      motorcycleAdvisories: [
        'Wear a helmet and protective clothing. Check urban road classifications.',
      ],
    ),
    'CO': CountryRoadProfile(
      countryCode: 'CO',
      name: 'Colombia',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: _metric120,
      defaultMotorcycleLimits: CountryDefaultSpeedLimits(
        expressway: 120,
        rural: 90,
        urban: 50,
        legalNotes: 'Up to 120 km/h on qualifying dual carriageways only.',
      ),
      enforcementLegalNote: _unreviewed,
      currencyCode: 'COP',
      motorcycleAdvisories: [
        'Check local pico y placa restrictions for motorcycles. Watch for 30 km/h school and residential zones.',
      ],
    ),
    'PE': CountryRoadProfile(
      countryCode: 'PE',
      name: 'Peru',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'PEN',
      motorcycleAdvisories: [
        'Check local signs, tolls and motorcycle access restrictions.',
      ],
    ),
    'UY': CountryRoadProfile(
      countryCode: 'UY',
      name: 'Uruguay',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'UYU',
      motorcycleAdvisories: [
        'Check local signs, tolls and motorcycle access restrictions.',
      ],
    ),
    'EC': CountryRoadProfile(
      countryCode: 'EC',
      name: 'Ecuador',
      region: CountryRegion.southAmerica,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'USD',
      motorcycleAdvisories: [
        'Check local signs, tolls and motorcycle access restrictions.',
      ],
    ),
    'CR': CountryRoadProfile(
      countryCode: 'CR',
      name: 'Costa Rica',
      region: CountryRegion.northAmerica,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'CRC',
      motorcycleAdvisories: [
        'Check local signs, tolls and motorcycle access restrictions.',
      ],
    ),
    'PA': CountryRoadProfile(
      countryCode: 'PA',
      name: 'Panama',
      region: CountryRegion.northAmerica,
      acceptedSpeedLimits: {},
      enforcementLegalNote: _unreviewed,
      currencyCode: 'USD',
      motorcycleAdvisories: [
        'Check local signs, tolls and motorcycle access restrictions.',
      ],
    ),
  };
}
