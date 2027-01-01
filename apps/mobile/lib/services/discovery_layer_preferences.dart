import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'motorcycle_discovery.dart';

/// The map and Settings use the same stored choices. Other open maps redraw
/// when either sheet changes a layer.
class DiscoveryLayerPreferences {
  DiscoveryLayerPreferences._(this._preferences);

  static const bikerCafesKey = 'map_layer_biker_cafes_visible';
  static const fuelStationsKey = 'map_layer_fuel_stations_visible';
  static const _archiveKey = 'map_layer_brew_2026';
  static const _categoryPrefix = 'map_layer_discovery_';
  static final _changes = ValueNotifier<int>(0);
  static ValueListenable<int> get changes => _changes;

  final SharedPreferences _preferences;
  static Future<DiscoveryLayerPreferences> load() async =>
      DiscoveryLayerPreferences._(await SharedPreferences.getInstance());

  bool get showArchive => _preferences.getBool(_archiveKey) ?? false;
  bool get bikerCafesVisible => _preferences.getBool(bikerCafesKey) ?? true;
  bool get fuelStationsVisible => _preferences.getBool(fuelStationsKey) ?? true;

  Set<MotorcycleDiscoveryCategory> get categories => {
    for (final category in MotorcycleDiscoveryCategory.values)
      if (_preferences.getBool(_key(category)) ??
          category == MotorcycleDiscoveryCategory.twistyHighlight)
        category,
  };

  Future<void> _set(String key, bool visible) async {
    if (!await _preferences.setBool(key, visible)) {
      throw StateError('Could not save this map layer.');
    }
    _changes.value++;
  }

  Future<void> setArchive(bool visible) => _set(_archiveKey, visible);
  Future<void> setBikerCafesVisible(bool visible) =>
      _set(bikerCafesKey, visible);
  Future<void> setFuelStationsVisible(bool visible) =>
      _set(fuelStationsKey, visible);
  Future<void> setCategory(
    MotorcycleDiscoveryCategory category,
    bool visible,
  ) => _set(_key(category), visible);

  static String _key(MotorcycleDiscoveryCategory category) =>
      '$_categoryPrefix${category.apiValue}_visible';
}
