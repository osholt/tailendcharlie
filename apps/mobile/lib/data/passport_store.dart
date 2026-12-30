import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../domain/ride_passport.dart';
import '../services/biker_place_catalogue.dart';

/// Private journal. No ride IDs, relay writes, shared GPX fields or image
/// paths. Only load photo bytes when someone opens that particular stamp.
class PassportStore {
  PassportStore._(this._db);
  final Database _db;
  final visits = <String, List<String>>{};
  final joined = <String>{};
  final excluded = <String>{};
  final _custom = <Map<String, Object?>>[];
  bool suggest = false;

  static Future<PassportStore> open({String? databasePath}) async {
    final db = await openDatabase(
      databasePath ?? path.join(await getDatabasesPath(), 'ride_passports.db'),
      singleInstance: false,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE visits (
            place TEXT NOT NULL, day TEXT NOT NULL, note TEXT NOT NULL, photo BLOB,
            PRIMARY KEY (place, day)
          )''');
        await db.execute('''
          CREATE TABLE passports (
            id TEXT PRIMARY KEY, name TEXT, start TEXT, end TEXT, stops TEXT,
            joined INTEGER NOT NULL
          )''');
        await db.execute('CREATE TABLE options (id TEXT PRIMARY KEY)');
      },
    );
    final store = PassportStore._(db);
    try {
      await store._reloadPassports();
      final rows = await db.query(
        'visits',
        columns: ['place', 'day'],
        orderBy: 'day DESC',
      );
      for (final row in rows) {
        store.visits
            .putIfAbsent(row['place'] as String, () => [])
            .add(row['day'] as String);
      }
      for (final row in await db.query('options')) {
        final key = row['id'] as String;
        if (key == 'suggest') store.suggest = true;
        if (key.startsWith('skip:')) store.excluded.add(key.substring(5));
      }
      return store;
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  Future<void> close() => _db.close();

  Future<void> _option(String key, bool value) async {
    if (value) {
      await _db.insert('options', {
        'id': key,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await _db.delete('options', where: 'id = ?', whereArgs: [key]);
    }
  }

  Future<void> setSuggestions(bool value) async {
    await _option('suggest', value);
    suggest = value;
  }

  Future<void> exclude(String id, bool value) async {
    await _option('skip:$id', value);
    if (value) {
      excluded.add(id);
    } else {
      excluded.remove(id);
    }
  }

  Future<void> _reloadPassports() async {
    final rows = await _db.query('passports', orderBy: 'rowid');
    joined
      ..clear()
      ..addAll(
        rows
            .where((row) => row['joined'] == 1)
            .map((row) => row['id'] as String),
      );
    _custom
      ..clear()
      ..addAll(rows.where((row) => row['name'] != null));
  }

  List<RidePassport> customPassports(Map<String, BikerPlace> places) => [
    for (final row in _custom)
      RidePassport(
        id: row['id'] as String,
        name: row['name'] as String,
        start: row['start'] as String?,
        end: row['end'] as String?,
        custom: true,
        stops: [
          for (final id in jsonDecode(row['stops'] as String) as List)
            ?places[id],
        ],
      ),
  ];

  /// A custom passport only exposes stops in the current catalogue. Joining
  /// or leaving it must not overwrite the stored list with that partial view.
  Future<void> setJoined(RidePassport passport, {required bool join}) async {
    if (!passport.custom) return savePassport(passport, join: join);
    if (join &&
        (passport.stops.isEmpty || passport.ended(visitDay(DateTime.now())))) {
      throw ArgumentError('Choose an active passport with at least one place.');
    }
    final count = await _db.update(
      'passports',
      {'joined': join ? 1 : 0},
      where: 'id = ?',
      whereArgs: [passport.id],
    );
    if (count != 1) throw StateError('This passport no longer exists.');
    await _reloadPassports();
  }

  Future<void> savePassport(RidePassport passport, {required bool join}) async {
    if (passport.archive ||
        (join && passport.ended(visitDay(DateTime.now())))) {
      throw ArgumentError('This event has finished.');
    }
    if (passport.custom &&
        (passport.stops.isEmpty ||
            passport.name.trim().isEmpty ||
            passport.stops.any((p) => p.archived))) {
      throw ArgumentError('Choose a name and at least one current place.');
    }
    await _db.insert('passports', {
      'id': passport.id,
      'joined': join ? 1 : 0,
      if (passport.custom) ...{
        'name': passport.name.trim(),
        'start': passport.start,
        'end': passport.end,
        'stops': jsonEncode(passport.stops.map((p) => p.id).toList()),
      },
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await _reloadPassports();
  }

  Future<void> removePassport(String id) async {
    await _db.delete('passports', where: 'id = ?', whereArgs: [id]);
    await _reloadPassports();
  }

  Future<({String note, Uint8List? photo})> entry(String id, String day) async {
    final row = (await _db.query(
      'visits',
      where: 'place = ? AND day = ?',
      whereArgs: [id, day],
    )).single;
    return (note: row['note'] as String, photo: row['photo'] as Uint8List?);
  }

  Future<void> stamp(
    String id,
    DateTime date,
    String note,
    Uint8List? photo, {
    String? original,
  }) async {
    final day = visitDay(date);
    if (day.compareTo(visitDay(DateTime.now())) > 0) {
      throw ArgumentError('Choose today or an earlier day.');
    }
    if (day != original && (visits[id]?.contains(day) ?? false)) {
      throw ArgumentError('That date already has a visit. Edit it instead.');
    }
    final row = {'place': id, 'day': day, 'note': note.trim(), 'photo': photo};
    if (original == null) {
      await _db.insert('visits', row);
    } else {
      final count = await _db.update(
        'visits',
        row,
        where: 'place = ? AND day = ?',
        whereArgs: [id, original],
      );
      if (count != 1) throw StateError('Visit no longer exists.');
    }
    final days = visits.putIfAbsent(id, () => [])
      ..remove(original)
      ..add(day);
    days.sort((a, b) => b.compareTo(a));
  }

  Future<void> removeVisit(String id, String day) async {
    await _db.delete(
      'visits',
      where: 'place = ? AND day = ?',
      whereArgs: [id, day],
    );
    visits[id]?.remove(day);
    if (visits[id]?.isEmpty ?? false) visits.remove(id);
  }
}
