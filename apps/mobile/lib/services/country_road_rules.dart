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

enum TollSystem { none, barrierOrElectronic, vignette, mixed }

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
    required this.defaultMotorcycleLimits,
    required this.enforcementPolicy,
    this.enforcementLegalNote,
    required this.tollSystem,
    required this.currencyCode,
    required this.standardPetrolGrade,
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

  /// A relay integration exists. Availability still depends on its operator.
  final bool supportsLiveFuelPrices;
  final String? fuelSourceNote;
}

abstract final class CountryRoadRulesRegistry {
  static CountryRoadProfile? lookup(String? countryCode) =>
      profiles[countryCode?.trim().toUpperCase()];

  static CountryRoadProfile fallbackFor(RoadJurisdiction road) {
    final code = road.countryCode.toUpperCase();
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
            'JP' => SpeedSignStyle.japanCircle,
            'PR' => SpeedSignStyle.mutcdRectangle,
            _ => SpeedSignStyle.viennaCircle,
          },
          acceptedSpeedLimits: const {},
          defaultMotorcycleLimits: const CountryDefaultSpeedLimits(),
          enforcementPolicy: EnforcementAlertPolicy.prohibited,
          enforcementLegalNote: 'Alerts disabled pending local review.',
          tollSystem: TollSystem.none,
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
    for (final code
        in 'AL AT BA BG BY CY CZ DK EE FI GR HR HU IS LI LT LV MC MD ME MK MT NO PL RO RS RU SE SI SK SM UA XK'
            .split(' '))
      code: CountryRegion.europe,
    for (final code in 'BS BZ CR CU DO GL GT HN HT JM MX NI PA PR SV TT'.split(
      ' ',
    ))
      code: CountryRegion.northAmerica,
    for (final code in 'AR BO BR CL CO EC FK GY PE PY SR UY VE'.split(' '))
      code: CountryRegion.southAmerica,
    for (final code in 'AU FJ NC NZ PG SB VU WS'.split(' '))
      code: CountryRegion.oceania,
    for (final code
        in 'AE AF AM AZ BD BN BT CN GE ID IL IN IQ IR JO JP KG KH KP KR KW KZ LA LB LK MM MN MY NP OM PH PK PS QA SA SY TH TJ TL TM TR TW UZ VN YE'
            .split(' '))
      code: CountryRegion.asia,
    for (final code
        in 'AO BF BI BJ BW CD CF CG CI CM DJ DZ EG EH ER ET GA GH GM GN GQ GW KE LR LS LY MA MG ML MR MW MZ NA NE NG RW SD SL SN SO SS SZ TD TF TG TN TZ UG ZA ZM ZW'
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
        'Check snow restrictions at Port d’Envalira and the toll for the Envalira tunnel.',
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
        'Motorcycles need a vignette on designated motorways and expressways.',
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
        legalNotes: 'Observe signed IG-L environmental limits.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.vignette,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
        'Check motorcycle vignette coverage and separate section tolls.',
        'Selected Tirol roads seasonally ban motorcycles with registered stationary noise above 95 dB(A).',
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
            'Dry limits. Rain reduces autostrada and main extraurban limits.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e5',
      motorcycleAdvisories: [
        'Check local ZTL permits before entering historic centres.',
        'Check rider age and motorcycle eligibility before joining an autostrada.',
      ],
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
            'Rural local roads generally 60, regional roads 80. Follow signs on national roads.',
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
        'Check local low-emission zone rules for motorcycles and foreign registrations.',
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
            'Motorway limits vary by section and time of day. Check overhead signs and time plates.',
      ),
      enforcementPolicy: EnforcementAlertPolicy.prohibited,
      enforcementLegalNote: _unreviewed,
      tollSystem: TollSystem.barrierOrElectronic,
      currencyCode: 'EUR',
      standardPetrolGrade: 'e10',
      motorcycleAdvisories: [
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
        'Check state helmet and lane filtering laws.',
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
        'Read MAXIMUM signs in km/h. Check seasonal highway closures and provincial motorcycle rules.',
      ],
    ),
  };
}
