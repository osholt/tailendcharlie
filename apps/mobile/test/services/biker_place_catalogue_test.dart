import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the packaged web-planner catalogue', () async {
    final catalogue = await BikerPlaceCatalogue.loadAsset();

    final archive = await BikerPlaceCatalogue.loadArchive();
    expect(archive.places, hasLength(291));
    expect(archive.checkedAt, '2026-07-22');
    expect(archive.places.every((p) => p.archived), isTrue);
    expect(catalogue.places.any((p) => p.archived), isFalse);
    expect(catalogue.search('Allscott'), isEmpty);
    expect(archive.search('Allscott'), isNotEmpty);
    expect(catalogue.search('Loomies'), isNotEmpty);
    expect(catalogue.places.every((place) => place.name.isNotEmpty), isTrue);
  });

  test('parses the shared web planner point-of-interest catalogue', () {
    final catalogue = BikerPlaceCatalogue.fromJson('''
      {
        "checkedAt": "2026-07-22",
        "sourceUrl": "https://example.com/catalogue",
        "places": [
          {
            "sourceId": 42,
            "name": "Rider Cafe",
            "address": "High Street",
            "latitude": 51.5,
            "longitude": -2.5,
            "source": "Bike + Brew 2026",
            "sourceUrl": "https://example.com/cafe"
          }
        ]
      }
    ''');

    expect(catalogue.checkedAt, '2026-07-22');
    expect(catalogue.places.single.id, '42');
    expect(catalogue.places.single.name, 'Rider Cafe');
    expect(catalogue.places.single.point.latitude, 51.5);
    expect(catalogue.places.single.point.longitude, -2.5);
  });

  test('rejects duplicate catalogue identifiers', () {
    expect(
      () => BikerPlaceCatalogue.fromJson('''
        {
          "places": [
            {"sourceId": 1, "name": "One", "latitude": 51, "longitude": -2},
            {"sourceId": 1, "name": "Two", "latitude": 52, "longitude": -1}
          ]
        }
      '''),
      throwsFormatException,
    );
  });

  test('limits the mobile preview to places around the route', () {
    const catalogue = BikerPlaceCatalogue(
      places: [
        BikerPlace(
          id: 'near',
          name: 'Near',
          address: '',
          point: GeoPoint(latitude: 51.5, longitude: -2.5),
          source: 'Test',
        ),
        BikerPlace(
          id: 'far',
          name: 'Far',
          address: '',
          point: GeoPoint(latitude: 55, longitude: -4),
          source: 'Test',
        ),
      ],
    );

    expect(
      catalogue
          .nearRoute(const [
            GeoPoint(latitude: 51.4, longitude: -2.6),
            GeoPoint(latitude: 51.6, longitude: -2.4),
          ])
          .map((place) => place.id),
      ['near'],
    );
  });

  test('instant local search matches names, aliases and addresses and ranks '
      'closer matches first', () {
    const catalogue = BikerPlaceCatalogue(
      places: [
        BikerPlace(
          id: 'far-cafe',
          name: 'Ponderosa Grill',
          address: 'Highlands',
          point: GeoPoint(latitude: 57.4, longitude: -4.2),
          source: 'Test',
        ),
        BikerPlace(
          id: 'near-cafe',
          name: 'Ponderosa Café',
          address: 'Horseshoe Pass, Llangollen',
          point: GeoPoint(latitude: 53.0252, longitude: -3.1951),
          source: 'Test',
          aliases: ['Horseshoe Cafe'],
        ),
        BikerPlace(
          id: 'address-only',
          name: 'Valley Diner',
          address: 'Ponderosa Lane, Wiltshire',
          point: GeoPoint(latitude: 51.4, longitude: -2.1),
          source: 'Test',
        ),
      ],
    );

    final hits = catalogue.search(
      'ponderosa',
      near: const GeoPoint(latitude: 51.4, longitude: -2.1),
    );
    // Name matches rank ahead of address-only matches; closer name match wins.
    expect(hits.map((p) => p.id), ['near-cafe', 'far-cafe', 'address-only']);

    // Alias matching works too.
    expect(catalogue.search('horseshoe cafe').map((p) => p.id), ['near-cafe']);
  });
}
