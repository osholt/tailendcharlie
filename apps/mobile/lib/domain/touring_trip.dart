import 'dart:convert';

import 'imported_route.dart';

/// A single day leg inside a multi-day [TouringTrip].
///
/// Each day references a route in the local Ride Library via [routeId] and may
/// also carry an [embeddedRoute] snapshot so a trip can be shared in a single
/// self-contained bundle without requiring separate GPX transfers.
class TouringTripDay {
  const TouringTripDay({
    required this.dayNumber,
    required this.title,
    this.routeId,
    this.embeddedRoute,
    this.startName,
    this.endName,
    this.distanceMeters = 0,
    this.estimatedDuration = Duration.zero,
    this.overnightStopName,
    this.overnightPoint,
    this.offlineMapReady = false,
  }) : assert(dayNumber >= 1, 'dayNumber must be 1-indexed');

  /// 1-indexed day number within the trip (Day 1, Day 2, ...).
  final int dayNumber;
  final String title;

  /// Identifier of the route in the local Ride Library, if linked.
  final String? routeId;

  /// Optional embedded route snapshot included when exporting/sharing a trip.
  final ImportedRoute? embeddedRoute;
  final String? startName;
  final String? endName;
  final double distanceMeters;
  final Duration estimatedDuration;
  final String? overnightStopName;
  final GeoPoint? overnightPoint;
  final bool offlineMapReady;

  /// Returns all corridor points for this day leg suitable for offline tile
  /// pre-download, using [embeddedRoute] or [fallbackRoute] and appending
  /// [overnightPoint] when present.
  List<GeoPoint> corridorPoints({ImportedRoute? fallbackRoute}) {
    final route = embeddedRoute ?? fallbackRoute;
    final points = <GeoPoint>[];
    if (route != null) {
      for (final path in route.paths) {
        points.addAll(path.points);
      }
      if (points.isEmpty) {
        for (final waypoint in route.waypoints) {
          points.add(waypoint.point);
        }
      }
    }
    final overnight = overnightPoint;
    if (overnight != null &&
        (points.isEmpty || !_samePoint(points.last, overnight))) {
      points.add(overnight);
    }
    return List.unmodifiable(points);
  }

  TouringTripDay copyWith({
    int? dayNumber,
    String? title,
    String? routeId,
    bool clearRouteId = false,
    ImportedRoute? embeddedRoute,
    bool clearEmbeddedRoute = false,
    String? startName,
    bool clearStartName = false,
    String? endName,
    bool clearEndName = false,
    double? distanceMeters,
    Duration? estimatedDuration,
    String? overnightStopName,
    bool clearOvernightStopName = false,
    GeoPoint? overnightPoint,
    bool clearOvernightPoint = false,
    bool? offlineMapReady,
  }) => TouringTripDay(
    dayNumber: dayNumber ?? this.dayNumber,
    title: title ?? this.title,
    routeId: clearRouteId ? null : routeId ?? this.routeId,
    embeddedRoute: clearEmbeddedRoute
        ? null
        : embeddedRoute ?? this.embeddedRoute,
    startName: clearStartName ? null : startName ?? this.startName,
    endName: clearEndName ? null : endName ?? this.endName,
    distanceMeters: distanceMeters ?? this.distanceMeters,
    estimatedDuration: estimatedDuration ?? this.estimatedDuration,
    overnightStopName: clearOvernightStopName
        ? null
        : overnightStopName ?? this.overnightStopName,
    overnightPoint: clearOvernightPoint
        ? null
        : overnightPoint ?? this.overnightPoint,
    offlineMapReady: offlineMapReady ?? this.offlineMapReady,
  );

  Map<String, Object?> toJson() => {
    'dayNumber': dayNumber,
    'title': title,
    if (routeId != null) 'routeId': routeId,
    if (embeddedRoute != null) 'embeddedRoute': embeddedRoute!.toJson(),
    if (startName != null) 'startName': startName,
    if (endName != null) 'endName': endName,
    'distanceMeters': distanceMeters,
    'estimatedDurationSeconds': estimatedDuration.inSeconds,
    if (overnightStopName != null) 'overnightStopName': overnightStopName,
    if (overnightPoint != null) 'overnightPoint': overnightPoint!.toJson(),
    'offlineMapReady': offlineMapReady,
  };

  factory TouringTripDay.fromJson(Map<String, Object?> json) {
    final rawDayNumber = json['dayNumber'];
    if (rawDayNumber is! num || rawDayNumber.toInt() < 1) {
      throw const FormatException('Touring trip dayNumber must be >= 1.');
    }
    final title = _requiredString(json, 'title');
    final distance = (json['distanceMeters'] as num?)?.toDouble() ?? 0.0;
    if (!distance.isFinite || distance < 0) {
      throw const FormatException('Touring trip distanceMeters is invalid.');
    }
    final durationSeconds =
        (json['estimatedDurationSeconds'] as num?)?.toInt() ?? 0;
    if (durationSeconds < 0) {
      throw const FormatException(
        'Touring trip estimatedDurationSeconds is invalid.',
      );
    }

    ImportedRoute? embedded;
    final rawEmbedded = json['embeddedRoute'];
    if (rawEmbedded is Map) {
      embedded = ImportedRoute.fromJson(Map<String, Object?>.from(rawEmbedded));
    }

    GeoPoint? overnight;
    final rawOvernight = json['overnightPoint'];
    if (rawOvernight is Map) {
      overnight = GeoPoint.fromJson(Map<String, Object?>.from(rawOvernight));
    }

    return TouringTripDay(
      dayNumber: rawDayNumber.toInt(),
      title: title,
      routeId: _optionalString(json['routeId']),
      embeddedRoute: embedded,
      startName: _optionalString(json['startName']),
      endName: _optionalString(json['endName']),
      distanceMeters: distance,
      estimatedDuration: Duration(seconds: durationSeconds),
      overnightStopName: _optionalString(json['overnightStopName']),
      overnightPoint: overnight,
      offlineMapReady: json['offlineMapReady'] == true,
    );
  }
}

/// A multi-day motorcycle touring itinerary (e.g. a 3-day Wales or Alps tour).
class TouringTrip {
  TouringTrip({
    required this.id,
    required this.name,
    this.startDate,
    this.notes,
    List<TouringTripDay> days = const [],
    required this.createdAt,
    required this.updatedAt,
  }) : days = List.unmodifiable(
         [...days]..sort((a, b) => a.dayNumber.compareTo(b.dayNumber)),
       );

  static const int schemaVersion = 1;

  final String id;
  final String name;
  final DateTime? startDate;
  final String? notes;
  final List<TouringTripDay> days;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get dayCount => days.length;

  double get totalDistanceMeters =>
      days.fold(0.0, (sum, day) => sum + day.distanceMeters);

  Duration get totalEstimatedDuration =>
      days.fold(Duration.zero, (sum, day) => sum + day.estimatedDuration);

  int get offlineReadyDayCount =>
      days.where((day) => day.offlineMapReady).length;

  bool get allDaysOfflineReady =>
      days.isNotEmpty && days.every((day) => day.offlineMapReady);

  TouringTripDay? dayByNumber(int dayNumber) {
    for (final day in days) {
      if (day.dayNumber == dayNumber) return day;
    }
    return null;
  }

  /// Returns the next scheduled day after [dayNumber], or null when [dayNumber]
  /// is the final day (or past the end of the trip).
  TouringTripDay? nextDayAfter(int dayNumber) {
    for (final day in days) {
      if (day.dayNumber > dayNumber) return day;
    }
    return null;
  }

  /// Returns all day leg polylines for one-tap Wi-Fi offline map download.
  ///
  /// Each inner list corresponds to one day leg that has geometry (either from
  /// [TouringTripDay.embeddedRoute], [routeLookup] by [TouringTripDay.routeId],
  /// or [TouringTripDay.overnightPoint]). Keeping legs separated prevents
  /// downloading tiles across ferry crossings or unlinked transfers.
  List<List<GeoPoint>> batchOfflineCorridorPoints({
    Map<String, ImportedRoute> routeLookup = const {},
  }) {
    final legs = <List<GeoPoint>>[];
    for (final day in days) {
      final fallback = day.routeId == null ? null : routeLookup[day.routeId!];
      final legPoints = day.corridorPoints(fallbackRoute: fallback);
      if (legPoints.isNotEmpty) {
        legs.add(legPoints);
      }
    }
    return List.unmodifiable(legs);
  }

  TouringTrip copyWith({
    String? id,
    String? name,
    DateTime? startDate,
    bool clearStartDate = false,
    String? notes,
    bool clearNotes = false,
    List<TouringTripDay>? days,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => TouringTrip(
    id: id ?? this.id,
    name: name ?? this.name,
    startDate: clearStartDate ? null : startDate ?? this.startDate,
    notes: clearNotes ? null : notes ?? this.notes,
    days: days ?? this.days,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'name': name,
    if (startDate != null) 'startDate': startDate!.toUtc().toIso8601String(),
    if (notes != null) 'notes': notes,
    'days': days.map((day) => day.toJson()).toList(growable: false),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory TouringTrip.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as num?)?.toInt() ?? schemaVersion;
    if (version != schemaVersion) {
      throw FormatException('Unsupported touring trip schema: $version');
    }
    final rawDays = json['days'];
    if (rawDays is! List) {
      throw const FormatException('Touring trip days must be a list.');
    }
    final days = rawDays
        .map((entry) {
          if (entry is! Map) {
            throw const FormatException('Touring trip day must be an object.');
          }
          return TouringTripDay.fromJson(Map<String, Object?>.from(entry));
        })
        .toList(growable: false);

    return TouringTrip(
      id: _requiredString(json, 'id'),
      name: _requiredString(json, 'name'),
      startDate: _optionalDateTime(json['startDate']),
      notes: _optionalString(json['notes']),
      days: days,
      createdAt: _requiredDateTime(json, 'createdAt'),
      updatedAt: _requiredDateTime(json, 'updatedAt'),
    );
  }
}

/// Versioned single-bundle share format for a complete multi-day [TouringTrip].
///
/// Leaders can encode an entire multi-day tour (with embedded day routes) into
/// one JSON payload for link or file sharing, and group members can decode it
/// back into a ready-to-ride [TouringTrip].
class TouringTripBundle {
  const TouringTripBundle({
    required this.trip,
    required this.exportedAt,
    this.schemaVersion = currentSchemaVersion,
    this.exportedBy,
  });

  static const int currentSchemaVersion = 1;
  static const String bundleType = 'tail-end-charlie.touring-trip-bundle';

  final int schemaVersion;
  final DateTime exportedAt;
  final String? exportedBy;
  final TouringTrip trip;

  /// Encodes [trip] into a single versioned JSON bundle string.
  ///
  /// Any day whose [TouringTripDay.embeddedRoute] is null will automatically
  /// embed the matching route from [routesById] when available.
  static String encode(
    TouringTrip trip, {
    Map<String, ImportedRoute> routesById = const {},
    DateTime? exportedAt,
    String? exportedBy,
  }) {
    final hydratedDays = [
      for (final day in trip.days)
        if (day.embeddedRoute == null &&
            day.routeId != null &&
            routesById.containsKey(day.routeId!))
          day.copyWith(embeddedRoute: routesById[day.routeId!])
        else
          day,
    ];
    final bundle = TouringTripBundle(
      trip: trip.copyWith(days: hydratedDays),
      exportedAt: (exportedAt ?? DateTime.now()).toUtc(),
      exportedBy: exportedBy?.trim().isEmpty == true
          ? null
          : exportedBy?.trim(),
    );
    return bundle.toJsonString();
  }

  /// Decodes a JSON bundle produced by [encode].
  static TouringTripBundle decode(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw FormatException('Touring trip bundle is not valid JSON: $error');
    }
    if (decoded is! Map) {
      throw const FormatException('Touring trip bundle must be a JSON object.');
    }
    return TouringTripBundle.fromJson(Map<String, Object?>.from(decoded));
  }

  Map<String, Object?> toJson() => {
    'bundleType': bundleType,
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    if (exportedBy != null) 'exportedBy': exportedBy,
    'trip': trip.toJson(),
  };

  String toJsonString() => jsonEncode(toJson());

  factory TouringTripBundle.fromJson(Map<String, Object?> json) {
    final type = json['bundleType'];
    if (type != null && type != bundleType) {
      throw FormatException('Unsupported touring trip bundle type: $type');
    }
    final version = (json['schemaVersion'] as num?)?.toInt();
    if (version != currentSchemaVersion) {
      throw FormatException(
        'Unsupported touring trip bundle schemaVersion: ${json['schemaVersion']}',
      );
    }
    final rawTrip = json['trip'];
    if (rawTrip is! Map) {
      throw const FormatException('Touring trip bundle is missing trip data.');
    }
    final parsedTrip = TouringTrip.fromJson(Map<String, Object?>.from(rawTrip));
    // Downloaded map tiles never travel inside a shared JSON bundle; reset
    // offline readiness so the receiving phone downloads its own corridors.
    final importedTrip = parsedTrip.copyWith(
      days: [
        for (final day in parsedTrip.days)
          day.offlineMapReady ? day.copyWith(offlineMapReady: false) : day,
      ],
    );
    return TouringTripBundle(
      schemaVersion: version!,
      exportedAt: _requiredDateTime(json, 'exportedAt'),
      exportedBy: _optionalString(json['exportedBy']),
      trip: importedTrip,
    );
  }
}

bool _samePoint(GeoPoint a, GeoPoint b) =>
    (a.latitude - b.latitude).abs() < 1e-9 &&
    (a.longitude - b.longitude).abs() < 1e-9;

String _requiredString(Map<String, Object?> json, String key) {
  final value = _optionalString(json[key]);
  if (value == null) {
    throw FormatException('Touring trip field "$key" is missing.');
  }
  return value;
}

String? _optionalString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime _requiredDateTime(Map<String, Object?> json, String key) {
  final parsed = _optionalDateTime(json[key]);
  if (parsed == null) {
    throw FormatException('Touring trip timestamp "$key" is missing/invalid.');
  }
  return parsed;
}

DateTime? _optionalDateTime(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value)?.toUtc();
}
