import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the packaged free-roam discovery catalogue', () async {
    final catalogue = await MotorcycleDiscoveryCatalogue.loadAsset();

    expect(catalogue.features, isNotEmpty);
    expect(
      catalogue.features.any(
        (feature) =>
            feature.category == MotorcycleDiscoveryCategory.twistyHighlight,
      ),
      isTrue,
    );
  });

  test('parses, attributes, and bounds discovery features', () {
    const source = '''{
      "type":"FeatureCollection",
      "features":[{
        "type":"Feature",
        "properties":{
          "id":"pass-1","category":"mountain_pass","name":"Test pass",
          "sourceName":"OpenStreetMap","sourceUrl":"https://openstreetmap.org",
          "confidence":"high","lastVerified":"2026-07-22",
          "warning":"Not a safety endorsement."
        },
        "geometry":{"type":"Point","coordinates":[-3.1,52.0]}
      }]
    }''';
    final catalogue = MotorcycleDiscoveryCatalogue.fromJson(source);
    expect(catalogue.features.single.sourceName, 'OpenStreetMap');
    expect(
      catalogue.visible(
        categories: {MotorcycleDiscoveryCategory.mountainPass},
        west: -3.2,
        south: 51.9,
        east: -3,
        north: 52.1,
      ),
      hasLength(1),
    );
    expect(
      catalogue.visible(
        categories: {MotorcycleDiscoveryCategory.goodBikingRoad},
      ),
      isEmpty,
    );
  });

  test('rejects unrecognised categories', () {
    expect(
      () => MotorcycleDiscoveryCatalogue.fromJson(
        '{"type":"FeatureCollection","features":[{"properties":{"category":"race_track"},"geometry":{"type":"Point","coordinates":[0,0]}}]}',
      ),
      throwsFormatException,
    );
  });

  Map<String, Object?> feature(
    String id,
    String category, {
    String name = 'Approved',
    String? url,
    String moderation = 'approved',
  }) => {
    'type': 'Feature',
    'properties': {
      'id': id,
      'category': category,
      'name': name,
      'sourceName': 'Reviewed',
      'sourceUrl': url,
      'moderationStatus': moderation,
      'confidence': 'reviewed',
      'lastVerified': '2026-10-01',
      'warning': 'Check local conditions',
    },
    'geometry': {
      'type': 'Point',
      'coordinates': [-3.1, 52],
    },
  };

  String collection(List<Object?> features) => jsonEncode({
    'type': 'FeatureCollection',
    'properties': {'catalogueVersion': 'edition-1'},
    'features': features,
  });

  test('approved community records allow absent evidence links', () {
    for (final url in [null, '', '  ']) {
      final catalogue = MotorcycleDiscoveryCatalogue.fromJson(
        collection([feature('1', 'mountain_pass', url: url)]),
      );
      expect(catalogue.features.single.sourceUrl, isEmpty);
    }
    expect(
      () => MotorcycleDiscoveryCatalogue.fromJson(
        collection([feature('1', 'mountain_pass', moderation: 'pending')]),
      ),
      throwsFormatException,
    );
  });

  test(
    'overlays both catalogues by ID, ignores pending edits and accepts minimal tombstones',
    () {
      final bundled = MotorcycleDiscoveryCatalogue.fromJson(
        collection([
          for (final id in ['correct', 'remove', 'unchanged'])
            feature(id, 'mountain_pass', name: 'Original'),
        ]),
      );
      final bikerPlaces = BikerPlaceCatalogue.fromJson(
        jsonEncode({
          'checkedAt': '2026-09-01',
          'places': [
            for (final id in ['cafe', 'closed'])
              {
                'sourceId': id,
                'name': 'Old cafe',
                'address': 'High Street',
                'latitude': 52,
                'longitude': -3,
              },
          ],
        }),
      );
      final result = DiscoveryOverlayMerger.merge(
        bundled: bundled,
        bikerPlaces: bikerPlaces,
        remoteGeoJson: collection([
          feature('correct', 'mountain_pass'),
          feature('added', 'twisty_highlight'),
          feature('unchanged', 'mountain_pass', moderation: 'pending'),
          feature('cafe', 'biker_stop'),
          feature('fuel', 'fuel_station'),
          feature('charger', 'ev_charger'),
          feature('view', 'viewpoint'),
          {
            'properties': {'id': 'remove', 'status': 'removed'},
          },
          {
            'properties': {'id': 'closed', 'status': 'closed'},
          },
          {
            'properties': {
              'id': 'unchanged',
              'status': 'closed',
              'moderationStatus': 'rejected',
            },
          },
        ]),
      );
      expect(result.catalogue.version, 'edition-1');
      expect(result.catalogue.features.map((f) => f.id), [
        'correct',
        'unchanged',
        'added',
      ]);
      expect(result.catalogue.features.first.name, 'Approved');
      expect(result.catalogue.features[1].name, 'Original');
      expect(result.bikerPlaces.checkedAt, '2026-09-01');
      expect(result.bikerPlaces.places.map((f) => f.category), [
        'cafe',
        'fuel_station',
        'ev_charger',
        'viewpoint',
      ]);
      final cafe = result.bikerPlaces.places.first;
      expect(cafe.name, 'Approved');
      expect(cafe.address, 'High Street');
      expect(cafe.point.longitude, -3.1);
      expect(cafe.sourceUrl, isNull);
      expect(bikerPlaces.places.first.name, 'Old cafe');
      expect(bundled.features.first.name, 'Original');
      expect(bikerPlaces.places, hasLength(2));
      expect(bundled.features, hasLength(3));
    },
  );
}
