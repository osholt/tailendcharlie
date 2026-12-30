import 'dart:math' as math;

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../domain/geo_point.dart';
import '../services/geo_calculations.dart';

enum PersonalPoiKind { home, work, custom }

enum PersonalPoiCategory {
  cafe,
  fuel,
  charger,
  viewpoint,
  meetup,
  home,
  work,
  custom,
}

class PersonalPoi {
  const PersonalPoi({
    required this.id,
    this.kind = PersonalPoiKind.custom,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.category = PersonalPoiCategory.custom,
    this.notes,
    this.collection,
    this.sourceNamespace,
    this.sourceId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final PersonalPoiKind kind;
  final String name;
  final double latitude;
  final double longitude;
  final PersonalPoiCategory category;
  final String? notes;
  final String? collection;
  final String? sourceNamespace;
  final String? sourceId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Map<String, Object?> _row() {
    if (id.trim().isEmpty ||
        name.trim().isEmpty ||
        !latitude.isFinite ||
        latitude.abs() > 90 ||
        !longitude.isFinite ||
        longitude.abs() > 180 ||
        (kind == PersonalPoiKind.home) != (id == 'home') ||
        (kind == PersonalPoiKind.work) != (id == 'work')) {
      throw ArgumentError(
        'Invalid personal place, coordinates or reserved ID.',
      );
    }
    return {
      'id': id,
      'kind': kind.name,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'category': category.name,
      'notes': notes,
      'collection': collection,
      'source_namespace': sourceNamespace,
      'source_id': sourceId,
      'created_at': createdAt.microsecondsSinceEpoch,
      'updated_at': updatedAt.microsecondsSinceEpoch,
      'deleted_at': deletedAt?.microsecondsSinceEpoch,
    };
  }

  factory PersonalPoi._fromRow(Map<String, Object?> row) {
    DateTime time(String key) =>
        DateTime.fromMicrosecondsSinceEpoch(row[key] as int, isUtc: true);
    return PersonalPoi(
      id: row['id'] as String,
      kind: PersonalPoiKind.values.byName(row['kind'] as String),
      name: row['name'] as String,
      latitude: (row['latitude'] as num).toDouble(),
      longitude: (row['longitude'] as num).toDouble(),
      category: PersonalPoiCategory.values.byName(row['category'] as String),
      notes: row['notes'] as String?,
      collection: row['collection'] as String?,
      sourceNamespace: row['source_namespace'] as String?,
      sourceId: row['source_id'] as String?,
      createdAt: time('created_at'),
      updatedAt: time('updated_at'),
      deletedAt: row['deleted_at'] == null ? null : time('deleted_at'),
    );
  }
}

/// Private to this device. The caller supplies only saved-place exports, never
/// the search history or the preferences document.
class PersonalPoiStore {
  PersonalPoiStore._(this._db, this._clock);

  final Database _db;
  final DateTime Function() _clock;

  static Future<PersonalPoiStore> open({
    DatabaseFactory? factory,
    String? databasePath,
    DateTime Function()? clock,
  }) async {
    final driver = factory ?? databaseFactory;
    final file =
        databasePath ??
        path.join(await driver.getDatabasesPath(), 'personal_pois.db');
    final db = await driver.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
          CREATE TABLE personal_pois (
            id TEXT PRIMARY KEY NOT NULL, kind TEXT NOT NULL, name TEXT NOT NULL,
            latitude REAL NOT NULL, longitude REAL NOT NULL, category TEXT NOT NULL,
            notes TEXT, collection TEXT, source_namespace TEXT, source_id TEXT,
            created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER
          )
        ''');
          await db.execute(
            'CREATE INDEX personal_pois_viewport ON personal_pois '
            '(latitude, longitude) WHERE deleted_at IS NULL',
          );
        },
      ),
    );
    return PersonalPoiStore._(db, clock ?? DateTime.now);
  }

  Future<void> close() => _db.close();

  Future<void> upsert(PersonalPoi poi) async {
    await _db.insert(
      'personal_pois',
      poi._row(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<PersonalPoi?> get(String id, {bool includeDeleted = false}) async {
    final rows = await _db.query(
      'personal_pois',
      where: includeDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : PersonalPoi._fromRow(rows.single);
  }

  Future<bool> delete(String id) async {
    final now = _clock().microsecondsSinceEpoch;
    return await _db.update(
          'personal_pois',
          {'deleted_at': now, 'updated_at': now},
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [id],
        ) !=
        0;
  }

  /// West greater than east selects a viewport crossing the antimeridian.
  Future<List<PersonalPoi>> query({
    PersonalPoiCategory? category,
    String? collection,
    String search = '',
    double west = -180,
    double south = -90,
    double east = 180,
    double north = 90,
    bool includeDeleted = false,
  }) async {
    if (!(south >= -90 &&
        south <= north &&
        north <= 90 &&
        west.abs() <= 180 &&
        east.abs() <= 180)) {
      throw ArgumentError('Invalid viewport.');
    }
    final rows = await _db.query(
      'personal_pois',
      where: [
        if (!includeDeleted) 'deleted_at IS NULL',
        if (category != null) 'category = ?',
        if (collection != null) 'collection = ?',
        'latitude BETWEEN ? AND ?',
        west <= east
            ? 'longitude BETWEEN ? AND ?'
            : '(longitude >= ? OR longitude <= ?)',
      ].join(' AND '),
      whereArgs: [?category?.name, ?collection, south, north, west, east],
      orderBy: 'name COLLATE NOCASE, id',
    );
    // Dart case folding handles non-ASCII names. Treat % and _ literally.
    final words = search
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    return rows
        .map(PersonalPoi._fromRow)
        .where((poi) {
          if (words.isEmpty) return true;
          final text = [
            poi.name,
            poi.notes,
            poi.collection,
            poi.category.name,
          ].whereType<String>().join(' ').toLowerCase();
          return words.every(text.contains);
        })
        .toList(growable: false);
  }

  Future<PersonalPoi?> duplicateNear({
    required double latitude,
    required double longitude,
    double radiusMeters = 30,
    String? exceptId,
  }) async {
    if (!radiusMeters.isFinite ||
        radiusMeters < 0 ||
        !latitude.isFinite ||
        latitude.abs() > 90 ||
        !longitude.isFinite ||
        longitude.abs() > 180) {
      throw ArgumentError('Invalid duplicate search.');
    }
    final point = GeoPoint(latitude: latitude, longitude: longitude);
    final delta =
        radiusMeters / GeoCalculations.earthRadiusMeters * 180 / math.pi;
    final candidates = await query(
      south: math.max(-90, latitude - delta),
      north: math.min(90, latitude + delta),
    );
    PersonalPoi? closest;
    var distance = radiusMeters;
    for (final poi in candidates) {
      if (poi.id == exceptId) continue;
      final meters = GeoCalculations.distanceMeters(
        point,
        GeoPoint(latitude: poi.latitude, longitude: poi.longitude),
      );
      if (meters <= distance) {
        closest = poi;
        distance = meters;
      }
    }
    return closest;
  }

  /// Pass saved.map((place) => place.toJson()). Re-imports preserve edits
  /// and tombstones. The original saved places and recents remain untouched.
  Future<int> migrateSavedPlaces(Iterable<Map<String, Object?>> saved) async {
    final now = _clock().toUtc();
    return _db.transaction((txn) async {
      var inserted = 0;
      for (final entry in saved) {
        final kind = PersonalPoiKind.values.byName(entry['kind'] as String);
        final point = entry['point'] as Map;
        final id = entry['id'] as String;
        final poi = PersonalPoi(
          id: id,
          kind: kind,
          name: entry['name'] as String,
          latitude: (point['latitude'] as num).toDouble(),
          longitude: (point['longitude'] as num).toDouble(),
          category: PersonalPoiCategory.values.byName(kind.name),
          notes: entry['description'] as String?,
          sourceNamespace: 'saved_places',
          sourceId: id,
          createdAt: now,
          updatedAt: now,
        );
        await txn.insert(
          'personal_pois',
          poi._row(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        inserted += Sqflite.firstIntValue(
          await txn.rawQuery('SELECT changes()'),
        )!;
      }
      return inserted;
    });
  }
}
