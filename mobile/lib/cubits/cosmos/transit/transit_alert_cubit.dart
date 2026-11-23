import 'package:equatable/equatable.dart';

import '../../../core/astro/cosmos/natal_chart.dart';
import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/zodiac.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/models/astro/astro_event_model.dart';
import '../../../data/models/astro/sky_model.dart';

enum TransitAlertKind {
  /// A personal planet is retrograde (`date` = when it turns direct).
  retrograde,

  /// A planet changes sign around now (`date` = the exact moment).
  ingress,

  /// A tight aspect between personal planets (`aspect`).
  aspect,

  /// Where `planet` is now (quiet sky).
  planetIn,
}

/// The one sky event the Cosmos tab warns about.
class TransitAlert extends Equatable {
  const TransitAlert({
    required this.kind,
    required this.planet,
    this.sign,
    this.date,
    this.aspect,
  });

  final TransitAlertKind kind;
  final Planet planet;
  final ZodiacSign? sign;

  /// UTC.
  final DateTime? date;
  final Aspect? aspect;

  @override
  List<Object?> get props => [kind, planet, sign, date, aspect];
}

/// Picks the Cosmos banner from `GET /astro/sky` (+ the calendar for
/// retrograde ends and ingresses). Offline it falls back to the on-device
/// retrograde check; null means "nothing to warn about" and the page shows
/// the horoscope's transit instead.
class TransitAlertCubit extends BaseCubit<TransitAlert?> {
  TransitAlertCubit(this._astro, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AstroContract _astro;
  final DateTime Function() _now;

  /// Personal planets, most noticeable first.
  static const personal = [Planet.mercury, Planet.venus, Planet.mars];
  static const _ingressPlanets = [
    Planet.sun,
    Planet.mercury,
    Planet.venus,
    Planet.mars,
  ];
  static const _ingressWindow = Duration(days: 3);
  static const _maxAspectOrb = 1.5;

  Future<void> load() => run(_build, requiresNetwork: false);

  Future<TransitAlert?> _build() async {
    final utc = _now().toUtc();
    final sky = await _astro.sky(utc);
    if (sky == null) return offline(utc);
    // Previous month (ingress just before the 1st) … two months ahead
    // (Mars retrogrades last ~2.5 months).
    final months = await Future.wait([
      for (var i = -1; i <= 2; i++) _astro.calendar(utc.year, utc.month + i),
    ]);
    final events = [for (final m in months) ...?m]
      ..sort((a, b) => a.at.compareTo(b.at));
    return pick(sky, events, utc);
  }

  /// On-device fallback: a personal-planet retrograde, if any.
  static TransitAlert? offline(DateTime utc) {
    final retro = PlanetCalculator.activeRetrograde(utc);
    if (retro == null) return null;
    return TransitAlert(
      kind: TransitAlertKind.retrograde,
      planet: retro.$1,
      date: retro.$2,
    );
  }

  /// The most notable event: retrograde personal planet → ingress within
  /// ±3 days → tight personal aspect → Venus' sign.
  static TransitAlert pick(
    SkyModel sky,
    List<AstroEventModel> events,
    DateTime utc,
  ) {
    for (final p in personal) {
      if (!sky.retrogrades.contains(p)) continue;
      final end = events
          .where(
            (e) =>
                e.type == AstroEventType.stationDirect &&
                e.planet == p &&
                e.at.isAfter(utc),
          )
          .firstOrNull;
      return TransitAlert(
        kind: TransitAlertKind.retrograde,
        planet: p,
        sign: sky.of(p)?.sign,
        date: end?.at,
      );
    }

    AstroEventModel? ingress;
    for (final e in events) {
      if (e.type != AstroEventType.ingress ||
          !_ingressPlanets.contains(e.planet) ||
          e.sign == null ||
          e.at.difference(utc).abs() > _ingressWindow) {
        continue;
      }
      if (ingress == null ||
          e.at.difference(utc).abs() < ingress.at.difference(utc).abs()) {
        ingress = e;
      }
    }
    if (ingress != null) {
      return TransitAlert(
        kind: TransitAlertKind.ingress,
        planet: ingress.planet!,
        sign: ingress.sign,
        date: ingress.at,
      );
    }

    for (final a in sky.aspects) {
      if (a.orb > _maxAspectOrb) break;
      if (_ingressPlanets.contains(a.a) && _ingressPlanets.contains(a.b)) {
        return TransitAlert(
          kind: TransitAlertKind.aspect,
          planet: a.a,
          aspect: a,
        );
      }
    }

    return TransitAlert(
      kind: TransitAlertKind.planetIn,
      planet: Planet.venus,
      sign: sky.of(Planet.venus)?.sign,
    );
  }
}
