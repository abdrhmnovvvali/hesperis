import 'package:equatable/equatable.dart';

import '../zodiac.dart';
import 'planets.dart';

/// Major Ptolemaic aspects with their exact angle and allowed orb.
enum AspectType {
  conjunction('☌', 0, 8),
  sextile('⚹', 60, 4),
  square('□', 90, 6),
  trine('△', 120, 6),
  opposition('☍', 180, 8);

  const AspectType(this.symbol, this.angle, this.orb);

  final String symbol;
  final double angle;
  final double orb;

  bool get harmonious => this == sextile || this == trine;
  bool get challenging => this == square || this == opposition;
}

class PlanetPosition extends Equatable {
  const PlanetPosition({
    required this.planet,
    required this.longitude,
    this.retrograde = false,
    this.house,
  });

  final Planet planet;

  /// Ecliptic longitude, 0 ≤ λ < 360.
  final double longitude;
  final bool retrograde;

  /// 1–12; only in server charts with birth time and place.
  final int? house;

  ZodiacSign get sign => ZodiacSign.fromLongitude(longitude);

  /// Whole degrees inside the sign (0–29).
  int get degreeInSign => (longitude % 30).floor();

  @override
  List<Object?> get props => [planet, longitude, retrograde, house];
}

/// A point on the ecliptic (ascendant, midheaven, house cusp).
class ChartPoint extends Equatable {
  const ChartPoint(this.longitude);

  /// 0 ≤ λ < 360.
  final double longitude;

  ZodiacSign get sign => ZodiacSign.fromLongitude(longitude);

  /// Whole degrees inside the sign (0–29).
  int get degreeInSign => (longitude % 30).floor();

  @override
  List<Object?> get props => [longitude];
}

class Aspect extends Equatable {
  const Aspect({
    required this.a,
    required this.b,
    required this.type,
    required this.orb,
  });

  final Planet a;
  final Planet b;
  final AspectType type;

  /// Distance from exact, in degrees.
  final double orb;

  @override
  List<Object?> get props => [a, b, type];
}

/// A natal chart: planet longitudes, aspects and element balance.
///
/// [NatalChart.compute] is the on-device approximation (offline fallback).
/// Charts from the backend ephemeris are [exact] and, when birth time and
/// place are known, also carry the [ascendant], [midheaven] and [houses].
class NatalChart extends Equatable {
  const NatalChart({
    required this.birth,
    required this.positions,
    required this.aspects,
    required this.timeKnown,
    this.exact = false,
    this.ascendant,
    this.midheaven,
    this.houses,
  });

  factory NatalChart.compute(DateTime birth, {bool timeKnown = true}) {
    final utc = birth.toUtc();
    final positions = [
      for (final p in Planet.values)
        PlanetPosition(
          planet: p,
          longitude: PlanetCalculator.longitude(p, utc),
          retrograde: PlanetCalculator.isRetrograde(p, utc),
        ),
    ];
    return NatalChart(
      birth: birth,
      positions: positions,
      aspects: findAspects({for (final p in positions) p.planet: p.longitude}),
      timeKnown: timeKnown,
    );
  }

  final DateTime birth;
  final List<PlanetPosition> positions;

  /// Sorted tightest orb first.
  final List<Aspect> aspects;

  /// False when the birth time is unknown (noon is assumed).
  final bool timeKnown;

  /// True for server (ephemeris) charts.
  final bool exact;

  final ChartPoint? ascendant;
  final ChartPoint? midheaven;

  /// Cusps of houses 1–12 in order; null without birth time and place.
  final List<ChartPoint>? houses;

  /// Planets in house [n] (1–12), empty when houses are unknown.
  List<PlanetPosition> inHouse(int n) =>
      positions.where((p) => p.house == n).toList();

  PlanetPosition of(Planet planet) =>
      positions.firstWhere((p) => p.planet == planet);

  /// Share of each element (0–100, sums to 100). Sun and Moon count
  /// double, as in common element-balance readings.
  Map<ZodiacElement, int> get elementBalance {
    final weights = {for (final e in ZodiacElement.values) e: 0};
    var total = 0;
    for (final p in positions) {
      final w = p.planet == Planet.sun || p.planet == Planet.moon ? 2 : 1;
      weights[p.sign.element] = weights[p.sign.element]! + w;
      total += w;
    }
    final result = <ZodiacElement, int>{
      for (final e in ZodiacElement.values)
        e: (weights[e]! * 100 / total).round(),
    };
    // Fix rounding so the bars always add up to 100.
    final diff = 100 - result.values.fold<int>(0, (a, b) => a + b);
    if (diff != 0) {
      final top = result.entries.reduce((a, b) => a.value >= b.value ? a : b);
      result[top.key] = top.value + diff;
    }
    return result;
  }

  /// Aspects between every pair of bodies in [longitudes].
  static List<Aspect> findAspects(Map<Planet, double> longitudes) {
    final planets = longitudes.keys.toList();
    final result = <Aspect>[];
    for (var i = 0; i < planets.length; i++) {
      for (var j = i + 1; j < planets.length; j++) {
        final type = aspectBetween(
          longitudes[planets[i]]!,
          longitudes[planets[j]]!,
        );
        if (type == null) continue;
        result.add(
          Aspect(a: planets[i], b: planets[j], type: type.$1, orb: type.$2),
        );
      }
    }
    result.sort((x, y) => x.orb.compareTo(y.orb));
    return result;
  }

  /// The aspect formed by two longitudes and its orb, if any.
  static (AspectType, double)? aspectBetween(double a, double b) {
    var sep = (a - b).abs() % 360;
    if (sep > 180) sep = 360 - sep;
    for (final type in AspectType.values) {
      final orb = (sep - type.angle).abs();
      if (orb <= type.orb) return (type, orb);
    }
    return null;
  }

  @override
  List<Object?> get props => [
    birth,
    positions,
    timeKnown,
    exact,
    ascendant,
    midheaven,
    houses,
  ];
}
