import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/auto_day_night_policy.dart';

const _london = GeoPoint(latitude: 51.5, longitude: -0.12);
const _day = MapBrightnessPreference.day;
const _night = MapBrightnessPreference.night;

void main() {
  group('solar elevation', () {
    double elevation(GeoPoint point, DateTime utc) =>
        AutoDayNightEvaluator.solarElevationDegrees(point, utc);

    test('matches the height of the noon sun at the solstices', () {
      // 90 - latitude +/- 23.44.
      expect(
        elevation(_london, DateTime.utc(2026, 6, 21, 12, 2)),
        closeTo(61.94, 0.3),
      );
      expect(
        elevation(_london, DateTime.utc(2026, 12, 21, 11, 59)),
        closeTo(15.06, 0.3),
      );
    });

    test('puts the sun overhead on the equator at the equinox', () {
      const nullIsland = GeoPoint(latitude: 0, longitude: 0);
      expect(
        elevation(nullIsland, DateTime.utc(2026, 3, 20, 12, 7)),
        greaterThan(89),
      );
    });

    test('follows longitude and works inside the polar circle', () {
      const sydney = GeoPoint(latitude: -33.87, longitude: 151.21);
      expect(elevation(sydney, DateTime.utc(2026, 1, 10, 2)), greaterThan(70));
      expect(elevation(sydney, DateTime.utc(2026, 1, 10, 14)), lessThan(-20));
      const tromso = GeoPoint(latitude: 69.65, longitude: 18.96);
      expect(elevation(tromso, DateTime.utc(2026, 6, 21, 23)), greaterThan(0));
      expect(elevation(tromso, DateTime.utc(2026, 12, 21, 11)), lessThan(0));
    });
  });

  group('AutoDayNightEvaluator', () {
    final noon = DateTime.utc(2026, 6, 1, 12);
    late AutoDayNightEvaluator evaluator;

    setUp(() => evaluator = AutoDayNightEvaluator());

    MapBrightnessPreference at(num seconds, double? lux, {DateTime? from}) =>
        evaluator.evaluate(
          position: _london,
          utc: (from ?? noon).add(
            Duration(milliseconds: (seconds * 1000).round()),
          ),
          ambientLux: lux,
        );

    test('changes once at dusk and once at dawn', () {
      final changes = <(MapBrightnessPreference, DateTime)>[];
      MapBrightnessPreference? last;
      for (var minute = 0; minute < 24 * 60; minute++) {
        final utc = noon.add(Duration(minutes: minute));
        final now = evaluator.evaluate(position: _london, utc: utc);
        if (now != last) changes.add((last = now, utc));
      }
      expect(changes.map((change) => change.$1), [_day, _night, _day]);
      // London, 1 June: sunset 20:08 UTC and sunrise 03:49 UTC.
      final sunset = DateTime.utc(2026, 6, 1, 20, 8);
      final sunrise = DateTime.utc(2026, 6, 2, 3, 49);
      expect(changes[1].$2.difference(sunset).inMinutes.abs(), lessThan(5));
      // Later than sunrise by design: the sun has to clear the horizon.
      final dawnDelay = changes[2].$2.difference(sunrise).inMinutes;
      expect(dawnDelay, inInclusiveRange(0, 15));
    });

    test('goes dark after 1.5 s in a tunnel, and light 3 s after it', () {
      expect(at(0, 20000), _day);
      expect(at(1, 5), _day);
      expect(at(2.4, 5), _day);
      expect(at(2.5, 5), _night);
      expect(evaluator.inTunnel, isTrue);
      expect(at(3, 5000), _night);
      expect(at(5.9, 5000), _night);
      expect(at(6, 5000), _day);
    });

    test('ignores bridges, trees and lamps inside a tunnel', () {
      for (var i = 0; i < 20; i++) {
        expect(at(i * 2, 5), _day);
        expect(at(i * 2 + 1, 8000), _day);
      }
      at(50, 5);
      expect(at(52, 5), _night);
      for (var i = 0; i < 10; i++) {
        expect(at(53 + i * 2, 200), _night);
        expect(at(54 + i * 2, 40), _night);
      }
    });

    test('neither threshold is met by a reading exactly on it', () {
      at(0, 15);
      expect(at(4, 15), _day);
      at(5, 5);
      expect(at(7, 5), _night);
      at(8, 60);
      expect(at(12, 60), _night);
    });

    test('light at night does not bring the day map back', () {
      final midnight = DateTime.utc(2026, 6, 2);
      expect(at(0, 500, from: midnight), _night);
      expect(at(4, 500, from: midnight), _night);
    });

    test('two bridges either side of a silence are not one tunnel', () {
      at(0, 5);
      expect(at(30, 5), _day);
      expect(at(31.5, 5), _night);
    });

    test('a missed reading changes nothing, a dead sensor gives up', () {
      at(0, 5);
      expect(at(2, 5), _night);
      expect(at(4, null), _night);
      expect(at(5, double.nan), _night);
      expect(at(8, null), _day);
      expect(evaluator.inTunnel, isFalse);
    });

    test('reset forgets a tunnel', () {
      at(0, 5);
      expect(at(2, 5), _night);
      evaluator.reset();
      expect(at(3, 5), _day);
    });
  });
}
