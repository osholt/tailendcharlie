import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../domain/imported_route.dart';
import 'country_road_rules.dart' show SpeedSignStyle;
import 'road_routing.dart' show ValhallaMotorcycleRoutingService;
import 'routing_service_endpoints.dart';

export 'country_road_rules.dart' show SpeedSignStyle;

enum SpeedLimitLookupOutcome {
  known,
  noTaggedLimit,
  poorAccuracy,
  poorMatch,
  unsupportedRegion,
  unavailable,
}

/// How one country posts its limits, and which values it can post.
///
/// A mapped value a country's signs cannot carry is withheld rather than
/// shown: it is mistagged, foreign, or in the wrong unit (#145).
class SpeedLimitJurisdictionRule {
  const SpeedLimitJurisdictionRule._({
    required this.countryCode,
    this.usesMilesPerHour = false,
    this.signStyle = SpeedSignStyle.viennaCircle,
    this.allowsUnlimited = false,
    this.acceptedLimits,
  });

  /// The rule for an ISO 3166-1 alpha-2 [countryCode], or null when the code is
  /// not one: nothing can then be said about the unit, so nothing is shown.
  static SpeedLimitJurisdictionRule? forCountry(String? countryCode) {
    final code = _normalisedCountryCode(countryCode);
    if (code == null || !_isoCountryCodes.contains(code)) return null;
    final signStyle = _mutcdCountryCodes.contains(code)
        ? SpeedSignStyle.mutcdRectangle
        : code == 'JP'
        ? SpeedSignStyle.japanCircle
        : SpeedSignStyle.viennaCircle;
    return SpeedLimitJurisdictionRule._(
      countryCode: code,
      usesMilesPerHour: _mphCountryCodes.contains(code),
      signStyle: signStyle,
      allowsUnlimited: _unlimitedCountryCodes.contains(code),
      acceptedLimits: _ukSignCountryCodes.contains(code)
          ? _ukLimitsMph
          : _usCountryCodes.contains(code)
          ? _usLimitsMph
          : _mphCountryCodes.contains(code)
          ? _otherLimitsMph
          : code == 'ES'
          ? _spanishLimitsKph
          : null,
    );
  }

  final String countryCode;
  final bool usesMilesPerHour;
  final SpeedSignStyle signStyle;

  /// Whether a road here can be derestricted. Elsewhere a mapped
  /// `maxspeed=none` is a tagging error, not an infinity sign.
  final bool allowsUnlimited;

  /// Every value a sign here can carry, in its own unit, or null when any value
  /// from [minimumKilometresPerHour] to [maximumKilometresPerHour] is credible.
  final Set<int>? acceptedLimits;

  static const minimumKilometresPerHour = 5;
  static const maximumKilometresPerHour = 150;

  /// The number on the sign for a mapped limit in km/h, or null when no sign
  /// here could carry it.
  ///
  /// Checking mph values against a closed set also fails safe if a service ever
  /// reported mph where km/h was asked for.
  int? signValueFor(int kilometresPerHour) {
    if (kilometresPerHour <= 0) return null;
    final value = usesMilesPerHour
        ? (kilometresPerHour / 1.609344).round()
        : kilometresPerHour;
    final accepted = acceptedLimits;
    final credible = accepted != null
        ? accepted.contains(value)
        : value >= minimumKilometresPerHour &&
              value <= maximumKilometresPerHour;
    return credible ? value : null;
  }
}

/// Whether [countryCode] posts its limits in miles per hour.
bool isMphCountry(String? countryCode) =>
    _mphCountryCodes.contains(_normalisedCountryCode(countryCode));

String? _normalisedCountryCode(String? countryCode) =>
    countryCode?.trim().toUpperCase();

const _ukSignCountryCodes = {'GB', 'IM', 'JE', 'GG'};
const _usCountryCodes = {'US', 'PR', 'VI', 'GU', 'AS', 'MP'};
const _mutcdCountryCodes = {..._usCountryCodes, 'CA'};
const _mphCountryCodes = {
  ..._ukSignCountryCodes,
  ..._usCountryCodes,
  'LR', 'MM', 'BS', 'BZ', 'AG', 'DM', 'GD', 'KN', 'LC', 'VC', 'VG', 'KY', //
  'TC', 'AI', 'MS', 'SH', 'FK', 'WS', //
};

/// Great Britain has no derestricted road. It is listed because a mapped
/// `maxspeed=none` there has been shown since #164.
const _unlimitedCountryCodes = {'GB', 'IM', 'DE'};

const _ukLimitsMph = {20, 30, 40, 50, 60, 70};
const _usLimitsMph = {
  15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, //
};
const _otherLimitsMph = {5, 10, ..._usLimitsMph};
const _spanishLimitsKph = {20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120};

/// ISO 3166-1 alpha-2, plus `XK`, the user-assigned code in general use for
/// Kosovo and the one the bundled road-jurisdiction layer carries.
final _isoCountryCodes = Set<String>.unmodifiable(
  ('AD AE AF AG AI AL AM AO AQ AR AS AT AU AW AX AZ BA BB BD BE BF BG BH BI '
          'BJ BL BM BN BO BQ BR BS BT BV BW BY BZ CA CC CD CF CG CH CI CK CL '
          'CM CN CO CR CU CV CW CX CY CZ DE DJ DK DM DO DZ EC EE EG EH ER ES '
          'ET FI FJ FK FM FO FR GA GB GD GE GF GG GH GI GL GM GN GP GQ GR GS '
          'GT GU GW GY HK HM HN HR HT HU ID IE IL IM IN IO IQ IR IS IT JE JM '
          'JO JP KE KG KH KI KM KN KP KR KW KY KZ LA LB LC LI LK LR LS LT LU '
          'LV LY MA MC MD ME MF MG MH MK ML MM MN MO MP MQ MR MS MT MU MV MW '
          'MX MY MZ NA NC NE NF NG NI NL NO NP NR NU NZ OM PA PE PF PG PH PK '
          'PL PM PN PR PS PT PW PY QA RE RO RS RU RW SA SB SC SD SE SG SH SI '
          'SJ SK SL SM SN SO SR SS ST SV SX SY SZ TC TD TF TG TH TJ TK TL TM '
          'TN TO TR TT TV TW TZ UA UG UM US UY UZ VA VC VE VG VI VN VU WF WS '
          'XK YE YT ZA ZM ZW')
      .split(' '),
);

/// A national default limit for a motorcycle, with the rule it comes from.
class StatutorySpeedLimit {
  const StatutorySpeedLimit({
    required this.kilometresPerHour,
    required this.basis,
  });

  final int kilometresPerHour;
  final String basis;
}

/// The national default for a solo motorcycle on an unsigned road, or null
/// where no single number is true.
///
/// [roadClass] is Valhalla's vocabulary. The gaps are deliberate. Spanish
/// streets are 20, 30 or 50 by lane count and layout, and Andorran ones 40 or
/// 50. French rural roads are 80 or 90 by département, less in rain
/// (`docs/france-speed-limit-findings.md`). An unsigned autobahn has an
/// advisory speed, not a limit. Irish local roads fell to 60 km/h in February
/// 2025, and `unclassified` does not say which roads those are. Belgian rural
/// roads split by region (Flanders 70 vs Wallonia 90), Dutch motorways split
/// by time of day (100 daytime / 130 night), and US/CA/AU vary by state or
/// province. Turkey sets lower motorway limits for L3 motorcycles (100 km/h)
/// than for cars; Bulgaria raised A/A2 motorcycle motorway limits to 140 km/h
/// from 7 September 2025 (DV 64/2025).
StatutorySpeedLimit? statutoryMotorcycleSpeedLimit({
  required String countryCode,
  required String roadClass,
  bool isUrban = false,
}) {
  final country = _normalisedCountryCode(countryCode);
  final (int, String)? found;
  if (roadClass == 'motorway') {
    found = switch (country) {
      'ES' => (120, 'Spanish statutory default (autopista / autovía)'),
      'PT' => (120, 'Portuguese statutory default (autoestrada)'),
      'IT' => (130, 'Italian statutory default (autostrada)'),
      'AT' => (130, 'Austrian statutory default (Autobahn)'),
      'CH' => (120, 'Swiss statutory default (Autobahn)'),
      'IE' => (120, 'Irish statutory default (motorway)'),
      'BE' => (120, 'Belgian statutory default (motorway)'),
      'DK' => (130, 'Danish statutory default (motorvej)'),
      'PL' => (140, 'Polish statutory default (autostrada)'),
      'CZ' => (130, 'Czech statutory default (dálnice)'),
      'SK' => (130, 'Slovak statutory default (diaľnica)'),
      'HU' => (130, 'Hungarian statutory default (autópálya)'),
      'SI' => (130, 'Slovenian statutory default (avtocesta)'),
      'HR' => (130, 'Croatian statutory default (autocesta)'),
      'BG' => (140, 'Bulgarian statutory default (A/A2 motorcycle motorway)'),
      'TR' => (100, 'Turkish statutory default (L3 motorcycle motorway limit)'),
      'JP' => (100, 'Japanese statutory default (expressway)'),
      'ZA' => (120, 'South African statutory default (freeway)'),
      'MA' => (120, 'Moroccan statutory default (autoroute)'),
      _ => null,
    };
  } else if (isUrban) {
    found = switch (country) {
      'PT' => (50, 'Portuguese statutory default (built-up area)'),
      'IT' => (50, 'Italian statutory default (built-up area)'),
      'AT' => (50, 'Austrian statutory default (built-up area)'),
      'CH' => (50, 'Swiss statutory default (built-up area)'),
      'BE' => (50, 'Belgian statutory default (built-up area)'),
      'NL' => (50, 'Dutch statutory default (built-up area)'),
      'NO' => (50, 'Norwegian statutory default (built-up area)'),
      'DK' => (50, 'Danish statutory default (built-up area)'),
      'PL' => (50, 'Polish statutory default (built-up area)'),
      'CZ' => (50, 'Czech statutory default (built-up area)'),
      'SK' => (50, 'Slovak statutory default (built-up area)'),
      'HU' => (50, 'Hungarian statutory default (built-up area)'),
      'SI' => (50, 'Slovenian statutory default (built-up area)'),
      'HR' => (50, 'Croatian statutory default (built-up area)'),
      'BG' => (50, 'Bulgarian statutory default (built-up area)'),
      'TR' => (50, 'Turkish statutory default (built-up area)'),
      'NZ' => (50, 'New Zealand statutory default (urban road)'),
      'ZA' => (60, 'South African statutory default (urban road)'),
      'MA' => (60, 'Moroccan statutory default (built-up area)'),
      _ => null,
    };
  } else {
    found = switch ((country, roadClass)) {
      ('PT', 'trunk') => (100, 'Portuguese statutory default (via reservada)'),
      ('IT', 'trunk') => (
        110,
        'Italian statutory default (strada extraurbana principale)',
      ),
      ('CH', 'trunk') => (100, 'Swiss statutory default (Autostrasse)'),
      ('IE', 'trunk' || 'primary') => (
        100,
        'Irish statutory default (national road)',
      ),
      ('IE', 'secondary' || 'tertiary') => (
        80,
        'Irish statutory default (regional road)',
      ),
      // An unsigned German trunk road may be built as a motorway, where the
      // general 100 does not apply.
      ('DE', 'trunk') => null,
      (_, 'trunk' || 'primary' || 'secondary' || 'tertiary') =>
        switch (country) {
          'ES' => (90, 'Spanish statutory default (carretera convencional)'),
          'PT' => (90, 'Portuguese statutory default (outside built-up areas)'),
          'AD' => (90, 'Andorran statutory default (outside built-up areas)'),
          'DE' => (100, 'German statutory default (outside built-up areas)'),
          'IT' => (90, 'Italian statutory default (outside built-up areas)'),
          'AT' => (100, 'Austrian statutory default (outside built-up areas)'),
          'CH' => (80, 'Swiss statutory default (outside built-up areas)'),
          'NL' => (80, 'Dutch statutory default (outside built-up areas)'),
          'NO' => (80, 'Norwegian statutory default (outside built-up areas)'),
          'DK' => (80, 'Danish statutory default (outside built-up areas)'),
          'PL' => (90, 'Polish statutory default (outside built-up areas)'),
          'CZ' => (90, 'Czech statutory default (outside built-up areas)'),
          'SK' => (90, 'Slovak statutory default (outside built-up areas)'),
          'HU' => (90, 'Hungarian statutory default (outside built-up areas)'),
          'SI' => (90, 'Slovenian statutory default (outside built-up areas)'),
          'HR' => (90, 'Croatian statutory default (outside built-up areas)'),
          'BG' => (90, 'Bulgarian statutory default (outside built-up areas)'),
          'NZ' => (100, 'New Zealand statutory default (open road)'),
          'JP' => (60, 'Japanese statutory default (general road)'),
          'ZA' => (100, 'South African statutory default (rural road)'),
          'MA' => (100, 'Moroccan statutory default (outside built-up areas)'),
          _ => null,
        },
      _ => null,
    };
  }
  return found == null
      ? null
      : StatutorySpeedLimit(kilometresPerHour: found.$1, basis: found.$2);
}

class SpeedLimitLocation {
  const SpeedLimitLocation({
    required this.point,
    required this.recordedAt,
    this.accuracyMeters,
    this.headingDegrees,
  });

  final GeoPoint point;
  final DateTime recordedAt;
  final double? accuracyMeters;
  final double? headingDegrees;
}

class PostedSpeedLimit {
  const PostedSpeedLimit({
    required this.milesPerHour,
    required this.source,
    required this.checkedAt,
    required this.matchDistanceMeters,
    this.roadName,
    this.roadId,
    this.countryCode,
    this.isStatutoryDefault = false,
    this.statutoryBasis,
    this.signStyle = SpeedSignStyle.viennaCircle,
  }) : kilometresPerHour = null,
       unlimited = false;

  const PostedSpeedLimit.kilometresPerHour({
    required this.kilometresPerHour,
    required this.source,
    required this.checkedAt,
    required this.matchDistanceMeters,
    this.roadName,
    this.roadId,
    this.countryCode,
    this.isStatutoryDefault = false,
    this.statutoryBasis,
    this.signStyle = SpeedSignStyle.viennaCircle,
  }) : milesPerHour = null,
       unlimited = false;

  const PostedSpeedLimit.unlimited({
    required this.source,
    required this.checkedAt,
    required this.matchDistanceMeters,
    this.roadName,
    this.roadId,
    this.countryCode,
    this.isStatutoryDefault = false,
    this.statutoryBasis,
    this.signStyle = SpeedSignStyle.viennaCircle,
  }) : milesPerHour = null,
       kilometresPerHour = null,
       unlimited = true;

  final int? milesPerHour;
  final int? kilometresPerHour;
  final bool unlimited;
  final String source;
  final DateTime checkedAt;
  final double matchDistanceMeters;
  final String? roadName;

  /// Stable OSM/Valhalla road identity, including travel direction where known.
  ///
  /// It is deliberately not shown to the rider. The look-ahead cache uses it so
  /// several sampled positions on the same road share one answer (#164).
  final String? roadId;
  final String? countryCode;

  /// True when no limit is mapped for this road and the number is the national
  /// default for its class. It is not a posted limit and must not be shown as
  /// one.
  final bool isStatutoryDefault;

  /// The rule a statutory default comes from. Null for a mapped limit.
  final String? statutoryBasis;
  final SpeedSignStyle signStyle;

  int? get signValue => milesPerHour ?? kilometresPerHour;

  /// An unlimited road has no number to take the unit from, so its country
  /// decides. With no country either, it stays mph as it always was.
  bool get usesKilometresPerHour =>
      kilometresPerHour != null ||
      (milesPerHour == null &&
          countryCode != null &&
          !isMphCountry(countryCode));

  String get speedUnitLabel => usesKilometresPerHour ? 'km/h' : 'mph';

  String get spokenSpeedUnit =>
      usesKilometresPerHour ? 'kilometres per hour' : 'miles per hour';
}

class SpeedLimitLookupResult {
  const SpeedLimitLookupResult._(this.outcome, this.limit);

  const SpeedLimitLookupResult.known(PostedSpeedLimit limit)
    : this._(SpeedLimitLookupOutcome.known, limit);

  const SpeedLimitLookupResult.unknown(SpeedLimitLookupOutcome lookupOutcome)
    : assert(lookupOutcome != SpeedLimitLookupOutcome.known),
      outcome = lookupOutcome,
      limit = null;

  final SpeedLimitLookupOutcome outcome;
  final PostedSpeedLimit? limit;
}

abstract interface class SpeedLimitProvider {
  /// Matches [current] to a road and reports its mapped limit.
  ///
  /// [previous] is an earlier fix the bike has genuinely travelled from, and is
  /// null when there is none: a first fix, or a stationary rider. It is not a
  /// precondition - a stationary fix resolves the current road too - but it is
  /// what supplies a travel heading, so a null one means an implementation must
  /// establish its confidence some other way rather than guess a direction
  /// (#126).
  Future<SpeedLimitLookupResult> lookup({
    required SpeedLimitLocation current,
    SpeedLimitLocation? previous,
  });

  void close();
}

/// A road answer resolved before the rider reaches [anchor].
class PrefetchedSpeedLimit {
  const PrefetchedSpeedLimit({
    required this.roadId,
    required this.anchor,
    required this.headingDegrees,
    required this.result,
  });

  final String roadId;
  final GeoPoint anchor;
  final double? headingDegrees;
  final SpeedLimitLookupResult result;
}

/// Optional provider capability used to resolve a route or heading in one pass.
abstract interface class SpeedLimitPrefetchProvider {
  Future<List<PrefetchedSpeedLimit>> prefetch({
    required List<SpeedLimitLocation> locations,
  });
}

class UnavailableSpeedLimitProvider implements SpeedLimitProvider {
  const UnavailableSpeedLimitProvider();

  @override
  Future<SpeedLimitLookupResult> lookup({
    required SpeedLimitLocation current,
    SpeedLimitLocation? previous,
  }) async =>
      const SpeedLimitLookupResult.unknown(SpeedLimitLookupOutcome.unavailable);

  @override
  void close() {}
}

class ValhallaSpeedLimitConfiguration {
  const ValhallaSpeedLimitConfiguration({
    required this.lookupUri,
    this.timeout = const Duration(seconds: 8),
  });

  /// `trace_attributes` on the Valhalla deployment in force: a build-time
  /// override, else what the relay advertised, else the public instance (#917).
  factory ValhallaSpeedLimitConfiguration.fromEnvironment() =>
      ValhallaSpeedLimitConfiguration.fromEndpoints(RoutingServices.current);

  factory ValhallaSpeedLimitConfiguration.fromEndpoints(
    RoutingServiceEndpoints endpoints,
  ) {
    final parsed = endpoints.valhallaTraceAttributesUrl;
    return ValhallaSpeedLimitConfiguration(
      lookupUri:
          parsed.scheme == 'https' &&
              parsed.host.isNotEmpty &&
              parsed.userInfo.isEmpty &&
              !parsed.hasQuery &&
              !parsed.hasFragment
          ? parsed
          : null,
    );
  }

  final Uri? lookupUri;
  final Duration timeout;

  /// The same service's `locate` endpoint.
  ///
  /// `trace_attributes` reports only the single edge it matched, so a rider
  /// standing in a car park is told about the aisle under their wheels and never
  /// about the road 15 metres away. `locate` takes one point and lists every
  /// nearby edge with its own distance, road class and posted limit, which is
  /// what the road-class preference in #145 needs. It is derived from the
  /// configured endpoint rather than separately configurable so a self-hosted
  /// deployment cannot end up with the two halves on different hosts.
  Uri? get candidateUri {
    final base = lookupUri;
    if (base == null || base.pathSegments.isEmpty) return null;
    return base.replace(
      pathSegments: [
        ...base.pathSegments.take(base.pathSegments.length - 1),
        'locate',
      ],
    );
  }
}

class ValhallaSpeedLimitProvider
    implements SpeedLimitProvider, SpeedLimitPrefetchProvider {
  ValhallaSpeedLimitProvider({
    required this.configuration,
    this.supportedCountryCodes,
    this.allowStatutoryDefaults = false,
    http.Client? client,
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _clock = clock ?? DateTime.now;

  static const sourceLabel = 'OpenStreetMap via Valhalla';
  static const _maximumResponseBytes = 256 * 1024;

  /// Below this the two fixes are jitter, not travel, so the pair carries no
  /// usable heading and the trace is sent as the current fix twice.
  static const _minimumTraceMeters = 4.0;

  /// Accuracy a fix must beat to be matched at all.
  ///
  /// A travelled trace is corroborated by two fixes and a heading that has to
  /// agree with the matched road, so it tolerates the looser bound. A stationary
  /// fix has neither and used to be held to 25 m, which refused most of the
  /// fixes a phone reports at a standstill between buildings - exactly where a
  /// ride starts (#145). The caution belongs in the snap test below, which is
  /// measured against the road actually found, rather than in a bound that stops
  /// the app from looking at all.
  static const _movingAccuracyCeilingMeters = 50.0;
  static const _stationaryAccuracyCeilingMeters = 40.0;

  /// How far the matched road may lie from a stationary fix.
  ///
  /// 25 m. A phone standing still beside buildings, in a car park or a lay-by is
  /// routinely displaced 10-25 m by multipath, and the rider is plainly on the
  /// road they are parked beside, so anything tighter reports nothing in the one
  /// place riders look first (#145). It is not widened past that because UK roads
  /// carrying different limits are rarely within 25 m of one another; the notable
  /// exception is a service road alongside a main road, which the road-class
  /// preference below is there to resolve rather than to guess at.
  static const _stationaryMatchCeilingMeters = 25.0;

  /// How far the matched road may lie from a fix the bike has travelled to.
  ///
  /// Looser than the stationary bound because a heading has to agree with the
  /// road before the limit is shown, but no longer tighter than it for a good
  /// fix: a moving rider was previously held to as little as 15 m.
  static const _movingMatchFloorMeters = 25.0;
  static const _movingMatchCeilingMeters = 40.0;

  /// Radius asked of the service, which must exceed the app's own tolerance or
  /// the road the rider is beside is never a candidate. Valhalla documents a
  /// 100 m maximum for `search_radius` and warns that performance falls off as
  /// it rises, so this stays only as wide as the 25/40 m tests need.
  static const _minimumSearchRadiusMeters = 40.0;
  static const _maximumSearchRadiusMeters = 80.0;

  /// Valhalla road classes, highest first, as documented for
  /// `search_filter.min_road_class`.
  static const _roadClassesHighestFirst = [
    'motorway',
    'trunk',
    'primary',
    'secondary',
    'tertiary',
    'unclassified',
    'residential',
    'service_other',
  ];

  /// Valhalla `use` values that are not a carriageway a posted limit belongs to.
  ///
  /// A car park aisle, a driveway or a footpath is where a ride starts, not what
  /// the rider is about to ride at a posted limit.
  static const _nonCarriagewayUses = {
    'parking_aisle',
    'driveway',
    'alley',
    'drive_through',
    'emergency_access',
    'cycleway',
    'footway',
    'steps',
    'path',
    'pedestrian',
    'bridleway',
    'track',
    'service_road',
    'rest_area',
    'service_area',
    'construction',
  };

  /// Most `locate` candidates worth reading before giving up on the list.
  static const _maximumCandidates = 64;

  /// What Valhalla's 0-15 road density can say about a built-up area.
  ///
  /// Above 8 is Valhalla's own definition of urban (`trace_attributes` accepts
  /// `edge.is_urban` but does not return it). At or below it is not evidence of
  /// open country: of 20 Spanish roads mapped at 50 km/h, 10 were at 8 or less,
  /// against 20 of 20 mapped at 90. Only one of those 50s was at 1 or less, so
  /// that is where a road is taken as rural and everything between is unknown
  /// (measured on the public instance, 28 December 2026).
  static const _urbanDensityAbove = 8;
  static const _ruralDensityAtMost = 1;

  final ValhallaSpeedLimitConfiguration configuration;

  /// Restricts answers to these ISO 3166-1 alpha-2 codes. Null supports every
  /// recognised country.
  final Set<String>? supportedCountryCodes;

  /// Whether a confirmed road with no mapped limit is answered with its
  /// national default, flagged [PostedSpeedLimit.isStatutoryDefault].
  ///
  /// Off by default: an untagged road is reported as untagged (#145, #772).
  /// Density is a proxy for a built-up area and not the sign at its edge, so a
  /// small village can still be answered with the rural default.
  final bool allowStatutoryDefaults;
  final http.Client _client;
  final bool _ownsClient;
  final DateTime Function() _clock;

  @override
  Future<SpeedLimitLookupResult> lookup({
    required SpeedLimitLocation current,
    SpeedLimitLocation? previous,
  }) async {
    final endpoint = configuration.lookupUri;
    if (endpoint == null) {
      return const SpeedLimitLookupResult.unknown(
        SpeedLimitLookupOutcome.unavailable,
      );
    }
    // A pair this close together is noise. Discarding the earlier fix resolves the
    // road the rider is on now without pretending to know which way they point.
    final travelled = previous == null
        ? 0.0
        : _distanceMeters(previous.point, current.point);
    final origin = travelled >= _minimumTraceMeters ? previous : null;
    if (!_isOnEarth(current.point) ||
        (origin != null && !_isOnEarth(origin.point))) {
      return const SpeedLimitLookupResult.unknown(
        SpeedLimitLookupOutcome.unsupportedRegion,
      );
    }
    final accuracy = current.accuracyMeters;
    final accuracyCeiling = origin == null
        ? _stationaryAccuracyCeilingMeters
        : _movingAccuracyCeilingMeters;
    if (accuracy != null &&
        (!accuracy.isFinite || accuracy < 0 || accuracy > accuracyCeiling)) {
      return const SpeedLimitLookupResult.unknown(
        SpeedLimitLookupOutcome.poorAccuracy,
      );
    }

    // A stationary rider is the reported case (#145), and it is the case a single
    // map-matched edge cannot answer: the nearest edge to a bike at a ride start
    // is the car park aisle it is parked on, and nothing in the match says what
    // else is within reach. `locate` lists every nearby road, so the preference
    // and the ambiguity test below have something to work with. Once the bike is
    // moving, the travelled pair and its heading are the better evidence and the
    // map match is used as before.
    if (origin == null) {
      return _resolveStationary(current);
    }
    return (await _traceAttributes(
      origin: origin,
      current: current,
      accuracy: accuracy,
    )).result;
  }

  @override
  Future<List<PrefetchedSpeedLimit>> prefetch({
    required List<SpeedLimitLocation> locations,
  }) async {
    if (locations.length < 2 ||
        locations.any((location) => !_isOnEarth(location.point))) {
      return const [];
    }
    final decoded = await _requestTrace(locations);
    if (decoded is! Map ||
        decoded['edges'] is! List ||
        decoded['admins'] is! List ||
        decoded['matched_points'] is! List ||
        decoded['units'] != 'kilometers') {
      return const [];
    }
    final edges = decoded['edges'] as List;
    final admins = decoded['admins'] as List;
    final matches = decoded['matched_points'] as List;
    final shape = _matchedTraceShape(decoded['shape']);
    final prefetched = <PrefetchedSpeedLimit>[];
    for (
      var index = 0;
      index < math.min(locations.length, matches.length);
      index += 1
    ) {
      final match = matches[index];
      if (match is! Map ||
          match['type'] != 'matched' ||
          match['edge_index'] is! num ||
          match['distance_from_trace_point'] is! num) {
        continue;
      }
      final edgeIndex = (match['edge_index'] as num).toInt();
      final distance = (match['distance_from_trace_point'] as num).toDouble();
      if (edgeIndex < 0 ||
          edgeIndex >= edges.length ||
          edges[edgeIndex] is! Map ||
          !distance.isFinite ||
          distance < 0 ||
          distance > _movingMatchCeilingMeters) {
        continue;
      }
      final edge = edges[edgeIndex] as Map;
      final endNode = edge['end_node'];
      final adminIndex = endNode is Map ? endNode['admin_index'] : null;
      if (adminIndex is! num ||
          adminIndex.toInt() < 0 ||
          adminIndex.toInt() >= admins.length ||
          admins[adminIndex.toInt()] is! Map) {
        continue;
      }
      final rule = _supportedRule(
        (admins[adminIndex.toInt()] as Map)['country_code'],
      );
      if (rule == null) continue;
      final edgeHeading = _matchedEdgeHeading(
        edge,
        shape,
        locations[index].point,
      );
      final expectedHeading = locations[index].headingDegrees;
      if (expectedHeading != null &&
          (edgeHeading is! num ||
              !edgeHeading.toDouble().isFinite ||
              _headingDifference(expectedHeading, edgeHeading.toDouble()) >
                  50)) {
        continue;
      }
      final roadId = _roadId(edge['way_id'], edgeHeading);
      if (roadId == null) continue;
      final mapped =
          _mappedSpeedLimit(edge['speed_limit']) ??
          _statutoryDefault(edge, rule);
      final names = edge['names'];
      final posted = mapped?.toPosted(
        rule: rule,
        roadName: names is List ? _firstRoadName(names) : null,
        roadId: roadId,
        checkedAt: _clock().toUtc(),
        matchDistanceMeters: distance,
      );
      final result = posted == null
          ? const SpeedLimitLookupResult.unknown(
              SpeedLimitLookupOutcome.noTaggedLimit,
            )
          : SpeedLimitLookupResult.known(posted);
      prefetched.add(
        PrefetchedSpeedLimit(
          roadId: roadId,
          anchor: locations[index].point,
          headingDegrees: edgeHeading is num
              ? edgeHeading.toDouble()
              : expectedHeading,
          result: result,
        ),
      );
    }
    return List.unmodifiable(prefetched);
  }

  /// Resolves the road under a bike that has not moved.
  ///
  /// `locate` chooses the road; `trace_attributes` is then asked to confirm the
  /// country, and only when a number is actually about to be shown. That ordering
  /// keeps #84's administrative-region requirement without spending a request
  /// on a position that has nothing to display anyway, and it keeps the retry a
  /// stationary rider sits through down to one request.
  Future<SpeedLimitLookupResult> _resolveStationary(
    SpeedLimitLocation current,
  ) async {
    final chosen = await _preferredNeighbour(current);
    if (chosen == null) {
      return const SpeedLimitLookupResult.unknown(
        SpeedLimitLookupOutcome.unavailable,
      );
    }
    final correlatedPoint = chosen.correlatedPoint;
    if (correlatedPoint == null) return chosen.result;
    // Confirmed at the chosen road's own snapped position rather than at the fix,
    // so the country that comes back belongs to the road about to be displayed
    // and not to whichever edge a map match happened to prefer.
    final confirmation = await _traceAttributes(
      origin: null,
      current: SpeedLimitLocation(
        point: correlatedPoint,
        recordedAt: current.recordedAt,
        accuracyMeters: current.accuracyMeters,
      ),
      accuracy: current.accuracyMeters,
    );
    final rule = confirmation.rule;
    if (rule == null) return confirmation.result;
    if (chosen.limit == null) {
      // The road is untagged, so the only number it may show is its own default.
      // A tagged limit here belongs to some other road the trace matched.
      return confirmation.result.limit?.isStatutoryDefault ?? false
          ? confirmation.result
          : chosen.result;
    }
    final posted = chosen.toPosted(rule: rule, checkedAt: _clock().toUtc());
    return posted == null
        ? const SpeedLimitLookupResult.unknown(
            SpeedLimitLookupOutcome.noTaggedLimit,
          )
        : SpeedLimitLookupResult.known(posted);
  }

  Future<_TraceOutcome> _traceAttributes({
    required SpeedLimitLocation? origin,
    required SpeedLimitLocation current,
    required double? accuracy,
  }) async {
    final decoded = await _requestTrace([
      origin ?? current,
      current,
    ], accuracy: accuracy);
    if (decoded == null) {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.unavailable);
    }
    return _parse(decoded, origin: origin, current: current);
  }

  Future<Object?> _requestTrace(
    List<SpeedLimitLocation> locations, {
    double? accuracy,
  }) async {
    final endpoint = configuration.lookupUri;
    if (endpoint == null || locations.length < 2) return null;
    final effectiveAccuracy =
        accuracy ??
        locations
            .map((location) => location.accuracyMeters)
            .whereType<double>()
            .where((value) => value.isFinite && value >= 0)
            .fold<double>(15, math.max);
    final searchRadius = (effectiveAccuracy * 2).clamp(
      _minimumSearchRadiusMeters,
      _maximumSearchRadiusMeters,
    );
    try {
      final response = await _client
          .post(
            endpoint,
            headers: _headers,
            body: jsonEncode({
              // Valhalla needs at least two shape points. A stationary lookup
              // deliberately supplies the same fix twice; a prefetch supplies
              // sampled points along the remaining route or current heading.
              'shape': [
                for (final location in locations)
                  {
                    'lat': location.point.latitude,
                    'lon': location.point.longitude,
                  },
              ],
              'costing': 'motorcycle',
              'shape_match': 'map_snap',
              'trace_options': {
                'gps_accuracy': effectiveAccuracy.clamp(5, 50),
                'search_radius': searchRadius,
              },
              'filters': {
                'action': 'include',
                'attributes': [
                  'edge.names',
                  'edge.way_id',
                  'edge.speed_limit',
                  'edge.begin_heading',
                  'edge.end_heading',
                  'edge.begin_shape_index',
                  'edge.end_shape_index',
                  if (allowStatutoryDefaults) ...[
                    'edge.road_class',
                    'edge.use',
                    'edge.density',
                  ],
                  'shape',
                  'node.admin_index',
                  'admin.country_code',
                  'matched.edge_index',
                  'matched.distance_from_trace_point',
                  'matched.type',
                ],
              },
            }),
          )
          .timeout(configuration.timeout);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          response.bodyBytes.length > _maximumResponseBytes) {
        return null;
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on Object {
      return null;
    }
  }

  static const _headers = {
    'accept': 'application/json',
    'content-type': 'application/json',
    'user-agent': 'TailEndCharlie/0.1 speed-limit-display',
    'x-client-id': routingClientId,
  };

  /// Asks `locate` for every road near a stationary fix and picks the one the
  /// rider is most likely about to ride, or reports the ambiguity honestly.
  ///
  /// Returns null only when the service could not be read at all, which is the
  /// one case the caller reports as unavailable rather than as an answer.
  Future<_NeighbourChoice?> _preferredNeighbour(
    SpeedLimitLocation current,
  ) async {
    final endpoint = configuration.candidateUri;
    if (endpoint == null) return null;
    final List<_RoadCandidate> candidates;
    try {
      final response = await _client
          .post(
            endpoint,
            headers: _headers,
            body: jsonEncode({
              'locations': [
                {
                  'lat': current.point.latitude,
                  'lon': current.point.longitude,
                  // Valhalla documents that it returns the closest candidate
                  // anyway when nothing falls inside the radius, so the app's own
                  // tolerance is still applied to each distance below.
                  'radius': _stationaryMatchCeilingMeters + 5,
                },
              ],
              'costing': 'motorcycle',
              'verbose': true,
              // `locate` does not echo its units, so they are stated. A limit
              // wrongly read as mph would fail the UK-value test rather than
              // reach the sign.
              'directions_options': {'units': 'kilometers'},
            }),
          )
          .timeout(configuration.timeout);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          response.bodyBytes.length > _maximumResponseBytes) {
        return null;
      }
      candidates = _parseCandidates(
        jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on Object {
      return null;
    }

    final withinTolerance = candidates
        .where(
          (candidate) =>
              candidate.distanceMeters <= _stationaryMatchCeilingMeters,
        )
        .toList();
    if (withinTolerance.isEmpty) {
      // Nothing is close enough to be the road the rider is on. Not a dead end:
      // the controller retries where it stands and on movement.
      return _NeighbourChoice.unknown(SpeedLimitLookupOutcome.poorMatch);
    }
    final posted = withinTolerance
        .where((candidate) => candidate.limit != null)
        .toList();
    if (posted.isEmpty) {
      // Roads are here, none of them carries a mapped limit. Settled until the
      // bike moves, rather than retried on the spot.
      final untagged = allowStatutoryDefaults
          ? _likeliestCarriageway(withinTolerance)
          : null;
      if (untagged != null) {
        return _NeighbourChoice.untagged(
          correlatedPoint: untagged.correlatedPoint,
        );
      }
      return _NeighbourChoice.unknown(SpeedLimitLookupOutcome.noTaggedLimit);
    }

    // Judgement, not a fact (#145): a rider setting off is on the road, not on
    // the alley beside it, so a carriageway outranks a service way even when the
    // service way is the nearer of the two. Where carriageways themselves
    // disagree the higher road class is preferred on the same reasoning - the main
    // road rather than the side street touching it - and if that still leaves two
    // answers the ambiguity is reported instead of one of them being chosen.
    final carriageways = posted
        .where((candidate) => !candidate.isServiceWay)
        .toList();
    final pool = carriageways.isEmpty ? posted : carriageways;
    final topRank = pool
        .map((candidate) => candidate.classRank)
        .reduce(math.min);
    final best = pool
        .where((candidate) => candidate.classRank == topRank)
        .toList();
    final limits = best.map((candidate) => candidate.limit).toSet();
    if (limits.length != 1) {
      return _NeighbourChoice.unknown(SpeedLimitLookupOutcome.poorMatch);
    }
    final nearest = best.reduce(
      (a, b) => a.distanceMeters <= b.distanceMeters ? a : b,
    );
    final selected = limits.single!;
    return _NeighbourChoice.resolved(
      correlatedPoint: nearest.correlatedPoint,
      limit: selected,
      roadName: best
          .map((candidate) => candidate.roadName)
          .whereType<String>()
          .firstOrNull,
      roadId: nearest.roadId,
      matchDistanceMeters: nearest.distanceMeters,
    );
  }

  /// The nearest road of the highest class within reach, or null when only
  /// service ways are.
  static _RoadCandidate? _likeliestCarriageway(
    List<_RoadCandidate> candidates,
  ) {
    _RoadCandidate? best;
    for (final candidate in candidates) {
      if (candidate.isServiceWay) continue;
      if (best == null ||
          candidate.classRank < best.classRank ||
          (candidate.classRank == best.classRank &&
              candidate.distanceMeters < best.distanceMeters)) {
        best = candidate;
      }
    }
    return best;
  }

  SpeedLimitJurisdictionRule? _supportedRule(Object? countryCode) {
    if (countryCode is! String) return null;
    final rule = SpeedLimitJurisdictionRule.forCountry(countryCode);
    final allowed = supportedCountryCodes;
    return rule == null ||
            (allowed != null && !allowed.contains(rule.countryCode))
        ? null
        : rule;
  }

  /// The national default for a traced [edge] with no mapped limit.
  ///
  /// Only an ordinary carriageway qualifies: slip roads and turning lanes share
  /// the class of the road they serve but not its limit. A limit that is present
  /// and unreadable is not an untagged road. Where its density does not settle
  /// whether the road is built up, a default is given only if it is the same
  /// either way.
  _MappedSpeedLimit? _statutoryDefault(
    Map edge,
    SpeedLimitJurisdictionRule rule,
  ) {
    final speedLimit = edge['speed_limit'];
    final roadClass = edge['road_class'];
    if (!allowStatutoryDefaults ||
        (speedLimit != null && speedLimit != 0) ||
        roadClass is! String ||
        edge['use'] != 'road') {
      return null;
    }
    StatutorySpeedLimit? limit({required bool isUrban}) =>
        statutoryMotorcycleSpeedLimit(
          countryCode: rule.countryCode,
          roadClass: roadClass,
          isUrban: isUrban,
        );
    final density = edge['density'];
    final StatutorySpeedLimit? found;
    if (density is num && density > _urbanDensityAbove) {
      found = limit(isUrban: true);
    } else if (density is num && density <= _ruralDensityAtMost) {
      found = limit(isUrban: false);
    } else {
      final rural = limit(isUrban: false);
      found =
          rural?.kilometresPerHour == limit(isUrban: true)?.kilometresPerHour
          ? rural
          : null;
    }
    return found == null
        ? null
        : _MappedSpeedLimit.statutory(found.kilometresPerHour, found.basis);
  }

  List<_RoadCandidate> _parseCandidates(Object? decoded) {
    if (decoded is! List || decoded.isEmpty) return const [];
    final first = decoded.first;
    if (first is! Map || first['edges'] is! List) return const [];
    final candidates = <_RoadCandidate>[];
    for (final entry in (first['edges'] as List).take(_maximumCandidates)) {
      if (entry is! Map) continue;
      final distance = entry['distance'];
      if (distance is! num ||
          !distance.toDouble().isFinite ||
          distance.toDouble() < 0) {
        continue;
      }
      final info = entry['edge_info'];
      final edge = entry['edge'];
      final classification = edge is Map ? edge['classification'] : null;
      final latitude = entry['correlated_lat'];
      final longitude = entry['correlated_lon'];
      if (info is! Map ||
          classification is! Map ||
          latitude is! num ||
          longitude is! num ||
          !latitude.toDouble().isFinite ||
          !longitude.toDouble().isFinite) {
        continue;
      }
      final roadClass = classification['classification'];
      final use = classification['use'];
      final names = info['names'];
      candidates.add(
        _RoadCandidate(
          distanceMeters: distance.toDouble(),
          correlatedPoint: GeoPoint(
            latitude: latitude.toDouble(),
            longitude: longitude.toDouble(),
          ),
          classRank: _roadClassesHighestFirst.indexOf(
            roadClass is String ? roadClass : '',
          ),
          isServiceWay:
              roadClass == 'service_other' ||
              (use is String && _nonCarriagewayUses.contains(use)),
          limit: _mappedSpeedLimit(info['speed_limit']),
          roadName: names is List ? _firstRoadName(names) : null,
          roadId: _roadId(info['way_id'], entry['heading']),
        ),
      );
    }
    // An unrecognised road class must not outrank a known one.
    return candidates
        .where((candidate) => candidate.classRank >= 0)
        .toList(growable: false);
  }

  _TraceOutcome _parse(
    Object? decoded, {
    required SpeedLimitLocation? origin,
    required SpeedLimitLocation current,
  }) {
    if (decoded is! Map ||
        decoded['edges'] is! List ||
        decoded['admins'] is! List ||
        decoded['matched_points'] is! List ||
        decoded['units'] != 'kilometers') {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.unavailable);
    }
    final edges = decoded['edges'] as List;
    final admins = decoded['admins'] as List;
    final matches = decoded['matched_points'] as List;
    if (edges.isEmpty || matches.isEmpty || matches.last is! Map) {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.poorMatch);
    }
    final match = matches.last as Map;
    final edgeIndex = match['edge_index'];
    final matchDistance = match['distance_from_trace_point'];
    if (match['type'] != 'matched' ||
        edgeIndex is! num ||
        matchDistance is! num ||
        edgeIndex.toInt() < 0 ||
        edgeIndex.toInt() >= edges.length ||
        edges[edgeIndex.toInt()] is! Map) {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.poorMatch);
    }
    final suppliedHeading = current.headingDegrees;
    // Heading is what separates the two carriageways of a dual carriageway, and
    // it exists only once the bike has actually travelled. A stationary GPS
    // course is noise - the same reason `NavigationHeadingSmoother` refuses it
    // below 1.5 m/s - so a lookup with no travelled origin has no heading at
    // all, whatever the platform reports, and earns its confidence from the
    // tighter match bound below instead.
    final travelHeading = origin == null
        ? null
        : suppliedHeading != null && suppliedHeading.isFinite
        ? suppliedHeading
        : _bearingDegrees(origin.point, current.point);
    // A stationary snap has no heading to corroborate it, so the distance is the
    // whole confidence test and it is stated outright rather than scaled down to
    // single figures by a good accuracy reading: see
    // [_stationaryMatchCeilingMeters] for why 25 m. A travelled trace is also
    // held to at least that, having previously been stricter than a standstill.
    final maximumMatchDistance = travelHeading == null
        ? _stationaryMatchCeilingMeters
        : math.min(
            _movingMatchCeilingMeters,
            math.max(
              _movingMatchFloorMeters,
              (current.accuracyMeters ?? 15) * 1.5,
            ),
          );
    if (!matchDistance.toDouble().isFinite ||
        matchDistance.toDouble() < 0 ||
        matchDistance.toDouble() > maximumMatchDistance) {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.poorMatch);
    }
    final edge = edges[edgeIndex.toInt()] as Map;
    final endNode = edge['end_node'];
    final adminIndex = endNode is Map ? endNode['admin_index'] : null;
    if (adminIndex is! num ||
        adminIndex.toInt() < 0 ||
        adminIndex.toInt() >= admins.length ||
        admins[adminIndex.toInt()] is! Map) {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.unavailable);
    }
    final admin = admins[adminIndex.toInt()] as Map;
    final rule = _supportedRule(admin['country_code']);
    if (rule == null) {
      return _TraceOutcome.unknown(SpeedLimitLookupOutcome.unsupportedRegion);
    }
    // Valhalla documents `speed_limit` as "the posted speed limit, if available"
    // and as the attribute a navigation application should display; it is set
    // only from an OpenStreetMap `maxspeed` tag, so an untagged road simply omits
    // it and stays unknown. `speed_type` is a different thing - it says whether
    // the edge's *base routing speed* came from a tag or from the road class -
    // and gating on it was rejecting every genuine posted limit on the live
    // service, which reports `classified` alongside a perfectly good
    // `speed_limit` (#145).
    final mappedLimit =
        _mappedSpeedLimit(edge['speed_limit']) ?? _statutoryDefault(edge, rule);
    if (mappedLimit == null) {
      return _TraceOutcome.unknown(
        SpeedLimitLookupOutcome.noTaggedLimit,
        rule: rule,
      );
    }
    if (travelHeading != null) {
      final edgeHeading = edge['end_heading'] ?? edge['begin_heading'];
      if (edgeHeading is! num ||
          !edgeHeading.toDouble().isFinite ||
          _headingDifference(travelHeading, edgeHeading.toDouble()) > 50) {
        return _TraceOutcome.unknown(SpeedLimitLookupOutcome.poorMatch);
      }
    }
    final names = edge['names'];
    final posted = mappedLimit.toPosted(
      rule: rule,
      roadName: names is List ? _firstRoadName(names) : null,
      roadId: _roadId(
        edge['way_id'],
        edge['end_heading'] ?? edge['begin_heading'],
      ),
      checkedAt: _clock().toUtc(),
      matchDistanceMeters: matchDistance.toDouble(),
    );
    if (posted == null) {
      return _TraceOutcome.unknown(
        SpeedLimitLookupOutcome.noTaggedLimit,
        rule: rule,
      );
    }
    return _TraceOutcome(SpeedLimitLookupResult.known(posted), rule: rule);
  }

  @override
  void close() {
    if (_ownsClient) _client.close();
  }
}

/// What a `trace_attributes` response established about the road under the fix.
///
/// Carries one thing beyond the answer itself: the rule of the supported country
/// the service confirmed the position is in, or null when it did not. That is
/// what the stationary path asks a trace for, because `locate` reports no country
/// of its own.
class _TraceOutcome {
  const _TraceOutcome(this.result, {this.rule});

  _TraceOutcome.unknown(SpeedLimitLookupOutcome outcome, {this.rule})
    : result = SpeedLimitLookupResult.unknown(outcome);

  final SpeedLimitLookupResult result;
  final SpeedLimitJurisdictionRule? rule;
}

/// One road near a fix, as reported by `locate`.
class _RoadCandidate {
  const _RoadCandidate({
    required this.distanceMeters,
    required this.correlatedPoint,
    required this.classRank,
    required this.isServiceWay,
    required this.limit,
    required this.roadName,
    required this.roadId,
  });

  final double distanceMeters;

  /// Where on this road the fix snaps to, which is the position the country
  /// confirmation is asked about.
  final GeoPoint correlatedPoint;

  /// Index into the documented highest-to-lowest road class list, so a smaller
  /// rank is a bigger road.
  final int classRank;
  final bool isServiceWay;
  final _MappedSpeedLimit? limit;
  final String? roadName;
  final String? roadId;
}

/// The road chosen from a `locate` list, or the reason none was.
class _NeighbourChoice {
  const _NeighbourChoice.resolved({
    required GeoPoint this.correlatedPoint,
    required _MappedSpeedLimit this.limit,
    required this.matchDistanceMeters,
    this.roadName,
    this.roadId,
  }) : outcome = SpeedLimitLookupOutcome.known;

  /// A road was chosen and carries no limit, so only a trace of it can say
  /// whether its class and country give it a statutory one.
  const _NeighbourChoice.untagged({required GeoPoint this.correlatedPoint})
    : outcome = SpeedLimitLookupOutcome.noTaggedLimit,
      limit = null,
      matchDistanceMeters = null,
      roadName = null,
      roadId = null;

  const _NeighbourChoice.unknown(this.outcome)
    : correlatedPoint = null,
      limit = null,
      matchDistanceMeters = null,
      roadName = null,
      roadId = null;

  /// Where on the chosen road the fix snaps to, and so the position whose country
  /// is confirmed before a number is displayed.
  final GeoPoint? correlatedPoint;

  /// The limit found, or null when [outcome] explains why there is none.
  final _MappedSpeedLimit? limit;
  final double? matchDistanceMeters;
  final String? roadName;
  final String? roadId;
  final SpeedLimitLookupOutcome outcome;

  PostedSpeedLimit? toPosted({
    required SpeedLimitJurisdictionRule rule,
    required DateTime checkedAt,
  }) => limit?.toPosted(
    rule: rule,
    checkedAt: checkedAt,
    matchDistanceMeters: matchDistanceMeters!,
    roadName: roadName,
    roadId: roadId,
  );

  /// Only meaningful when [limit] is null.
  SpeedLimitLookupResult get result => SpeedLimitLookupResult.unknown(outcome);
}

class _MappedSpeedLimit {
  const _MappedSpeedLimit.numeric(this.kilometresPerHour)
    : unlimited = false,
      statutoryBasis = null;

  const _MappedSpeedLimit.statutory(
    int this.kilometresPerHour,
    String this.statutoryBasis,
  ) : unlimited = false;

  const _MappedSpeedLimit.unlimited()
    : kilometresPerHour = null,
      statutoryBasis = null,
      unlimited = true;

  final int? kilometresPerHour;
  final bool unlimited;

  /// Set only when the road has no mapped limit and this is its default.
  final String? statutoryBasis;

  PostedSpeedLimit? toPosted({
    required SpeedLimitJurisdictionRule rule,
    required DateTime checkedAt,
    required double matchDistanceMeters,
    String? roadName,
    String? roadId,
  }) {
    if (unlimited) {
      if (!rule.allowsUnlimited) return null;
      return PostedSpeedLimit.unlimited(
        source: ValhallaSpeedLimitProvider.sourceLabel,
        checkedAt: checkedAt,
        matchDistanceMeters: matchDistanceMeters,
        roadName: roadName,
        roadId: roadId,
        countryCode: rule.countryCode,
        signStyle: rule.signStyle,
      );
    }
    final signValue = rule.signValueFor(kilometresPerHour!);
    if (signValue == null) return null;
    if (rule.usesMilesPerHour) {
      return PostedSpeedLimit(
        milesPerHour: signValue,
        source: ValhallaSpeedLimitProvider.sourceLabel,
        checkedAt: checkedAt,
        matchDistanceMeters: matchDistanceMeters,
        roadName: roadName,
        roadId: roadId,
        countryCode: rule.countryCode,
        isStatutoryDefault: statutoryBasis != null,
        statutoryBasis: statutoryBasis,
        signStyle: rule.signStyle,
      );
    }
    return PostedSpeedLimit.kilometresPerHour(
      kilometresPerHour: signValue,
      source: ValhallaSpeedLimitProvider.sourceLabel,
      checkedAt: checkedAt,
      matchDistanceMeters: matchDistanceMeters,
      roadName: roadName,
      roadId: roadId,
      countryCode: rule.countryCode,
      isStatutoryDefault: statutoryBasis != null,
      statutoryBasis: statutoryBasis,
      signStyle: rule.signStyle,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _MappedSpeedLimit &&
      other.kilometresPerHour == kilometresPerHour &&
      other.statutoryBasis == statutoryBasis &&
      other.unlimited == unlimited;

  @override
  int get hashCode => Object.hash(kilometresPerHour, statutoryBasis, unlimited);
}

/// The heading at the sampled position, not at a bend farther along the edge.
/// A look-ahead trace can contain a long curved edge: comparing every sample
/// with its final heading rejected valid posted limits on the approach (#772).
num? _matchedEdgeHeading(Map edge, List<GeoPoint> shape, GeoPoint point) {
  final begin = edge['begin_shape_index'];
  final end = edge['end_shape_index'];
  double? heading;
  var nearest = double.infinity;
  if (begin is int &&
      end is int &&
      begin >= 0 &&
      end > begin &&
      end < shape.length) {
    final scale = math.cos(point.latitude * math.pi / 180);
    for (var index = begin; index < end; index++) {
      final a = shape[index], b = shape[index + 1];
      final ax = (a.longitude - point.longitude) * scale;
      final ay = a.latitude - point.latitude;
      final dx = (b.longitude - a.longitude) * scale;
      final dy = b.latitude - a.latitude;
      final length = dx * dx + dy * dy;
      if (length < 1e-14) continue;
      final fraction = (-(ax * dx + ay * dy) / length).clamp(0.0, 1.0);
      final x = ax + fraction * dx, y = ay + fraction * dy;
      final distance = x * x + y * y;
      if (distance < nearest) {
        nearest = distance;
        heading = _bearingDegrees(a, b);
      }
    }
  }
  if (heading != null) return heading;
  final fallback = edge['end_heading'] ?? edge['begin_heading'];
  return fallback is num ? fallback : null;
}

List<GeoPoint> _matchedTraceShape(Object? encoded) {
  try {
    final points = ValhallaMotorcycleRoutingService.decodeValhallaShape(
      encoded,
    );
    return points.every(
          (p) => p.latitude.abs() <= 90 && p.longitude.abs() <= 180,
        )
        ? points
        : const [];
  } on FormatException {
    return const [];
  }
}

/// Parses Valhalla's posted-limit field without confusing two different absences.
///
/// The live service serialises OSM `maxspeed=none` as the string `unlimited`.
/// An untagged road omits `speed_limit` altogether. Only the former earns the
/// infinity sign; null remains the honest unknown-road dash (#164).
_MappedSpeedLimit? _mappedSpeedLimit(Object? speedLimit) {
  if (speedLimit == 'unlimited') {
    return const _MappedSpeedLimit.unlimited();
  }
  if (speedLimit is! num ||
      !speedLimit.toDouble().isFinite ||
      speedLimit <= 0 ||
      speedLimit > 300) {
    return null;
  }
  return _MappedSpeedLimit.numeric(speedLimit.round());
}

String? _roadId(Object? wayId, Object? heading) {
  if (wayId is! num || wayId < 0) return null;
  // Directional limits share an OSM way id. Four heading quadrants keep the
  // cache road-based while preventing a value from the opposite carriageway
  // direction being reused.
  final direction = heading is num && heading.toDouble().isFinite
      ? ((heading.toDouble() % 360 + 360) % 360 / 90).round() % 4
      : 0;
  return '${wayId.toInt()}:$direction';
}

String? _firstRoadName(List names) => names
    .whereType<String>()
    .map((value) => value.trim())
    .where((value) => value.isNotEmpty && value.length <= 100)
    .firstOrNull;

/// Which country a position is in is the road's to say, not a bounding box's.
bool _isOnEarth(GeoPoint point) =>
    point.latitude.isFinite &&
    point.longitude.isFinite &&
    point.latitude.abs() <= 90 &&
    point.longitude.abs() <= 180;

double _distanceMeters(GeoPoint first, GeoPoint second) {
  const earthRadius = 6371000.0;
  final firstLat = first.latitude * math.pi / 180;
  final secondLat = second.latitude * math.pi / 180;
  final deltaLat = (second.latitude - first.latitude) * math.pi / 180;
  final deltaLon = (second.longitude - first.longitude) * math.pi / 180;
  final a =
      math.sin(deltaLat / 2) * math.sin(deltaLat / 2) +
      math.cos(firstLat) *
          math.cos(secondLat) *
          math.sin(deltaLon / 2) *
          math.sin(deltaLon / 2);
  return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _bearingDegrees(GeoPoint first, GeoPoint second) {
  final firstLat = first.latitude * math.pi / 180;
  final secondLat = second.latitude * math.pi / 180;
  final deltaLon = (second.longitude - first.longitude) * math.pi / 180;
  final y = math.sin(deltaLon) * math.cos(secondLat);
  final x =
      math.cos(firstLat) * math.sin(secondLat) -
      math.sin(firstLat) * math.cos(secondLat) * math.cos(deltaLon);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

double _headingDifference(double first, double second) {
  final difference = (first - second).abs() % 360;
  return math.min(difference, 360 - difference);
}
