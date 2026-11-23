import 'package:flutter_test/flutter_test.dart';
import 'package:hesperis/core/astro/cosmos/planets.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/cubits/ritual/moon_calendar/moon_calendar_cubit.dart';
import 'package:hesperis/data/models/astro/astro_event_model.dart';

AstroEventModel _ingress(String at, ZodiacSign sign) => AstroEventModel(
  type: AstroEventType.ingress,
  at: DateTime.parse(at),
  planet: Planet.moon,
  sign: sign,
);

void main() {
  final day = DateTime(2026, 11, 22);
  MoonCalendarState state(List<AstroEventModel> ingresses) => MoonCalendarState(
    month: DateTime(2026, 11),
    selected: day,
    today: day,
    events: const [],
    moonIngresses: ingresses,
  );

  test('day card uses the last server Moon ingress before local noon', () {
    final s = state([
      _ingress('2026-11-19T10:00:00Z', ZodiacSign.aries),
      _ingress('2026-11-21T20:00:00Z', ZodiacSign.taurus),
      _ingress('2026-11-24T08:00:00Z', ZodiacSign.gemini),
    ]);
    expect(s.moonSignOn(day), ZodiacSign.taurus);
    expect(s.moonSignOn(DateTime(2026, 11, 20)), ZodiacSign.aries);
  });

  test('no server ingresses → null (on-device fallback)', () {
    expect(state(const []).moonSignOn(day), isNull);
    // Before the first known ingress the sign is unknown too.
    expect(
      state([_ingress('2026-11-21T20:00:00Z', ZodiacSign.taurus)])
          .moonSignOn(DateTime(2026, 11, 10)),
      isNull,
    );
  });
}
