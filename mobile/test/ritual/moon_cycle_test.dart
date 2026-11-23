import 'package:hesperis/data/data_sources/local/ritual/moon_cycle.dart';
import 'package:hesperis/presentation/pages/ritual/widgets/ritual_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Matcher near(DateTime expected, {int hours = 3}) => predicate<DateTime>(
    (d) => d.difference(expected).inMinutes.abs() <= hours * 60,
    'within ${hours}h of $expected',
  );

  // Published times (UTC).
  final newMoonApr = DateTime.utc(2024, 4, 8, 18, 21);
  final fullMoonApr = DateTime.utc(2024, 4, 23, 23, 49);
  final newMoonNov26 = DateTime.utc(2026, 11, 9, 7, 2);
  final fullMoonNov26 = DateTime.utc(2026, 11, 24, 14, 53);

  group('MoonCycle', () {
    test('next full moon after 2024-04-15 is 2024-04-23', () {
      expect(
        MoonCycle.nextFullMoon(DateTime.utc(2024, 4, 15)),
        near(fullMoonApr),
      );
    });

    test('previous new moon before 2024-04-15 is 2024-04-08', () {
      expect(
        MoonCycle.previousNewMoon(DateTime.utc(2024, 4, 15)),
        near(newMoonApr),
      );
    });

    test('next new moon from just before it', () {
      expect(MoonCycle.nextNewMoon(DateTime.utc(2024, 4, 8)), near(newMoonApr));
    });

    test('previous full moon the day after it', () {
      expect(
        MoonCycle.previousFullMoon(DateTime.utc(2024, 4, 24, 12)),
        near(fullMoonApr),
      );
    });

    test('next is strictly after, previous is not after', () {
      final from = DateTime.utc(2024, 4, 24, 1);
      expect(MoonCycle.nextFullMoon(from).isAfter(from), isTrue);
      expect(
        MoonCycle.nextFullMoon(from),
        near(fullMoonApr.add(const Duration(days: 29, hours: 12)), hours: 16),
      );
      expect(MoonCycle.previousNewMoon(from).isAfter(from), isFalse);
    });

    test('November 2026 events match the design dates', () {
      final now = DateTime.utc(2026, 11, 21);
      expect(MoonCycle.previousNewMoon(now), near(newMoonNov26));
      expect(MoonCycle.nextFullMoon(now), near(fullMoonNov26));
      expect(
        MoonCycle.nextNewMoon(now),
        near(DateTime.utc(2026, 12, 9, 0, 52), hours: 4),
      );
    });

    test('eventsInMonth lists one new and one full moon in April 2024', () {
      final events = MoonCycle.eventsInMonth(2024, 4);
      expect(events.where((e) => e.isFull).length, 1);
      expect(events.where((e) => !e.isFull).length, 1);
      for (final e in events) {
        final local = e.utc.toLocal();
        expect((local.year, local.month), (2024, 4));
      }
    });

    test('ritualFullMoon keeps a recent full moon, else the next one', () {
      expect(
        MoonCycle.ritualFullMoon(DateTime.utc(2024, 4, 25)),
        near(fullMoonApr),
      );
      expect(
        MoonCycle.ritualFullMoon(DateTime.utc(2024, 4, 15)),
        near(fullMoonApr),
      );
      expect(
        MoonCycle.ritualFullMoon(DateTime.utc(2024, 5, 2))
            .isAfter(DateTime.utc(2024, 5, 2)),
        isTrue,
      );
    });

    test('daysBetween counts calendar days', () {
      expect(
        MoonCycle.daysBetween(
          DateTime(2026, 11, 21, 23),
          DateTime(2026, 11, 24, 1),
        ),
        3,
      );
    });
  });

  test('Azerbaijani ordinals follow vowel harmony', () {
    final cases = {
      1: '1-ci',
      2: '2-ci',
      3: '3-cü',
      4: '4-cü',
      5: '5-ci',
      6: '6-cı',
      9: '9-cu',
      10: '10-cu',
      21: '21-ci',
      40: '40-cı',
      55: '55-ci',
      100: '100-cü',
    };
    cases.forEach((n, expected) => expect(RitualFormat.azOrdinal(n), expected));
  });
}
