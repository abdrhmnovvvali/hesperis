import 'dart:math';

import 'zodiac.dart';

/// Low-precision lunar position and phase (±1–2°), good enough for sign
/// and phase display. Exact natal positions come from the backend.
class MoonCalculator {
  const MoonCalculator._();

  static const synodicMonth = 29.530588853;
  static final _j2000 = DateTime.utc(2000, 1, 1, 12);
  // Reference new moon: 2000-01-06 18:14 UTC.
  static final _refNewMoon = DateTime.utc(2000, 1, 6, 18, 14);

  static double _daysSince(DateTime from, DateTime utc) =>
      utc.difference(from).inSeconds / 86400;

  static double _rad(double deg) => deg * pi / 180;

  /// Geocentric ecliptic longitude of the Moon in degrees.
  static double longitude(DateTime utc) {
    final d = _daysSince(_j2000, utc);
    final l = 218.316 + 13.176396 * d;
    final m = 134.963 + 13.064993 * d;
    final mSun = 357.529 + 0.98560028 * d;
    final dElong = 297.850 + 12.190749 * d;
    final lon =
        l +
        6.289 * sin(_rad(m)) +
        1.274 * sin(_rad(2 * dElong - m)) +
        0.658 * sin(_rad(2 * dElong)) -
        0.186 * sin(_rad(mSun));
    return lon % 360;
  }

  static ZodiacSign sign(DateTime utc) =>
      ZodiacSign.fromLongitude(longitude(utc));

  /// Days since the last new moon (0 … 29.53).
  static double age(DateTime utc) {
    final days = _daysSince(_refNewMoon, utc) % synodicMonth;
    return days < 0 ? days + synodicMonth : days;
  }

  /// Illuminated fraction 0 … 1.
  static double illumination(DateTime utc) =>
      (1 - cos(2 * pi * age(utc) / synodicMonth)) / 2;

  static bool isWaxing(DateTime utc) => age(utc) < synodicMonth / 2;

  static MoonPhase phase(DateTime utc) {
    final a = age(utc) / synodicMonth;
    if (a < 0.0339 || a >= 0.9661) return MoonPhase.newMoon;
    if (a < 0.2161) return MoonPhase.waxingCrescent;
    if (a < 0.2839) return MoonPhase.firstQuarter;
    if (a < 0.4661) return MoonPhase.waxingGibbous;
    if (a < 0.5339) return MoonPhase.fullMoon;
    if (a < 0.7161) return MoonPhase.waningGibbous;
    if (a < 0.7839) return MoonPhase.lastQuarter;
    return MoonPhase.waningCrescent;
  }
}

enum MoonPhase {
  newMoon,
  waxingCrescent,
  firstQuarter,
  waxingGibbous,
  fullMoon,
  waningGibbous,
  lastQuarter,
  waningCrescent,
}
