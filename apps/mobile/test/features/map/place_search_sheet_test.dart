import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/features/home/home_destination_search.dart';
import 'package:ride_relay/features/map/place_search_sheet.dart';
import 'package:ride_relay/services/biker_place_catalogue.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';
import 'package:ride_relay/services/road_routing.dart';

void main() {
  for (final prefix in ['home-search', 'place-search']) {
    testWidgets('$prefix clears stale matches without moving the field', (
      tester,
    ) async {
      final service = _Search();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  if (prefix == 'home-search') {
                    HomeDestinationSearchSheet.show(
                      context,
                      searchService: service,
                      bikerPlaces: BikerPlaceCatalogue.empty,
                      discoveries: const MotorcycleDiscoveryCatalogue([]),
                    );
                  } else {
                    PlaceSearchSheet.show(
                      context,
                      searchService: service,
                      title: 'Choose a stop',
                      showPlaceMemory: false,
                      bikerPlaces: BikerPlaceCatalogue.empty,
                      discoveries: const MotorcycleDiscoveryCatalogue([]),
                    );
                  }
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final field = find.byKey(Key('$prefix-field'));
      final submit = find.byKey(Key('$prefix-submit'));
      final top = tester.getTopLeft(field).dy;
      await tester.enterText(field, 'Ryka');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Costa Rica'), findsOneWidget);
      expect(tester.getTopLeft(field).dy, top);

      await tester.enterText(field, 'Ace Cafe');
      await tester.pump();
      expect(find.text('Costa Rica'), findsNothing);
      expect(tester.getTopLeft(field).dy, top);
      await tester.tap(submit);
      await tester.pump();
      await tester.enterText(field, 'missing');
      await tester.pump();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing found'), findsOneWidget);
      service.pending.complete([_Search.match]);
      await tester.pump();
      expect(find.text('Costa Rica'), findsNothing);
      expect(find.textContaining('Nothing found'), findsOneWidget);

      await tester.enterText(field, 'Ryka');
      await tester.pump();
      expect(find.textContaining('Nothing found'), findsNothing);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Costa Rica'), findsOneWidget);
      service.offline = true;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Costa Rica'), findsNothing);
      expect(find.textContaining('Could not search online'), findsOneWidget);
      expect(tester.getTopLeft(field).dy, top);
    });
  }
}

class _Search implements DestinationSearchService {
  static const match = DestinationMatch(
    label: 'Costa Rica',
    point: GeoPoint(latitude: 10, longitude: -84),
  );
  final pending = Completer<List<DestinationMatch>>();
  bool offline = false;

  @override
  Future<List<DestinationMatch>> search(String query) async {
    if (offline) throw StateError('offline');
    if (query == 'Ace Cafe') return pending.future;
    return query == 'Ryka' ? [match] : [];
  }
}
