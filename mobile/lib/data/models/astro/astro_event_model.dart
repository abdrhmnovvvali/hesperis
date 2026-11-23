import 'package:equatable/equatable.dart';

import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/zodiac.dart';
import 'natal_chart_response.dart';

enum AstroEventType {
  newMoon,
  firstQuarter,
  fullMoon,
  lastQuarter,
  solarEclipse,
  lunarEclipse,
  ingress,
  stationRetrograde,
  stationDirect;

  bool get isLunation =>
      this == newMoon ||
      this == firstQuarter ||
      this == fullMoon ||
      this == lastQuarter;

  bool get isEclipse => this == solarEclipse || this == lunarEclipse;

  bool get isStation => this == stationRetrograde || this == stationDirect;
}

enum EclipseKind { penumbral, partial, annular, total }

/// One entry of `GET /astro/calendar`.
class AstroEventModel extends Equatable {
  const AstroEventModel({
    required this.type,
    required this.at,
    this.sign,
    this.planet,
    this.eclipseKind,
    this.retrograde = false,
  });

  /// Null for event types this app version doesn't know.
  static AstroEventModel? tryParse(Map<String, dynamic> json) {
    final type = _byName(AstroEventType.values, json['type']);
    if (type == null) return null;
    return AstroEventModel(
      type: type,
      at: DateTime.parse(json['at'] as String).toUtc(),
      sign: _byName(ZodiacSign.values, json['sign']),
      planet: AstroJson.planet(json['planet']),
      eclipseKind: _byName(EclipseKind.values, json['kind']),
      retrograde: json['retrograde'] as bool? ?? false,
    );
  }

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  final AstroEventType type;

  /// Exact instant, UTC. Use `toLocal()` for display.
  final DateTime at;
  final ZodiacSign? sign;

  /// Ingresses and stations.
  final Planet? planet;

  /// Eclipses.
  final EclipseKind? eclipseKind;

  /// Ingresses: the planet entered the sign moving backwards.
  final bool retrograde;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'at': at.toIso8601String(),
    'sign': ?sign?.name,
    'planet': ?planet?.name,
    'kind': ?eclipseKind?.name,
    'retrograde': retrograde,
  };

  @override
  List<Object?> get props => [type, at, sign, planet, eclipseKind, retrograde];
}
