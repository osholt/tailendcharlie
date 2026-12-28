import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_relay/domain/imported_route.dart';
import 'package:ride_relay/services/discovery_suggestion_queue.dart';
import 'package:ride_relay/services/motorcycle_discovery.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('keeps an unsubmitted discovery suggestion offline', () async {
    SharedPreferences.setMockInitialValues({});
    final queue = await DiscoverySuggestionQueue.openDefault();
    await queue.enqueue(
      category: MotorcycleDiscoveryCategory.mountainPass,
      action: 'add',
      name: 'Test pass',
      reason: 'Signed summit on an open public road',
      point: const GeoPoint(latitude: 52, longitude: -3.1),
    );
    final reopened = await DiscoverySuggestionQueue.openDefault();
    expect(reopened.drafts, hasLength(1));
    expect(reopened.drafts.single.name, 'Test pass');

    final preferences = await SharedPreferences.getInstance();
    final stored =
        jsonDecode(
              preferences.getString('ride-relay-discovery-suggestions-v1')!,
            )
            as List;
    expect(stored.single['geometry']['type'], 'Point');
  });

  final relay = Uri.parse('https://relay.example/api');
  const point = GeoPoint(latitude: 52, longitude: -3);
  Future<DiscoverySuggestionDraft> enqueue(
    DiscoverySuggestionQueue queue,
    String name,
  ) => queue.enqueue(
    category: DiscoveryPoiCategory.bikerStop,
    name: name,
    reason: 'Open today',
    point: point,
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'uses relay /api when discovery is blank and respects explicit overrides',
    () {
      expect(
        DiscoverySuggestionConfiguration.fromUrls(
          relayUrl: relay.toString(),
          discoveryUrl: ' ',
        ).apiOrigin,
        relay,
      );
      expect(
        DiscoverySuggestionConfiguration.fromUrls(
          relayUrl: relay.toString(),
          discoveryUrl: 'http://localhost:8080/api',
        ).apiOrigin,
        Uri.parse('http://localhost:8080/api'),
      );
      expect(DiscoverySuggestionConfiguration.fromUrls().apiOrigin, isNull);
      expect(
        DiscoverySuggestionConfiguration.fromUrls(
          relayUrl: 'https://x:y@example.com',
        ).apiOrigin,
        isNull,
      );
    },
  );

  test(
    'POI categories and structured edits round trip without changing old keys',
    () async {
      final queue = await DiscoverySuggestionQueue.openDefault();
      for (final category in DiscoveryPoiCategory.values) {
        await queue.enqueue(
          category: category,
          name: 'Check',
          reason: 'Open today',
          point: point,
          targetId: 'cafe-1',
          action: DiscoverySuggestionAction.stillOpen,
          bikerTags: ['parking'],
          openingHours: 'Mo-Fr 9-5',
          observation: 'Rider report',
        );
      }
      final reopened = await DiscoverySuggestionQueue.openDefault();
      expect(
        reopened.drafts.map((item) => item.category),
        DiscoveryPoiCategory.values,
      );
      for (final draft in reopened.drafts) {
        expect(draft.targetFeatureId, 'cafe-1');
        expect(draft.targetId, 'cafe-1');
        expect(draft.toJson(), containsPair('action', 'still_open'));
        expect(draft.toJson(), containsPair('biker_tags', ['parking']));
        expect(draft.openingHours, 'Mo-Fr 9-5');
        expect(draft.observation, 'Rider report');
      }
      final legacy = DiscoverySuggestionDraft.fromJson(
        {
          ...reopened.drafts.first.toJson(),
          'category': 'mountain_pass',
          'action': 'remove',
        }..remove('biker_tags'),
      );
      expect(legacy.action, 'remove');
      expect(legacy.bikerTags, isEmpty);
      expect(legacy.category, MotorcycleDiscoveryCategory.mountainPass);
    },
  );

  test('keeps oldest draft beyond 25 and refuses overflow visibly', () async {
    final queue = await DiscoverySuggestionQueue.openDefault();
    for (var i = 0; i < DiscoverySuggestionQueue.maximumDrafts; i++) {
      await enqueue(queue, 'Stop $i');
    }
    await expectLater(enqueue(queue, 'Extra'), throwsStateError);
    final reopened = await DiscoverySuggestionQueue.openDefault();
    expect(reopened.drafts.length, DiscoverySuggestionQueue.maximumDrafts);
    expect(reopened.drafts.first.name, 'Stop 0');
  });

  test(
    'persists rejection, continues, and keeps receipts after a network error',
    () async {
      final queue = await DiscoverySuggestionQueue.openDefault();
      for (final name in ['Bad', 'Good', 'Offline']) {
        await enqueue(queue, name);
      }
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://relay.example/api/v1/discovery/suggestions',
        );
        final data = jsonDecode(request.body);
        expect(data.containsKey('status'), isFalse);
        return switch (data['name']) {
          'Bad' => http.Response('{"error":"Invalid target"}', 400),
          'Good' => http.Response('{}', 202),
          _ => throw http.ClientException('Network offline'),
        };
      });
      await expectLater(
        queue.sendAfterConfirmation(client: client, apiOrigin: relay),
        throwsA(isA<http.ClientException>()),
      );
      final reopened = await DiscoverySuggestionQueue.openDefault();
      expect(reopened.rejected.keys.single.name, 'Bad');
      expect(reopened.rejected.values.single, contains('Invalid target'));
      expect(reopened.drafts.single.name, 'Offline');
      final retry = MockClient((request) async {
        expect(jsonDecode(request.body)['name'], 'Offline');
        return http.Response('{}', 202);
      });
      expect(
        await reopened.sendAfterConfirmation(client: retry, apiOrigin: relay),
        1,
      );
      await reopened.discardRejected(reopened.rejected.keys.single);
      final finalQueue = await DiscoverySuggestionQueue.openDefault();
      expect(finalQueue.drafts, isEmpty);
      expect(finalQueue.rejected, isEmpty);
    },
  );

  for (final code in [408, 425, 429, 503]) {
    test('HTTP $code leaves queue pending', () async {
      final queue = await DiscoverySuggestionQueue.openDefault();
      await enqueue(queue, 'Retry');
      final client = MockClient((request) async => http.Response('', code));
      expect(
        await queue.sendAfterConfirmation(client: client, apiOrigin: relay),
        0,
      );
      expect(
        (await DiscoverySuggestionQueue.openDefault()).drafts.single.name,
        'Retry',
      );
      expect(queue.rejected, isEmpty);
    });
  }

  test(
    'a malformed entry neither erases nor blocks neighbouring drafts',
    () async {
      const key = 'ride-relay-discovery-suggestions-v1';
      final queue = await DiscoverySuggestionQueue.openDefault();
      final good = await enqueue(queue, 'Good');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode([
          {'category': 'future'},
          good.toJson(),
        ]),
      );
      final reopened = await DiscoverySuggestionQueue.openDefault();
      expect(reopened.unreadableCount, 1);
      expect(reopened.drafts.single.name, 'Good');
      expect(
        await reopened.sendAfterConfirmation(
          client: MockClient((_) async => http.Response('{}', 202)),
          apiOrigin: relay,
        ),
        1,
      );
      expect(jsonDecode(prefs.getString(key)!), [
        {'category': 'future'},
      ]);
    },
  );
}
