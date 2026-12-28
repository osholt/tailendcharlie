import 'dart:math' as math;

import '../domain/geo_point.dart';

class SolarTimes {
  const SolarTimes._({
    required this._point,
    required this.sunriseUtc,
    required this.sunsetUtc,
    required this.civilTwilightEndUtc,
    required this.isPolarDay,
    required this.isPolarNight,
  });

  final GeoPoint _point;
  final DateTime? sunriseUtc;
  final DateTime? sunsetUtc;
  final DateTime? civilTwilightEndUtc;
  final bool isPolarDay;
  final bool isPolarNight;

  /// Civil darkness, including before dawn. Polar night can still have twilight.
  bool isDarkAt(DateTime utc) =>
      SolarCalculator._altitude(_point, utc.toUtc()) <= -6;

  /// Signed interval to this day's sunset, or null if the sun never sets.
  Duration? timeUntilSunset(DateTime utc) => sunsetUtc?.difference(utc);
}

abstract final class SolarCalculator {
  static const _rad = math.pi / 180;
  static const _horizon = -0.833;

  // NOAA fractional year, equation of time (minutes) and declination (radians).
  // https://gml.noaa.gov/grad/solcalc/solareqns.PDF
  static ({double equation, double declination}) _position(DateTime utc) {
    final start = DateTime.utc(utc.year);
    final days = DateTime.utc(utc.year + 1).difference(start).inDays;
    final g =
        2 *
        math.pi /
        days *
        (utc.difference(start).inMilliseconds / Duration.millisecondsPerDay -
            .5);
    return (
      equation:
          229.18 *
          (.000075 +
              .001868 * math.cos(g) -
              .032077 * math.sin(g) -
              .014615 * math.cos(2 * g) -
              .040849 * math.sin(2 * g)),
      declination:
          .006918 -
          .399912 * math.cos(g) +
          .070257 * math.sin(g) -
          .006758 * math.cos(2 * g) +
          .000907 * math.sin(2 * g) -
          .002697 * math.cos(3 * g) +
          .00148 * math.sin(3 * g),
    );
  }

  static double _altitude(GeoPoint point, DateTime utc) {
    final position = _position(utc);
    final lat = point.latitude * _rad;
    final minutes =
        utc.millisecondsSinceEpoch % Duration.millisecondsPerDay / 60000;
    final hourAngle =
        ((minutes + position.equation) / 4 + point.longitude - 180) * _rad;
    final sine =
        math.sin(lat) * math.sin(position.declination) +
        math.cos(lat) * math.cos(position.declination) * math.cos(hourAngle);
    return math.asin(sine.clamp(-1, 1)) / _rad;
  }

  /// Solar day labelled by the supplied UTC calendar date. At longitudes
  /// near the date line, an event may fall on an adjacent UTC date.
  static SolarTimes forPoint(GeoPoint point, DateTime dateUtc) {
    final day = dateUtc.toUtc();
    final meanNoon = DateTime.utc(
      day.year,
      day.month,
      day.day,
      12,
    ).subtract(Duration(milliseconds: (point.longitude * 240000).round()));
    final noon = meanNoon.subtract(
      Duration(milliseconds: (_position(meanNoon).equation * 60000).round()),
    );
    const halfDay = Duration(hours: 12);
    final start = noon.subtract(halfDay);
    final end = noon.add(halfDay);

    // Solve each half separately so declination can change through the day
    // and the first/last polar sunrise need not have a matching sunset.
    DateTime? crossing(DateTime a, DateTime b, double altitude, bool rising) {
      if ((_altitude(point, a) < altitude) != rising ||
          (_altitude(point, b) < altitude) == rising) {
        return null;
      }
      while (b.difference(a).inMilliseconds > 1) {
        final middle = a.add(b.difference(a) ~/ 2);
        if ((_altitude(point, middle) < altitude) == rising) {
          a = middle;
        } else {
          b = middle;
        }
      }
      return b;
    }

    final sunrise = crossing(start, noon, _horizon, true);
    final sunset = crossing(noon, end, _horizon, false);
    final above = _altitude(point, noon) >= _horizon;
    return SolarTimes._(
      point: point,
      sunriseUtc: sunrise,
      sunsetUtc: sunset,
      civilTwilightEndUtc: crossing(noon, end, -6, false),
      isPolarDay: above && sunrise == null && sunset == null,
      isPolarNight:
          !above &&
          _altitude(point, start) < _horizon &&
          _altitude(point, end) < _horizon,
    );
  }
}

String formatSunsetEtaNote({
  required DateTime arrivalLocal,
  required SolarTimes solar,
  required bool use24Hour,
}) {
  if (solar.isPolarDay) return 'Midnight sun';
  if (solar.isPolarNight) return 'Polar night';
  final sunset = solar.sunsetUtc;
  if (sunset == null) return 'No sunset today';
  final local = arrivalLocal.isUtc ? sunset : sunset.toLocal();
  final hour = use24Hour
      ? local.hour.toString().padLeft(2, '0')
      : ((local.hour + 11) % 12 + 1).toString();
  final suffix = use24Hour ? '' : (local.hour < 12 ? ' am' : ' pm');
  final time = '$hour:${local.minute.toString().padLeft(2, '0')}$suffix';
  if (solar.isDarkAt(arrivalLocal)) return 'After dark (sunset $time)';
  if (!arrivalLocal.isBefore(sunset)) return 'After sunset ($time)';
  return 'Sunset $time';
}
