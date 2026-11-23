import 'package:equatable/equatable.dart';

import '../../../core/astro/cosmos/natal_chart.dart';
import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/moon_calculator.dart';
import '../../../core/astro/zodiac.dart';
import 'natal_chart_response.dart';

/// The sky at one instant from `GET /astro/sky`.
class SkyModel extends Equatable {
  const SkyModel({
    required this.at,
    required this.planets,
    required this.moonPhase,
    required this.moonIllumination,
    required this.moonSign,
    required this.retrogrades,
    required this.aspects,
  });

  factory SkyModel.fromJson(Map<String, dynamic> json) {
    final moon = json['moon'] as Map<String, dynamic>;
    return SkyModel(
      at: DateTime.parse(json['at'] as String),
      planets: AstroJson.planets(json['planets'] as List<dynamic>?),
      moonPhase: MoonPhase.values.byName(moon['phase'] as String),
      moonIllumination: AstroJson.number(moon['illumination']),
      moonSign: ZodiacSign.values.byName(moon['sign'] as String),
      retrogrades: [
        for (final r in json['retrogrades'] as List<dynamic>? ?? const [])
          ?AstroJson.planet(r),
      ],
      aspects: AstroJson.aspects(json['aspects'] as List<dynamic>?),
    );
  }

  /// UTC.
  final DateTime at;
  final List<PlanetPosition> planets;
  final MoonPhase moonPhase;

  /// 0–1.
  final double moonIllumination;
  final ZodiacSign moonSign;
  final List<Planet> retrogrades;

  /// Tightest orb first.
  final List<Aspect> aspects;

  PlanetPosition? of(Planet planet) {
    for (final p in planets) {
      if (p.planet == planet) return p;
    }
    return null;
  }

  @override
  List<Object?> get props => [at, planets, retrogrades];
}
