import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/app/tec_theme.dart';
import 'package:ride_relay/features/map/map_place_sheet.dart';
import 'package:ride_relay/features/map/place_editor_sheet.dart';

MapPlaceSheetData _place({
  MapPlaceKind kind = MapPlaceKind.cafe,
  bool isSaved = false,
  String? externalUrl,
}) => MapPlaceSheetData(
  title: 'The Long Straight Café',
  subtitle: 'A44, near Rhayader',
  kind: kind,
  latitude: 52.3,
  longitude: -3.5,
  attribution: '© OpenStreetMap contributors',
  statusLine: 'Open until 17:00',
  isSaved: isSaved,
  externalUrl: externalUrl,
  sourceId: 'cafe-1',
  sourceNamespace: 'biker-places',
);

const _saved = PersonalPlaceView(
  id: 'p1',
  name: 'Top lay-by',
  category: PersonalPlaceCategory.viewpoint,
  latitude: 52.1,
  longitude: -3.2,
  notes: 'Best at sunset',
  collection: 'Wales trip',
);

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget sheet, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Align(alignment: Alignment.bottomCenter, child: sheet),
        ),
      ),
    );
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  group('MapPlaceSheet', () {
    testWidgets('puts three glove-sized actions in one row', (tester) async {
      final calls = <String>[];
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(),
          onNavigate: () => calls.add('go'),
          onAddStop: () => calls.add('stop'),
          onToggleSave: (save) async => calls.add('save $save'),
        ),
      );
      final rects = [
        for (final key in [
          'place-navigate',
          'place-add-stop',
          'place-toggle-save',
        ])
          tester.getRect(find.byKey(Key(key))),
      ];
      for (final rect in rects) {
        expect(rect.height, inInclusiveRange(56, 72));
        expect(rect.width, greaterThanOrEqualTo(56));
        expect(rect.top, rects.first.top);
      }
      expect(find.text('Go here'), findsOneWidget);
      expect(find.text('Open until 17:00'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      expect(find.byKey(const Key('sheet-close-button')), findsOneWidget);

      await tapKey(tester, 'place-navigate');
      await tapKey(tester, 'place-add-stop');
      await tapKey(tester, 'place-toggle-save');
      expect(calls, ['go', 'stop', 'save true']);
      expect(find.text('Saved'), findsOneWidget);

      // Taking it back out loses its notes, so that is asked about first.
      await tapKey(tester, 'place-toggle-save');
      expect(calls.last, 'save true');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(calls.last, 'save true');
      expect(find.text('Saved'), findsOneWidget);

      await tapKey(tester, 'place-toggle-save');
      final confirm = tester.widget<FilledButton>(
        find.byKey(const Key('confirm-delete-place')),
      );
      expect(confirm.style?.backgroundColor?.resolve({}), TecColors.danger);
      expect(confirm.style?.foregroundColor?.resolve({}), TecColors.onDanger);
      await tapKey(tester, 'confirm-delete-place');
      expect(calls.last, 'save false');
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('says Route via on a route, and hides what it cannot do', (
      tester,
    ) async {
      await pump(
        tester,
        MapPlaceSheet(data: _place(), routeVia: true, onNavigate: null),
      );
      expect(find.text('Route via'), findsOneWidget);
      expect(find.text('Go here'), findsNothing);
      expect(find.byKey(const Key('place-add-stop')), findsNothing);
      expect(find.byKey(const Key('place-toggle-save')), findsNothing);
      expect(find.byKey(const Key('place-more')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byKey(const Key('place-navigate')),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('a save that fails says so and does not claim to be saved', (
      tester,
    ) async {
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(),
          onNavigate: () {},
          onToggleSave: (_) async => throw StateError('disk full'),
        ),
      );
      await tapKey(tester, 'place-toggle-save');
      expect(find.byKey(const Key('place-error')), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('a correction carries the chip, the note and the source', (
      tester,
    ) async {
      final sent = <MapPlaceSuggestion>[];
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(),
          onNavigate: () {},
          onSubmitPublicSuggestion: (suggestion) async => sent.add(suggestion),
        ),
      );
      // Behind More: nothing of it on the sheet as it opens.
      expect(find.text('Suggest an edit'), findsNothing);
      await tapKey(tester, 'place-more');
      expect(find.text('Suggest an edit'), findsOneWidget);
      for (final label in [
        'Still open',
        'Closed',
        'Moved pin',
        'Wrong details',
        'Not biker friendly',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.byKey(const Key('place-suggestion-send')), findsNothing);

      await tapKey(tester, 'place-report-closed');
      await tester.enterText(
        find.byKey(const Key('place-suggestion-note')),
        '  Boarded up  ',
      );
      await tapKey(tester, 'place-suggestion-send');

      expect(sent.single.report, MapPlaceReport.closed);
      expect(sent.single.note, 'Boarded up');
      expect(sent.single.isAddition, isFalse);
      expect(sent.single.place.sourceId, 'cafe-1');
      expect(find.byKey(const Key('place-suggestion-sent')), findsOneWidget);
    });

    testWidgets('a dropped pin is added to the public map, not corrected', (
      tester,
    ) async {
      final sent = <MapPlaceSuggestion>[];
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(kind: MapPlaceKind.droppedPin),
          onNavigate: () {},
          onSubmitPublicSuggestion: (suggestion) async => sent.add(suggestion),
        ),
      );
      await tapKey(tester, 'place-more');
      expect(find.text('Add to public map'), findsOneWidget);
      expect(find.text('Still open'), findsNothing);
      await tapKey(tester, 'place-suggestion-send');
      expect(sent.single.isAddition, isTrue);
      expect(sent.single.note, isNull);
    });

    testWidgets('a suggestion that fails can be sent again', (tester) async {
      var attempts = 0;
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(kind: MapPlaceKind.droppedPin),
          onNavigate: () {},
          onSubmitPublicSuggestion: (_) async {
            if (attempts++ == 0) throw TimeoutException('offline');
          },
        ),
      );
      await tapKey(tester, 'place-more');
      await tapKey(tester, 'place-suggestion-send');
      expect(find.byKey(const Key('place-error')), findsOneWidget);
      await tapKey(tester, 'place-suggestion-send');
      expect(find.byKey(const Key('place-error')), findsNothing);
      expect(find.byKey(const Key('place-suggestion-sent')), findsOneWidget);
    });

    testWidgets('share, link, edit and a confirmed delete live behind More', (
      tester,
    ) async {
      final calls = <String>[];
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(
            kind: MapPlaceKind.personal,
            externalUrl: 'https://example.com',
          ),
          onNavigate: () {},
          onShareWithGroup: () => calls.add('share'),
          onOpenLink: calls.add,
          onEdit: () => calls.add('edit'),
          onDelete: () => calls.add('delete'),
        ),
      );
      await tapKey(tester, 'place-more');
      await tapKey(tester, 'place-share-group');
      await tapKey(tester, 'place-open-link');
      await tapKey(tester, 'place-edit');
      expect(calls, ['share', 'https://example.com', 'edit']);

      await tapKey(tester, 'place-delete');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(calls, hasLength(3));
      await tapKey(tester, 'place-delete');
      await tapKey(tester, 'confirm-delete-place');
      expect(calls.last, 'delete');
    });

    testWidgets("editing the rider's own copy comes before the public map", (
      tester,
    ) async {
      await pump(
        tester,
        MapPlaceSheet(
          data: _place(kind: MapPlaceKind.personal),
          onNavigate: () {},
          onEdit: () {},
          onDelete: () {},
          onSubmitPublicSuggestion: (_) async {},
        ),
      );
      await tapKey(tester, 'place-more');
      expect(
        tester.getTopLeft(find.byKey(const Key('place-edit'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('place-suggestion-send'))).dy,
        ),
      );
    });

    testWidgets(
      'a public place cannot be edited or deleted as a personal one',
      (tester) async {
        await pump(
          tester,
          MapPlaceSheet(
            data: _place(),
            onNavigate: () {},
            onEdit: () {},
            onDelete: () {},
          ),
        );
        expect(find.byKey(const Key('place-more')), findsNothing);
      },
    );

    testWidgets('fits small, landscape and large-text screens', (tester) async {
      for (final (size, scale) in [
        (const Size(320, 568), 1.0),
        (const Size(844, 390), 1.0),
        (const Size(390, 844), 2.0),
      ]) {
        await pump(
          tester,
          MapPlaceSheet(
            key: ValueKey(size),
            data: _place(),
            onNavigate: () {},
            onAddStop: () {},
            onToggleSave: (_) async {},
            onSubmitPublicSuggestion: (_) async {},
          ),
          size: size,
          textScale: scale,
        );
        await tapKey(tester, 'place-more');
        expect(tester.takeException(), isNull, reason: '$size at $scale');
        expect(
          find.byKey(const Key('place-navigate')).hitTestable(),
          findsOneWidget,
        );
      }
    });

    testWidgets('show closes before leading somewhere else, not to save', (
      tester,
    ) async {
      final calls = <String>[];
      late BuildContext host;
      await pump(
        tester,
        Builder(
          builder: (context) {
            host = context;
            return const SizedBox.shrink();
          },
        ),
      );
      unawaited(
        MapPlaceSheet.show(
          host,
          data: _place(),
          onNavigate: () => calls.add('go'),
          onToggleSave: (save) async => calls.add('save'),
        ),
      );
      await tester.pumpAndSettle();
      await tapKey(tester, 'place-toggle-save');
      expect(find.byType(MapPlaceSheet), findsOneWidget);
      await tapKey(tester, 'place-navigate');
      expect(find.byType(MapPlaceSheet), findsNothing);
      expect(calls, ['save', 'go']);
    });
  });

  group('PlaceEditorSheet', () {
    testWidgets('creates a place, and will not save one with no name', (
      tester,
    ) async {
      final saved = <PersonalPlaceView>[];
      var finished = 0;
      await pump(
        tester,
        PlaceEditorSheet(
          initial: const PersonalPlaceView(
            name: '',
            latitude: 52.123456,
            longitude: -3.2,
          ),
          onSave: (place) async => saved.add(place),
          onDelete: () async {},
          onMovePin: (current) async =>
              (latitude: current.latitude + 1, longitude: current.longitude),
          onFinished: () => finished++,
        ),
      );
      expect(find.text('Save a place'), findsOneWidget);
      expect(find.byKey(const Key('place-editor-delete')), findsNothing);
      expect(find.text('52.12346, -3.20000'), findsOneWidget);

      await tapKey(tester, 'place-editor-save');
      expect(find.text('Give this place a name'), findsOneWidget);
      expect(saved, isEmpty);

      await tester.enterText(
        find.byKey(const Key('place-name-field')),
        ' Meet here ',
      );
      await tapKey(tester, 'place-category-meetup');
      await tapKey(tester, 'place-move-pin');
      expect(find.text('53.12346, -3.20000'), findsOneWidget);
      await tapKey(tester, 'place-editor-save');

      final place = saved.single;
      expect(place.id, isNull);
      expect(place.name, 'Meet here');
      expect(place.category, PersonalPlaceCategory.meetup);
      expect(place.latitude, closeTo(53.123456, 1e-9));
      expect(place.notes, isNull);
      expect(place.collection, isNull);
      expect(finished, 1);
    });

    testWidgets('edits an existing place', (tester) async {
      final saved = <PersonalPlaceView>[];
      var deleted = 0;
      await pump(
        tester,
        PlaceEditorSheet(
          initial: _saved,
          onSave: (place) async => saved.add(place),
          onDelete: () async => deleted++,
        ),
      );
      expect(find.text('Edit place'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('place-notes-field')),
        'Windy',
      );
      await tapKey(tester, 'place-editor-save');
      expect(saved.single.id, 'p1');
      expect(saved.single.notes, 'Windy');
      expect(saved.single.collection, 'Wales trip');
      expect(saved.single.category, PersonalPlaceCategory.viewpoint);
    });

    testWidgets('deletes only after a confirmation', (tester) async {
      var deleted = 0;
      await pump(
        tester,
        PlaceEditorSheet(
          initial: _saved,
          onSave: (_) async {},
          onDelete: () async => deleted++,
        ),
      );
      await tapKey(tester, 'place-editor-delete');
      expect(deleted, 0);
      await tapKey(tester, 'confirm-delete-place');
      expect(deleted, 1);
    });

    testWidgets('keeps what was typed when saving fails', (tester) async {
      var finished = 0;
      await pump(
        tester,
        PlaceEditorSheet(
          initial: _saved,
          onSave: (_) async => throw StateError('disk full'),
          onFinished: () => finished++,
        ),
      );
      await tapKey(tester, 'place-editor-save');
      expect(find.byKey(const Key('place-editor-error')), findsOneWidget);
      expect(find.text('Top lay-by'), findsOneWidget);
      expect(finished, 0);
    });
  });

  group('MyPlacesSheet', () {
    const cafe = PersonalPlaceView(
      id: 'p2',
      name: 'Bacon stop',
      category: PersonalPlaceCategory.cafe,
      latitude: 52,
      longitude: -3,
    );

    testWidgets('searches, filters, opens, navigates and creates', (
      tester,
    ) async {
      final calls = <String>[];
      await pump(
        tester,
        MyPlacesSheet(
          places: const [_saved, cafe],
          onOpen: (place) => calls.add('open ${place.id}'),
          onNavigate: (place) => calls.add('go ${place.id}'),
          onCreate: () => calls.add('create'),
        ),
      );
      expect(find.text('Top lay-by'), findsOneWidget);
      expect(find.text('Bacon stop'), findsOneWidget);
      // Only the categories in use are offered.
      expect(find.byKey(const Key('my-places-filter-fuel')), findsNothing);

      await tapKey(tester, 'my-places-filter-cafe');
      expect(find.text('Top lay-by'), findsNothing);
      await tapKey(tester, 'my-places-filter-all');

      // The collection is searched as well as the name.
      await tester.enterText(
        find.byKey(const Key('my-places-search')),
        'WALES',
      );
      await tester.pump();
      expect(find.text('Top lay-by'), findsOneWidget);
      expect(find.text('Bacon stop'), findsNothing);

      await tapKey(tester, 'my-place-p1');
      await tapKey(tester, 'my-place-go-p1');
      await tapKey(tester, 'my-places-add');
      expect(calls, ['open p1', 'go p1', 'create']);

      await tester.enterText(find.byKey(const Key('my-places-search')), 'zzz');
      await tester.pump();
      expect(find.text('No saved places match.'), findsOneWidget);
    });

    testWidgets('says how to save the first place', (tester) async {
      await pump(tester, MyPlacesSheet(places: const [], onOpen: (_) {}));
      expect(find.textContaining('No saved places yet'), findsOneWidget);
      expect(find.byKey(const Key('my-places-search')), findsNothing);
    });
  });
}
