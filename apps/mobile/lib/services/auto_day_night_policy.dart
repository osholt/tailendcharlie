import 'dart:math' as math;

import '../domain/geo_point.dart';

/// Which of the two map palettes to draw.
enum MapBrightnessPreference { day, night }

/// Decides between the day and night map from the sun and, where the phone has
/// a light sensor, from being in a tunnel.
///
/// Holds state, because both answers depend on what was said last: a map that
/// flips under every bridge and tree is worse than one that is briefly the wrong
/// shade. Call [evaluate] about once a second while riding, passing the latest
/// light reading each time.
class AutoDayNightEvaluator {
  /// The sun's upper edge is on the horizon, allowing for refraction. The
  /// sun-based map style changes at the same point.
  static const nightBelowElevationDegrees = -0.833;

  /// Night does not turn back into day until the sun is properly up.
  static const dayAboveElevationDegrees = 0.0;

  static const tunnelEntryLux = 15.0;
  static const tunnelExitLux = 60.0;
  static const tunnelEntryDwell = Duration(milliseconds: 1500);
  static const tunnelExitDwell = Duration(seconds: 3);

  /// Two readings further apart than this say nothing about the time between
  /// them, and a sensor quiet for this long is not relied on.
  static const luxStaleAfter = Duration(seconds: 5);

  bool? _sunIsUp;
  bool _inTunnel = false;

  /// When the light first crossed the threshold that would change [_inTunnel].
  DateTime? _crossingSince;
  DateTime? _lastLuxAt;

  bool get inTunnel => _inTunnel;

  MapBrightnessPreference evaluate({
    required GeoPoint position,
    required DateTime utc,
    double? ambientLux,
  }) {
    final now = utc.toUtc();
    final elevation = solarElevationDegrees(position, now);
    _sunIsUp = switch (_sunIsUp) {
      true => elevation >= nightBelowElevationDegrees,
      false => elevation > dayAboveElevationDegrees,
      null => elevation > nightBelowElevationDegrees,
    };
    _updateTunnel(now, ambientLux);
    return _sunIsUp! && !_inTunnel
        ? MapBrightnessPreference.day
        : MapBrightnessPreference.night;
  }

  void reset() {
    _sunIsUp = null;
    _inTunnel = false;
    _crossingSince = null;
    _lastLuxAt = null;
  }

  void _updateTunnel(DateTime now, double? lux) {
    final lastLuxAt = _lastLuxAt;
    final gap = lastLuxAt == null ? null : now.difference(lastLuxAt);
    // A clock set back is as unusable as a long silence.
    final stale = gap != null && (gap.isNegative || gap > luxStaleAfter);
    if (lux == null || !lux.isFinite || lux < 0) {
      if (stale) {
        _inTunnel = false;
        _crossingSince = null;
        _lastLuxAt = null;
      }
      return;
    }
    _lastLuxAt = now;
    if (stale) _crossingSince = null;

    final crossed = _inTunnel ? lux > tunnelExitLux : lux < tunnelEntryLux;
    if (!crossed) {
      _crossingSince = null;
      return;
    }
    final since = _crossingSince ??= now;
    if (now.difference(since) >=
        (_inTunnel ? tunnelExitDwell : tunnelEntryDwell)) {
      _inTunnel = !_inTunnel;
      _crossingSince = null;
    }
  }

  /// The height of the sun's centre above the horizon, without refraction.
  ///
  /// NOAA's low-precision solar equations, including the equation of time: good
  /// to a fraction of a degree, which is a minute or two of dusk in Britain.
  static double solarElevationDegrees(GeoPoint position, DateTime utc) {
    final now = utc.toUtc();
    final dayOfYear = now.difference(DateTime.utc(now.year)).inDays;
    final minutes = now.hour * 60 + now.minute + now.second / 60;
    final yearAngle =
        2 * math.pi / 365 * (dayOfYear + (minutes / 60 - 12) / 24);
    final equationOfTimeMinutes =
        229.18 *
        (0.000075 +
            0.001868 * math.cos(yearAngle) -
            0.032077 * math.sin(yearAngle) -
            0.014615 * math.cos(2 * yearAngle) -
            0.040849 * math.sin(2 * yearAngle));
    final declination =
        0.006918 -
        0.399912 * math.cos(yearAngle) +
        0.070257 * math.sin(yearAngle) -
        0.006758 * math.cos(2 * yearAngle) +
        0.000907 * math.sin(2 * yearAngle) -
        0.002697 * math.cos(3 * yearAngle) +
        0.00148 * math.sin(3 * yearAngle);
    final solarMinutes =
        minutes + equationOfTimeMinutes + 4 * position.longitude;
    final hourAngle = (solarMinutes / 4 - 180) * math.pi / 180;
    final latitude = position.latitude * math.pi / 180;
    final sine =
        math.sin(latitude) * math.sin(declination) +
        math.cos(latitude) * math.cos(declination) * math.cos(hourAngle);
    return math.asin(sine.clamp(-1.0, 1.0)) * 180 / math.pi;
  }
}
