import 'package:flutter_test/flutter_test.dart';
import 'package:ride_relay/domain/geo_point.dart';
import 'package:ride_relay/services/solar_times.dart';

void main() {
  test('Greenwich summer solstice events, signed interval and rider copy', () {
    final day = DateTime.utc(2026, 6, 21);
    final solar = SolarCalculator.forPoint(
      const GeoPoint(latitude: 51.48, longitude: 0),
      day,
    );
    expect(solar.sunriseUtc!.difference(day).inMinutes, closeTo(223, 5));
    expect(solar.sunsetUtc!.difference(day).inMinutes, closeTo(1221, 5));
    expect(solar.civilTwilightEndUtc!.isAfter(solar.sunsetUtc!), isTrue);
    expect(solar.isDarkAt(day), isTrue);
    expect(solar.isDarkAt(solar.sunsetUtc!), isFalse);
    expect(
      solar.timeUntilSunset(solar.sunsetUtc!.add(const Duration(minutes: 1))),
      const Duration(minutes: -1),
    );
    expect(
      formatSunsetEtaNote(
        arrivalLocal: day.add(const Duration(hours: 14)),
        solar: solar,
        use24Hour: true,
      ),
      startsWith('Sunset 20:'),
    );
    expect(
      formatSunsetEtaNote(
        arrivalLocal: day.add(const Duration(hours: 22)),
        solar: solar,
        use24Hour: false,
      ),
      matches(r'^After dark \(sunset 8:\d\d pm\)$'),
    );
  });

  test('polar twilight, continuous darkness and midnight sun', () {
    const tromso = GeoPoint(latitude: 69.65, longitude: 18.96);
    final winter = DateTime.utc(2026, 12, 21, 11);
    final summer = DateTime.utc(2026, 6, 21);
    final night = SolarCalculator.forPoint(tromso, winter);
    expect(night.isPolarNight, isTrue);
    expect(night.isDarkAt(winter), isFalse);
    expect(night.civilTwilightEndUtc, isNotNull);
    expect(night.sunriseUtc, isNull);
    expect(night.sunsetUtc, isNull);
    final day = SolarCalculator.forPoint(tromso, summer);
    expect(day.isPolarDay, isTrue);
    expect(day.isDarkAt(summer), isFalse);
    expect(day.timeUntilSunset(summer), isNull);
    final south = SolarCalculator.forPoint(
      const GeoPoint(latitude: -90, longitude: 0),
      summer,
    );
    expect(south.isPolarNight, isTrue);
    expect(south.isDarkAt(summer), isTrue);
    expect(south.civilTwilightEndUtc, isNull);
  });

  test('date line events cross midnight in UTC', () {
    final date = DateTime.utc(2028, 2, 29);
    final east = SolarCalculator.forPoint(
      const GeoPoint(latitude: 0, longitude: 179),
      date,
    );
    final west = SolarCalculator.forPoint(
      const GeoPoint(latitude: 0, longitude: -179),
      date,
    );
    expect(east.sunriseUtc!.isBefore(date), isTrue);
    expect(west.sunsetUtc!.isAfter(date.add(const Duration(days: 1))), isTrue);
    expect(
      east.sunsetUtc!.difference(east.sunriseUtc!).inMinutes,
      closeTo(727, 3),
    );
  });
}
