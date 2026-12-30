import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/distance_unit.dart';
import 'package:ride_relay/services/road_jurisdiction.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled layer resolves France road conventions offline', () async {
    final catalogue = await RoadJurisdictionCatalogue.load();

    final paris = catalogue.resolve(latitude: 48.8566, longitude: 2.3522);
    final corsica = catalogue.resolve(latitude: 42.0396, longitude: 9.0129);
    final franceSimulationStart = catalogue.resolve(
      latitude: 45.09125,
      longitude: 1.94011,
    );

    expect(paris?.countryCode, 'FR');
    expect(paris?.drivingSide, RoadDrivingSide.right);
    expect(paris?.distanceUnit, DistanceUnit.kilometres);
    expect(corsica?.countryCode, 'FR');
    expect(franceSimulationStart?.countryCode, 'FR');
  });

  test(
    'the bundled layer preserves UK conventions across the Channel',
    () async {
      final catalogue = await RoadJurisdictionCatalogue.load();

      final bristol = catalogue.resolve(latitude: 51.4545, longitude: -2.5879);

      expect(bristol?.countryCode, 'GB');
      expect(bristol?.drivingSide, RoadDrivingSide.left);
      expect(bristol?.distanceUnit, DistanceUnit.miles);
    },
  );

  test('Spain covers the mainland, islands and African cities', () async {
    final catalogue = await RoadJurisdictionCatalogue.load();
    for (final (name, lat, lon) in [
      ('Madrid', 40.4168, -3.7038),
      ('Ronda', 36.7462, -5.1612),
      ('Pyrenees – Jaca', 42.570, -0.55),
      ('Mallorca – Palma', 39.5696, 2.6502),
      ('Menorca', 39.8885, 4.2658),
      ('Ibiza', 38.9067, 1.4206),
      ('Formentera', 38.705, 1.428),
      ('Tenerife – Teide', 28.2723, -16.6425),
      ('Gran Canaria', 28.1235, -15.4363),
      ('Lanzarote', 28.963, -13.547),
      ('Fuerteventura', 28.5, -13.862),
      ('La Palma', 28.682, -17.764),
      ('La Gomera', 28.09, -17.111),
      ('El Hierro', 27.81, -17.916),
      ('Ceuta', 35.8894, -5.3213),
      ('Melilla', 35.2923, -2.9381),
      ('La Línea, north of Gibraltar', 36.16, -5.35),
    ]) {
      final road = catalogue.resolve(latitude: lat, longitude: lon);
      expect(road?.countryCode, 'ES', reason: name);
      expect(road?.drivingSide, RoadDrivingSide.right, reason: name);
      expect(road?.distanceUnit, DistanceUnit.kilometres, reason: name);
    }
  });

  test(
    'small jurisdictions take priority even in reversed feature order',
    () async {
      final data =
          jsonDecode(
                await rootBundle.loadString(RoadJurisdictionCatalogue.assetKey),
              )
              as Map<String, dynamic>;
      data['features'] = (data['features'] as List).reversed.toList();
      final catalogue = RoadJurisdictionCatalogue.parse(jsonEncode(data));
      const left = RoadDrivingSide.left;
      const right = RoadDrivingSide.right;
      const miles = DistanceUnit.miles;
      const km = DistanceUnit.kilometres;
      for (final (code, lat, lon, side, unit) in [
        ('AD', 42.5063, 1.5218, right, km),
        ('GI', 36.14, -5.3536, right, km),
        ('IM', 54.1523, -4.4861, left, miles),
        ('IM', 54.263, -4.461, left, miles),
        ('JE', 49.1868, -2.1066, left, miles),
        ('GG', 49.455, -2.536, left, miles),
        ('MT', 35.8989, 14.5146, left, km),
        ('MC', 43.7384, 7.4246, right, km),
        ('SM', 43.9424, 12.4578, right, km),
        ('LI', 47.141, 9.521, right, km),
        ('PT', 38.7223, -9.1393, right, km),
        ('IE', 53.3498, -6.2603, left, km),
        ('US', 40.7128, -74.006, right, miles),
        ('CA', 43.6532, -79.3832, right, km),
        ('PT', 37.7412, -25.6756, right, km), // Ponta Delgada
        ('PT', 32.6669, -16.9241, right, km), // Funchal
        ('PT', 38.536, -28.63, right, km), // Horta
        ('IT', 38.1157, 13.3615, right, km), // Palermo
        ('IT', 39.2238, 9.1217, right, km), // Cagliari
        ('IT', 37.5079, 15.083, right, km), // Catania
        ('US', 21.3069, -157.8583, right, miles), // Honolulu
        ('US', 19.7241, -155.0868, right, miles), // Hilo
        ('PR', 18.4655, -66.1057, right, km), // San Juan
        ('SG', 1.3521, 103.8198, left, km), // Singapore
        ('HK', 22.3193, 114.1694, left, km), // Hong Kong
        ('HK', 22.2819, 114.1589, left, km), // Central
        ('MO', 22.1987, 113.5439, left, km), // Macau
        ('BH', 26.2235, 50.5876, right, km), // Manama
        ('JP', 26.2124, 127.6809, left, km), // Naha
        ('AU', -42.8821, 147.3272, left, km), // Hobart
        ('VA', 41.9029, 12.4534, right, km), // Vatican City
        ('FO', 62.0079, -6.79, right, km), // Torshavn
        ('JP', 35.6762, 139.6503, left, km), // Tokyo
        ('KR', 37.5665, 126.978, right, km), // Seoul
        ('AU', -33.8688, 151.2093, left, km), // Sydney
        ('NZ', -36.8485, 174.7633, left, km), // Auckland
        ('ZA', -33.9249, 18.4241, left, km), // Cape Town
        ('AR', -34.6037, -58.3816, right, km), // Buenos Aires
        ('CL', -33.4489, -70.6693, right, km), // Santiago
        ('JP', 35.6895, 139.6917, left, km),
      ]) {
        final road = catalogue.resolve(latitude: lat, longitude: lon);
        expect(road?.countryCode, code, reason: '$lat, $lon');
        expect(road?.drivingSide, side, reason: code);
        expect(road?.distanceUnit, unit, reason: code);
      }
    },
  );

  test('polygon holes are excluded rather than treated as country surface', () {
    final catalogue = RoadJurisdictionCatalogue.parse('''
      {"type":"FeatureCollection","features":[{
        "type":"Feature",
        "properties":{"countryCode":"FR","name":"France","drivingSide":"right","distanceUnit":"kilometres"},
        "geometry":{"type":"Polygon","coordinates":[
          [[0,0],[10,0],[10,10],[0,10],[0,0]],
          [[4,4],[6,4],[6,6],[4,6],[4,4]]
        ]}
      }]}
    ''');

    expect(catalogue.resolve(latitude: 2, longitude: 2), isNotNull);
    expect(catalogue.resolve(latitude: 5, longitude: 5), isNull);
  });
}
