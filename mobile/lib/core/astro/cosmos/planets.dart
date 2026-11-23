import 'dart:math';

import '../moon_calculator.dart';
import '../zodiac.dart';

/// The ten bodies of a natal chart.
enum Planet {
  sun('☉'),
  moon('☽'),
  mercury('☿'),
  venus('♀'),
  mars('♂'),
  jupiter('♃'),
  saturn('♄'),
  uranus('♅'),
  neptune('♆'),
  pluto('♇');

  const Planet(this._glyph);

  final String _glyph;

  /// Glyph forced to text presentation (no emoji).
  String get glyph => '$_glyph︎';

  /// Modern rulership of each sign.
  static Planet rulerOf(ZodiacSign sign) => switch (sign) {
    ZodiacSign.aries => mars,
    ZodiacSign.taurus => venus,
    ZodiacSign.gemini => mercury,
    ZodiacSign.cancer => moon,
    ZodiacSign.leo => sun,
    ZodiacSign.virgo => mercury,
    ZodiacSign.libra => venus,
    ZodiacSign.scorpio => pluto,
    ZodiacSign.sagittarius => jupiter,
    ZodiacSign.capricorn => saturn,
    ZodiacSign.aquarius => uranus,
    ZodiacSign.pisces => neptune,
  };
}

/// Low-precision geocentric ecliptic longitudes (tropical, equinox of
/// date) computed on device.
///
/// * Sun: the classic low-precision solar formula (±0.01°).
/// * Moon: `MoonCalculator` (±1–2°).
/// * Planets: JPL "Approximate Positions of the Planets" Keplerian mean
///   elements (table 1, valid 1800–2050), ±1° or better for sign display.
///
/// Exact natal positions (and houses) come from the backend ephemeris.
class PlanetCalculator {
  const PlanetCalculator._();

  static final _j2000 = DateTime.utc(2000, 1, 1, 12);

  static double _rad(double deg) => deg * pi / 180;
  static double _deg(double rad) => rad * 180 / pi;
  static double _norm(double deg) => (deg % 360 + 360) % 360;

  static double _days(DateTime utc) =>
      utc.toUtc().difference(_j2000).inSeconds / 86400;

  /// Longitude in degrees, 0 ≤ λ < 360 (0° = 0° Aries).
  static double longitude(Planet planet, DateTime utc) => switch (planet) {
    Planet.sun => sunLongitude(utc),
    Planet.moon => MoonCalculator.longitude(utc.toUtc()),
    _ => _geocentric(_elements[planet]!, utc),
  };

  static Map<Planet, double> longitudes(DateTime utc) => {
    for (final p in Planet.values) p: longitude(p, utc),
  };

  static double sunLongitude(DateTime utc) {
    final d = _days(utc);
    final l = 280.460 + 0.9856474 * d;
    final g = _rad(357.528 + 0.9856003 * d);
    return _norm(l + 1.915 * sin(g) + 0.020 * sin(2 * g));
  }

  /// True when the body moves backwards along the ecliptic at [utc].
  /// The Sun and Moon are never retrograde.
  static bool isRetrograde(Planet planet, DateTime utc) {
    if (planet == Planet.sun || planet == Planet.moon) return false;
    return dailyMotion(planet, utc) < 0;
  }

  /// Degrees per day (negative when retrograde).
  static double dailyMotion(Planet planet, DateTime utc) {
    final a = longitude(planet, utc.subtract(const Duration(hours: 12)));
    final b = longitude(planet, utc.add(const Duration(hours: 12)));
    return (b - a + 540) % 360 - 180;
  }

  /// First day after [from] on which [planet] is direct again, searching at
  /// most [maxDays]. Null if it is not retrograde or no end was found.
  static DateTime? retrogradeEnd(
    Planet planet,
    DateTime from, {
    int maxDays = 180,
  }) {
    if (!isRetrograde(planet, from)) return null;
    for (var i = 1; i <= maxDays; i++) {
      final day = from.add(Duration(days: i));
      if (!isRetrograde(planet, day)) return day;
    }
    return null;
  }

  /// First personal planet (Mercury, Venus, Mars) retrograde at [utc] and
  /// the day it turns direct, for the Cosmos banner.
  static (Planet, DateTime?)? activeRetrograde(DateTime utc) {
    for (final p in const [Planet.mercury, Planet.venus, Planet.mars]) {
      if (isRetrograde(p, utc)) return (p, retrogradeEnd(p, utc));
    }
    return null;
  }

  static double _geocentric(_Elements el, DateTime utc) {
    final t = _days(utc) / 36525;
    final p = el.helio(t);
    final e = _earth.helio(t);
    final lon = _deg(atan2(p.$2 - e.$2, p.$1 - e.$1));
    // J2000 ecliptic → equinox of date (general precession).
    return _norm(lon + 1.396971 * t);
  }

  static const _earth = _Elements(
    1.00000261,
    0.00000562,
    0.01671123,
    -0.00004392,
    -0.00001531,
    -0.01294668,
    100.46457166,
    35999.37244981,
    102.93768193,
    0.32327364,
    0,
    0,
  );

  static const _elements = <Planet, _Elements>{
    Planet.mercury: _Elements(
      0.38709927,
      0.00000037,
      0.20563593,
      0.00001906,
      7.00497902,
      -0.00594749,
      252.25032350,
      149472.67411175,
      77.45779628,
      0.16047689,
      48.33076593,
      -0.12534081,
    ),
    Planet.venus: _Elements(
      0.72333566,
      0.00000390,
      0.00677672,
      -0.00004107,
      3.39467605,
      -0.00078890,
      181.97909950,
      58517.81538729,
      131.60246718,
      0.00268329,
      76.67984255,
      -0.27769418,
    ),
    Planet.mars: _Elements(
      1.52371034,
      0.00001847,
      0.09339410,
      0.00007882,
      1.84969142,
      -0.00813131,
      -4.55343205,
      19140.30268499,
      -23.94362959,
      0.44441088,
      49.55953891,
      -0.29257343,
    ),
    Planet.jupiter: _Elements(
      5.20288700,
      -0.00011607,
      0.04838624,
      -0.00013253,
      1.30439695,
      -0.00183714,
      34.39644051,
      3034.74612775,
      14.72847983,
      0.21252668,
      100.47390909,
      0.20469106,
    ),
    Planet.saturn: _Elements(
      9.53667594,
      -0.00125060,
      0.05386179,
      -0.00050991,
      2.48599187,
      0.00193609,
      49.95424423,
      1222.49362201,
      92.59887831,
      -0.41897216,
      113.66242448,
      -0.28867794,
    ),
    Planet.uranus: _Elements(
      19.18916464,
      -0.00196176,
      0.04725744,
      -0.00004397,
      0.77263783,
      -0.00242939,
      313.23810451,
      428.48202785,
      170.95427630,
      0.40805281,
      74.01692503,
      0.04240589,
    ),
    Planet.neptune: _Elements(
      30.06992276,
      0.00026291,
      0.00859048,
      0.00005105,
      1.77004347,
      0.00035372,
      -55.12002969,
      218.45945325,
      44.96476227,
      -0.32241464,
      131.78422574,
      -0.00508664,
    ),
    Planet.pluto: _Elements(
      39.48211675,
      -0.00031596,
      0.24882730,
      0.00005170,
      17.14001206,
      0.00004818,
      238.92903833,
      145.20780515,
      224.06891629,
      -0.04062942,
      110.30393684,
      -0.01183482,
    ),
  };
}

/// Keplerian elements and their rates per Julian century (J2000 ecliptic).
class _Elements {
  const _Elements(
    this.a,
    this.aRate,
    this.e,
    this.eRate,
    this.i,
    this.iRate,
    this.l,
    this.lRate,
    this.peri,
    this.periRate,
    this.node,
    this.nodeRate,
  );

  final double a, aRate, e, eRate, i, iRate, l, lRate;
  final double peri, periRate, node, nodeRate;

  /// Heliocentric ecliptic (x, y) in AU at [t] centuries from J2000.
  (double, double) helio(double t) {
    double rad(double d) => d * pi / 180;
    final aa = a + aRate * t;
    final ee = e + eRate * t;
    final ii = rad(i + iRate * t);
    final ll = l + lRate * t;
    final w = peri + periRate * t;
    final om = node + nodeRate * t;
    final omega = rad(w - om);
    final bigOmega = rad(om);
    var m = (ll - w) % 360;
    if (m > 180) m -= 360;
    final mr = rad(m);
    var ecc = mr + ee * sin(mr);
    for (var k = 0; k < 8; k++) {
      ecc -= (ecc - ee * sin(ecc) - mr) / (1 - ee * cos(ecc));
    }
    final xp = aa * (cos(ecc) - ee);
    final yp = aa * sqrt(1 - ee * ee) * sin(ecc);
    final cw = cos(omega), sw = sin(omega);
    final co = cos(bigOmega), so = sin(bigOmega);
    final ci = cos(ii);
    final x = (cw * co - sw * so * ci) * xp + (-sw * co - cw * so * ci) * yp;
    final y = (cw * so + sw * co * ci) * xp + (-sw * so + cw * co * ci) * yp;
    return (x, y);
  }
}
