import '../services/biker_place_catalogue.dart';
import 'imported_route.dart';

/// Stamps are calendar days in the rider's diary. A time zone change must
/// never move a stamp across a challenge boundary.
String visitDay(DateTime day) => day.toIso8601String().substring(0, 10);

class RidePassport {
  RidePassport({
    required this.id,
    required this.name,
    required Iterable<BikerPlace> stops,
    this.start,
    this.end,
    this.archive = false,
    this.custom = false,
  }) : stops = List.unmodifiable({for (final p in stops) p.id: p}.values) {
    if (start != null && end != null && start!.compareTo(end!) > 0) {
      throw ArgumentError('End must be on or after the first day.');
    }
  }

  final String id;
  final String name;
  final List<BikerPlace> stops;
  final String? start;
  final String? end;
  final bool archive;
  final bool custom;

  bool includes(String day) =>
      (start == null || start!.compareTo(day) <= 0) &&
      (end == null || end!.compareTo(day) >= 0);

  bool ended(String day) => archive || end != null && end!.compareTo(day) < 0;

  String? lastVisit(Map<String, List<String>> visits, String placeId) =>
      visits[placeId]?.where(includes).firstOrNull;

  int completed(Map<String, List<String>> visits) =>
      stops.where((p) => lastVisit(visits, p.id) != null).length;

  String progress(Map<String, List<String>> visits) {
    final done = completed(visits);
    final ratio = stops.isEmpty ? 0.0 : 100 * done / stops.length;
    final percent = switch (ratio) {
      > 0 && < 1 => '<1',
      > 99 && < 100 => '>99',
      _ => ratio.round().toString(),
    };
    return '$done/${stops.length} · $percent%';
  }
}

class PassportTarget {
  const PassportTarget(this.passport, this.place);
  final RidePassport passport;
  final BikerPlace place;
}

/// Only joined, active passports can propose destinations. A stamp in an
/// earlier season doesn't disqualify a venue in the new season.
List<PassportTarget> nextPassportStops({
  required List<RidePassport> passports,
  required Set<String> joined,
  required Map<String, List<String>> visits,
  required GeoPoint origin,
  required String today,
  Set<String> excluded = const {},
}) {
  final candidates = <String, PassportTarget>{};
  final distances = <String, double>{};
  for (final passport in passports) {
    if (passport.archive ||
        !joined.contains(passport.id) ||
        !passport.includes(today)) {
      continue;
    }
    for (final place in passport.stops) {
      if (place.archived ||
          excluded.contains(place.id) ||
          passport.lastVisit(visits, place.id) != null) {
        continue;
      }
      final distance = place.distanceFrom(origin);
      if (distance < 250) continue;
      distances[place.id] = distance;
      candidates.putIfAbsent(place.id, () => PassportTarget(passport, place));
    }
  }
  return candidates.values.toList()
    ..sort((a, b) => distances[a.place.id]!.compareTo(distances[b.place.id]!));
}
