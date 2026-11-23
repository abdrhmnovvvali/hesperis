import '../../../core/astro/cosmos/natal_chart.dart';
import '../../../core/astro/cosmos/planets.dart';

/// Shared JSON helpers for the `/astro/*` responses.
class AstroJson {
  const AstroJson._();

  static Planet? planet(Object? name) {
    for (final p in Planet.values) {
      if (p.name == name) return p;
    }
    return null;
  }

  static AspectType? aspectType(Object? name) {
    for (final t in AspectType.values) {
      if (t.name == name) return t;
    }
    return null;
  }

  static double number(Object? v) => (v as num).toDouble();

  static List<PlanetPosition> planets(List<dynamic>? json) => [
    for (final raw in json ?? const [])
      if (planet(raw['planet']) case final Planet p)
        PlanetPosition(
          planet: p,
          longitude: number(raw['longitude']),
          retrograde: raw['retrograde'] as bool? ?? false,
          house: (raw['house'] as num?)?.toInt(),
        ),
  ];

  /// Planet-to-planet aspects (points such as the ascendant are skipped),
  /// tightest orb first.
  static List<Aspect> aspects(List<dynamic>? json) {
    final result = <Aspect>[
      for (final raw in json ?? const [])
        if ((planet(raw['a']), planet(raw['b']), aspectType(raw['type'])) case (
          final Planet a,
          final Planet b,
          final AspectType type,
        ))
          Aspect(a: a, b: b, type: type, orb: number(raw['orb'])),
    ]..sort((x, y) => x.orb.compareTo(y.orb));
    return result;
  }

  static ChartPoint? point(Object? json) =>
      json is Map ? ChartPoint(number(json['longitude'])) : null;
}

/// Maps `POST /astro/natal` (and `GET /me/chart`) onto [NatalChart].
class NatalChartResponse {
  const NatalChartResponse._();

  /// [birth] is the local birth moment the chart was requested for.
  static NatalChart parse(Map<String, dynamic> json, DateTime birth) {
    final houses = json['houses'] as List<dynamic>?;
    final cusps = houses == null
        ? null
        : ([...houses]..sort(
                (a, b) => (a['house'] as num).compareTo(b['house'] as num),
              ))
              .map((h) => ChartPoint(AstroJson.number(h['longitude'])))
              .toList();
    final positions = AstroJson.planets(json['planets'] as List<dynamic>?);
    if (positions.length != Planet.values.length) {
      throw const FormatException('natal chart: missing planets');
    }
    return NatalChart(
      birth: birth,
      positions: positions,
      aspects: AstroJson.aspects(json['aspects'] as List<dynamic>?),
      timeKnown: json['timeKnown'] as bool? ?? false,
      exact: true,
      ascendant: AstroJson.point(json['ascendant']),
      midheaven: AstroJson.point(json['midheaven']),
      houses: cusps != null && cusps.length == 12 ? cusps : null,
    );
  }
}
