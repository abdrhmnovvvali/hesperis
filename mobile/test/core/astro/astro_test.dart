import 'package:hesperis/core/astro/moon_calculator.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ZodiacSign.fromDate', () {
    final cases = {
      DateTime(1997, 11, 14): ZodiacSign.scorpio,
      DateTime(2000, 1, 2): ZodiacSign.capricorn,
      DateTime(2000, 1, 19): ZodiacSign.capricorn,
      DateTime(2000, 1, 20): ZodiacSign.aquarius,
      DateTime(2000, 3, 21): ZodiacSign.aries,
      DateTime(2000, 7, 23): ZodiacSign.leo,
      DateTime(2000, 12, 21): ZodiacSign.sagittarius,
      DateTime(2000, 12, 22): ZodiacSign.capricorn,
    };
    cases.forEach((date, sign) {
      test(
        '$date → ${sign.name}',
        () => expect(ZodiacSign.fromDate(date), sign),
      );
    });
  });

  group('MoonCalculator', () {
    test('known full moon 2024-04-23 is ~fully lit', () {
      expect(
        MoonCalculator.illumination(DateTime.utc(2024, 4, 23, 23, 49)),
        greaterThan(0.97),
      );
      expect(
        MoonCalculator.phase(DateTime.utc(2024, 4, 23, 23, 49)),
        MoonPhase.fullMoon,
      );
    });

    test('known new moon 2024-04-08 is ~dark', () {
      expect(
        MoonCalculator.illumination(DateTime.utc(2024, 4, 8, 18, 21)),
        lessThan(0.03),
      );
    });

    test('moon on 2024-04-23 full moon is in Scorpio', () {
      expect(
        MoonCalculator.sign(DateTime.utc(2024, 4, 23, 23, 49)),
        ZodiacSign.scorpio,
      );
    });
  });
}
