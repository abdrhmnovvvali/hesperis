import 'package:hesperis/core/astro/cosmos/natal_chart.dart';
import 'package:hesperis/core/astro/cosmos/planets.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:flutter_test/flutter_test.dart';

double _sep(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

void main() {
  group('Sun', () {
    final dates = [
      DateTime.utc(1997, 11, 14, 12),
      DateTime.utc(1990, 3, 30, 12),
      DateTime.utc(1985, 7, 4, 12),
      DateTime.utc(2001, 1, 10, 12),
      DateTime.utc(2010, 5, 5, 12),
      DateTime.utc(1975, 9, 1, 12),
      DateTime.utc(2026, 11, 21, 12),
      DateTime.utc(1968, 12, 10, 12),
    ];
    for (final d in dates) {
      test('sign from longitude matches calendar sign on $d', () {
        final lon = PlanetCalculator.longitude(Planet.sun, d);
        expect(ZodiacSign.fromLongitude(lon), ZodiacSign.fromDate(d));
      });
    }

    test('near 0° at the March equinox', () {
      final lon = PlanetCalculator.sunLongitude(DateTime.utc(2024, 3, 20, 3));
      expect(_sep(lon, 0), lessThan(0.5));
    });
  });

  group('planets', () {
    test('known positions on 2000-01-01 (±3°)', () {
      final t = DateTime.utc(2000);
      // Reference values from published ephemerides.
      expect(
        _sep(PlanetCalculator.longitude(Planet.jupiter, t), 25.2),
        lessThan(3),
      );
      expect(
        _sep(PlanetCalculator.longitude(Planet.saturn, t), 40.4),
        lessThan(3),
      );
      expect(
        _sep(PlanetCalculator.longitude(Planet.mars, t), 327.9),
        lessThan(3),
      );
      expect(
        _sep(PlanetCalculator.longitude(Planet.uranus, t), 314.8),
        lessThan(3),
      );
      expect(
        _sep(PlanetCalculator.longitude(Planet.pluto, t), 251.4),
        lessThan(3),
      );
    });

    test('Mercury and Venus stay close to the Sun', () {
      for (var i = 0; i < 400; i += 7) {
        final t = DateTime.utc(2020).add(Duration(days: i));
        final sun = PlanetCalculator.sunLongitude(t);
        expect(
          _sep(PlanetCalculator.longitude(Planet.mercury, t), sun),
          lessThan(29),
        );
        expect(
          _sep(PlanetCalculator.longitude(Planet.venus, t), sun),
          lessThan(48),
        );
      }
    });

    test('Mercury retrograde periods', () {
      // 2024-04-01 → 04-25 and 2026-10-24 → 11-13 (published dates).
      expect(
        PlanetCalculator.isRetrograde(
          Planet.mercury,
          DateTime.utc(2024, 4, 10),
        ),
        isTrue,
      );
      expect(
        PlanetCalculator.isRetrograde(Planet.mercury, DateTime.utc(2026, 11)),
        isTrue,
      );
      expect(
        PlanetCalculator.isRetrograde(
          Planet.mercury,
          DateTime.utc(2026, 11, 21),
        ),
        isFalse,
      );
      final end = PlanetCalculator.retrogradeEnd(
        Planet.mercury,
        DateTime.utc(2026, 11),
      )!;
      expect(
        end.difference(DateTime.utc(2026, 11, 14)).inDays.abs(),
        lessThan(3),
      );
      expect(
        PlanetCalculator.isRetrograde(Planet.sun, DateTime.utc(2026)),
        isFalse,
      );
    });

    test('rulers', () {
      expect(Planet.rulerOf(ZodiacSign.scorpio), Planet.pluto);
      expect(Planet.rulerOf(ZodiacSign.leo), Planet.sun);
    });
  });

  group('aspects', () {
    test('detects aspects with orbs', () {
      expect(NatalChart.aspectBetween(10, 130)!.$1, AspectType.trine);
      expect(NatalChart.aspectBetween(350, 82)!.$1, AspectType.square);
      expect(NatalChart.aspectBetween(5, 183)!.$1, AspectType.opposition);
      expect(NatalChart.aspectBetween(100, 103)!.$1, AspectType.conjunction);
      expect(NatalChart.aspectBetween(0, 63)!.$1, AspectType.sextile);
      expect(NatalChart.aspectBetween(0, 45), isNull);
      expect(NatalChart.aspectBetween(0, 66), isNull);
    });

    test('findAspects sorts by orb and skips unrelated pairs', () {
      final list = NatalChart.findAspects({
        Planet.sun: 0,
        Planet.moon: 123,
        Planet.mars: 91,
        Planet.venus: 200,
      });
      expect(list.first.type, AspectType.square);
      expect(list.first.a, Planet.sun);
      expect(list.any((a) => a.type == AspectType.trine), isTrue);
    });

    test('chart has 10 bodies and element balance sums to 100', () {
      final chart = NatalChart.compute(DateTime.utc(1997, 11, 14, 9));
      expect(chart.positions, hasLength(10));
      expect(chart.of(Planet.sun).sign, ZodiacSign.scorpio);
      expect(chart.elementBalance.values.fold(0, (a, b) => a + b), 100);
      for (final p in chart.positions) {
        expect(p.degreeInSign, inInclusiveRange(0, 29));
      }
    });
  });
}
