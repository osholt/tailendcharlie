import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'imported_route.dart';

/// A private, geotagged journal note or photo pin recorded during a ride or
/// multi-day tour.
///
/// [localPhotoPath] is strictly device-local and must **NEVER** be uploaded
/// automatically. Use [toShareableJson] when exporting metadata outside the
/// phone so local file paths stay private.
class TourJournalEntry {
  TourJournalEntry({
    required this.id,
    this.rideId,
    this.tripId,
    required DateTime timestampUtc,
    required this.point,
    required this.note,
    this.localPhotoPath,
    this.elevationMeters,
    String? countryCode,
    List<String> tags = const [],
  }) : timestampUtc = timestampUtc.toUtc(),
       countryCode = _normalizeCountryCode(countryCode),
       tags = List.unmodifiable([
         for (final tag in tags)
           if (tag.trim().isNotEmpty) tag.trim(),
       ]);

  static const int schemaVersion = 1;

  final String id;
  final String? rideId;
  final String? tripId;
  final DateTime timestampUtc;
  final GeoPoint point;
  final String note;

  /// Optional path to a photo stored locally on this phone. Never auto-uploaded.
  final String? localPhotoPath;
  final double? elevationMeters;
  final String? countryCode;
  final List<String> tags;

  bool get hasLocalPhoto =>
      localPhotoPath != null && localPhotoPath!.trim().isNotEmpty;

  TourJournalEntry copyWith({
    String? id,
    String? rideId,
    bool clearRideId = false,
    String? tripId,
    bool clearTripId = false,
    DateTime? timestampUtc,
    GeoPoint? point,
    String? note,
    String? localPhotoPath,
    bool clearLocalPhotoPath = false,
    double? elevationMeters,
    bool clearElevationMeters = false,
    String? countryCode,
    bool clearCountryCode = false,
    List<String>? tags,
  }) => TourJournalEntry(
    id: id ?? this.id,
    rideId: clearRideId ? null : rideId ?? this.rideId,
    tripId: clearTripId ? null : tripId ?? this.tripId,
    timestampUtc: timestampUtc ?? this.timestampUtc,
    point: point ?? this.point,
    note: note ?? this.note,
    localPhotoPath: clearLocalPhotoPath
        ? null
        : localPhotoPath ?? this.localPhotoPath,
    elevationMeters: clearElevationMeters
        ? null
        : elevationMeters ?? this.elevationMeters,
    countryCode: clearCountryCode ? null : countryCode ?? this.countryCode,
    tags: tags ?? this.tags,
  );

  /// Full on-device JSON representation including [localPhotoPath].
  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    if (rideId != null) 'rideId': rideId,
    if (tripId != null) 'tripId': tripId,
    'timestampUtc': timestampUtc.toUtc().toIso8601String(),
    'point': point.toJson(),
    'note': note,
    if (localPhotoPath != null) 'localPhotoPath': localPhotoPath,
    if (elevationMeters != null) 'elevationMeters': elevationMeters,
    if (countryCode != null) 'countryCode': countryCode,
    if (tags.isNotEmpty) 'tags': tags,
  };

  /// Privacy-safe shareable JSON representation that strips [localPhotoPath].
  Map<String, Object?> toShareableJson() {
    final map = toJson();
    map.remove('localPhotoPath');
    return map;
  }

  factory TourJournalEntry.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as num?)?.toInt() ?? schemaVersion;
    if (version != schemaVersion) {
      throw FormatException('Unsupported tour journal schema: $version');
    }
    final rawPoint = json['point'];
    if (rawPoint is! Map) {
      throw const FormatException('TourJournalEntry point must be an object.');
    }
    final timestamp = _optionalDateTime(json['timestampUtc']);
    if (timestamp == null) {
      throw const FormatException('TourJournalEntry timestampUtc is invalid.');
    }
    final id = _optionalString(json['id']);
    if (id == null) {
      throw const FormatException('TourJournalEntry id is missing.');
    }
    final rawElevation = (json['elevationMeters'] as num?)?.toDouble();
    final elevation = rawElevation != null && rawElevation.isFinite
        ? rawElevation
        : null;

    return TourJournalEntry(
      id: id,
      rideId: _optionalString(json['rideId']),
      tripId: _optionalString(json['tripId']),
      timestampUtc: timestamp,
      point: GeoPoint.fromJson(Map<String, Object?>.from(rawPoint)),
      note: (json['note'] as String?) ?? '',
      localPhotoPath: _optionalString(json['localPhotoPath']),
      elevationMeters: elevation,
      countryCode: _optionalString(json['countryCode']),
      tags:
          (json['tags'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TourJournalEntry &&
      other.id == id &&
      other.rideId == rideId &&
      other.tripId == tripId &&
      other.timestampUtc == timestampUtc &&
      other.point.latitude == point.latitude &&
      other.point.longitude == point.longitude &&
      other.note == note &&
      other.localPhotoPath == localPhotoPath &&
      other.elevationMeters == elevationMeters &&
      other.countryCode == countryCode &&
      _listEquals(other.tags, tags);

  @override
  int get hashCode => Object.hash(
    id,
    rideId,
    tripId,
    timestampUtc,
    point.latitude,
    point.longitude,
    note,
    localPhotoPath,
    elevationMeters,
    countryCode,
    Object.hashAll(tags),
  );
}

/// Persistent local JSON file store for [TourJournalEntry] records.
class TourJournalStore {
  TourJournalStore(this.file);

  static const int _storeSchemaVersion = 1;

  final File file;
  Future<void> _writeQueue = Future<void>.value();

  static Future<TourJournalStore> openDefault() async {
    final supportDirectory = await getApplicationSupportDirectory();
    return TourJournalStore(
      File(path.join(supportDirectory.path, 'tour_journal', 'entries.json')),
    );
  }

  static String encodeEntries(List<TourJournalEntry> entries) => jsonEncode({
    'schemaVersion': _storeSchemaVersion,
    'entries': entries.map((entry) => entry.toJson()).toList(growable: false),
  });

  static List<TourJournalEntry> decodeEntries(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException(
        'Tour journal payload must be a JSON object.',
      );
    }
    final rawEntries = decoded['entries'];
    if (rawEntries is! List) {
      throw const FormatException('Tour journal entries must be a list.');
    }
    final result = <TourJournalEntry>[];
    for (final raw in rawEntries) {
      if (raw is! Map) continue;
      try {
        result.add(TourJournalEntry.fromJson(Map<String, Object?>.from(raw)));
      } on Object {
        // Preserve valid entries if one record is corrupted.
      }
    }
    return _sortedChronologically(result);
  }

  Future<List<TourJournalEntry>> listAll() async =>
      _sortedChronologically(await _readAllResilient());

  Future<List<TourJournalEntry>> listForRide(String rideId) async {
    final entries = await _readAllResilient();
    return _sortedChronologically(
      entries.where((entry) => entry.rideId == rideId),
    );
  }

  Future<List<TourJournalEntry>> listForTrip(String tripId) async {
    final entries = await _readAllResilient();
    return _sortedChronologically(
      entries.where((entry) => entry.tripId == tripId),
    );
  }

  Future<TourJournalEntry?> get(String id) async {
    final entries = await _readAllResilient();
    for (final entry in entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  Future<void> upsert(TourJournalEntry entry) {
    if (entry.id.trim().isEmpty) {
      throw ArgumentError.value(entry.id, 'entry.id', 'Must not be empty.');
    }
    return _enqueueWrite(() async {
      final entries = await _readAllResilient();
      final next = [
        for (final existing in entries)
          if (existing.id != entry.id) existing,
        entry,
      ];
      await _writeAtomically(next);
    });
  }

  Future<bool> delete(String id) => _enqueueWrite(() async {
    final entries = await _readAllResilient();
    final filtered = entries
        .where((entry) => entry.id != id)
        .toList(growable: false);
    if (filtered.length == entries.length) return false;
    await _writeAtomically(filtered);
    return true;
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

  Future<List<TourJournalEntry>> _readAllResilient() async {
    final primary = await _tryReadFile(file);
    if (primary != null) return primary;

    final backup = File('${file.path}.bak');
    final recovered = await _tryReadFile(backup);
    if (recovered != null) return recovered;

    return <TourJournalEntry>[];
  }

  Future<List<TourJournalEntry>?> _tryReadFile(File source) async {
    if (!await source.exists()) return null;
    try {
      return decodeEntries(await source.readAsString());
    } on Object {
      return null;
    }
  }

  Future<void> _writeAtomically(List<TourJournalEntry> entries) async {
    await file.parent.create(recursive: true);
    final payload = encodeEntries(entries);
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

  static List<TourJournalEntry> _sortedChronologically(
    Iterable<TourJournalEntry> entries,
  ) {
    final list = entries.toList(growable: false)
      ..sort((left, right) {
        final byTime = left.timestampUtc.compareTo(right.timestampUtc);
        return byTime != 0 ? byTime : left.id.compareTo(right.id);
      });
    return List.unmodifiable(list);
  }
}

String? _normalizeCountryCode(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim().toUpperCase();
  return trimmed.isEmpty ? null : trimmed;
}

String? _optionalString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _optionalDateTime(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value)?.toUtc();
}

bool _listEquals(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var i = 0; i < left.length; i += 1) {
    if (left[i] != right[i]) return false;
  }
  return true;
}
