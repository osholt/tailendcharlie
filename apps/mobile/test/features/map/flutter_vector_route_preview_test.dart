import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/features/map/flutter_vector_route_preview.dart';

import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/basemap_configuration.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart' as vmt;
import 'package:vector_tile_renderer/vector_tile_renderer.dart' as vtr;

void main() {
  testWidgets('library thumbnail builds a working vector layer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox.square(
            dimension: 52,
            child: FlutterVectorRoutePreview(
              interactive: false,
              basemapConfiguration: const BasemapConfiguration(),
              paths: const [
                [
                  GeoPoint(latitude: 51, longitude: -1),
                  GeoPoint(latitude: 51.1, longitude: -1.1),
                ],
              ],
              styleLoader: () async => vmt.Style(
                providers: vmt.TileProviders({'roads': _Tiles()}),
                theme: vtr.ThemeReader().read({
                  'version': 8,
                  'layers': [
                    {
                      'id': 'roads',
                      'type': 'line',
                      'source': 'roads',
                      'source-layer': 'roads',
                      'paint': {'line-color': '#ffffff'},
                    },
                  ],
                }),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(
      tester
          .widget<vmt.VectorTileLayer>(find.byType(vmt.VectorTileLayer))
          .concurrency,
      1,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
  });

  test('library thumbnail padding leaves room to fit the complete track', () {
    const viewport = Size.square(52);

    final padding = routePreviewCameraPadding(viewport);

    expect(padding, const EdgeInsets.all(14));
    expect(viewport.width - padding.horizontal, 24);
    expect(viewport.height - padding.vertical, 24);
  });

  test('normal route previews retain the full camera inset', () {
    expect(
      routePreviewCameraPadding(const Size(390, 220)),
      const EdgeInsets.all(30),
    );
  });

  test(
    'ride-library endpoint markers stay small enough to reveal the route',
    () {
      const viewport = Size.square(52);

      final diameter = routePreviewEndpointMarkerDiameter(viewport);

      expect(diameter, lessThanOrEqualTo(8));
      expect(diameter, lessThan(viewport.shortestSide / 6));
    },
  );

  test('full route previews retain clearly visible endpoint markers', () {
    expect(routePreviewEndpointMarkerDiameter(const Size(390, 220)), 18);
  });
}

class _Tiles extends vmt.VectorTileProvider {
  @override
  int get maximumZoom => 16;
  @override
  int get minimumZoom => 0;
  @override
  vmt.TileOffset get tileOffset => vmt.TileOffset.DEFAULT;
  @override
  Future<Uint8List> provide(vmt.TileIdentity tile) async => Uint8List(0);
}
