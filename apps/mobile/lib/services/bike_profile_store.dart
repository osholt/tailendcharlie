import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/bike_profile.dart';

/// The rider's local motorcycle. An unset profile leaves legacy plans alone.
class BikeProfileStore {
  BikeProfileStore._(this._preferences, this._saved);
  BikeProfileStore.inMemory([BikeProfile? profile]) : this._(null, profile);

  static const storageKey = 'rider.bikeProfile.v1';
  final SharedPreferences? _preferences;
  BikeProfile? _saved;

  BikeProfile get profile => _saved ?? const BikeProfile();
  bool get hasProfile => _saved != null;

  static Future<BikeProfileStore> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.get(storageKey);
    if (stored is String) {
      try {
        final decoded = jsonDecode(stored);
        if (decoded is Map<String, Object?>) {
          return BikeProfileStore._(preferences, BikeProfile.fromJson(decoded));
        }
      } on FormatException {
        // A damaged entry can be replaced the next time the rider saves.
      }
    }
    return BikeProfileStore._(preferences, null);
  }

  Future<void> save(BikeProfile profile) async {
    if (await _preferences?.setString(
          storageKey,
          jsonEncode(profile.toJson()),
        ) ==
        false) {
      throw StateError('Could not save motorcycle profile.');
    }
    _saved = profile;
  }

  Future<void> clear() async {
    if (await _preferences?.remove(storageKey) == false) {
      throw StateError('Could not clear motorcycle profile.');
    }
    _saved = null;
  }
}
