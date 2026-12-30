import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../domain/touring_trip.dart';

/// Persistent local JSON file store for multi-day [TouringTrip] plans.
///
/// Uses atomic temporary-file replacement with backup recovery so a crash or
/// power loss mid-write cannot corrupt existing trips, and skips individual
/// damaged trip records rather than losing the rest of the library.
class TouringTripStore {
  TouringTripStore(this.file, {DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());

  static const int _storeSchemaVersion = 1;

  final File file;
  final DateTime Function() _clock;
  Future<void> _writeQueue = Future<void>.value();

  static Future<TouringTripStore> openDefault({
    DateTime Function()? clock,
  }) async {
    final supportDirectory = await getApplicationSupportDirectory();
    return TouringTripStore(
      File(path.join(supportDirectory.path, 'touring_trips', 'trips.json')),
      clock: clock,
    );
  }

  Future<List<TouringTrip>> list() async {
    final trips = await _readAllResilient();
    trips.sort((left, right) {
      final byUpdated = right.updatedAt.compareTo(left.updatedAt);
      if (byUpdated != 0) return byUpdated;
      return left.id.compareTo(right.id);
    });
    return List.unmodifiable(trips);
  }

  Future<TouringTrip?> get(String id) async {
    final trips = await _readAllResilient();
    for (final trip in trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  Future<void> upsert(TouringTrip trip) {
    if (trip.id.trim().isEmpty) {
      throw ArgumentError.value(trip.id, 'trip.id', 'Must not be empty.');
    }
    return _enqueueWrite(() async {
      final trips = await _readAllResilient();
      final next = [
        for (final existing in trips)
          if (existing.id != trip.id) existing,
        trip,
      ];
      await _writeAtomically(next);
    });
  }

  Future<bool> delete(String id) => _enqueueWrite(() async {
    final trips = await _readAllResilient();
    final filtered = trips
        .where((trip) => trip.id != id)
        .toList(growable: false);
    if (filtered.length == trips.length) return false;
    await _writeAtomically(filtered);
    return true;
  });

  /// Updates [TouringTripDay.offlineMapReady] for [dayNumber] inside [tripId].
  ///
  /// Returns the updated [TouringTrip], or null if the trip or day does not
  /// exist.
  Future<TouringTrip?> markDayOfflineReady(
    String tripId,
    int dayNumber,
    bool ready,
  ) => _enqueueWrite(() async {
    final trips = await _readAllResilient();
    TouringTrip? updatedTrip;
    final next = <TouringTrip>[];
    for (final trip in trips) {
      if (trip.id != tripId) {
        next.add(trip);
        continue;
      }
      var matchedDay = false;
      final updatedDays = [
        for (final day in trip.days)
          if (day.dayNumber == dayNumber)
            () {
              matchedDay = true;
              return day.copyWith(offlineMapReady: ready);
            }()
          else
            day,
      ];
      if (!matchedDay) {
        return null;
      }
      updatedTrip = trip.copyWith(
        days: updatedDays,
        updatedAt: _clock().toUtc(),
      );
      next.add(updatedTrip);
    }
    if (updatedTrip == null) return null;
    await _writeAtomically(next);
    return updatedTrip;
  });

  Future<T> _enqueueWrite<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<List<TouringTrip>> _readAllResilient() async {
    final primary = await _tryReadFile(file);
    if (primary != null) return primary;

    final backup = File('${file.path}.bak');
    final recovered = await _tryReadFile(backup);
    if (recovered != null) return recovered;

    return <TouringTrip>[];
  }

  Future<List<TouringTrip>?> _tryReadFile(File source) async {
    if (!await source.exists()) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(await source.readAsString());
    } on Object {
      return null;
    }
    if (decoded is! Map) return null;
    final rawTrips = decoded['trips'];
    if (rawTrips is! List) return null;

    final trips = <TouringTrip>[];
    for (final entry in rawTrips) {
      if (entry is! Map) continue;
      try {
        trips.add(TouringTrip.fromJson(Map<String, Object?>.from(entry)));
      } on Object {
        // Skip damaged entries rather than discarding valid touring trips.
      }
    }
    return trips;
  }

  Future<void> _writeAtomically(List<TouringTrip> trips) async {
    await file.parent.create(recursive: true);
    final payload = jsonEncode({
      'schemaVersion': _storeSchemaVersion,
      'trips': trips.map((trip) => trip.toJson()).toList(growable: false),
    });
    final temporary = File('${file.path}.tmp');
    final backup = File('${file.path}.bak');
    await temporary.writeAsString(payload, flush: true);

    try {
      if (await backup.exists()) await backup.delete();
      if (await file.exists()) await file.rename(backup.path);
      await temporary.rename(file.path);
      if (await backup.exists()) await backup.delete();
    } catch (_) {
      if (!await file.exists() && await backup.exists()) {
        await backup.rename(file.path);
      }
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }
}
