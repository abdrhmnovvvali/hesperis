import 'package:hesperis/core/astro/moon_calculator.dart';
import 'package:hesperis/core/astro/numerology.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/core/constants/locale_keys.dart';
import 'package:hesperis/cubits/today/today/today_cubit.dart';
import 'package:hesperis/cubits/today/today/today_message.dart';
import 'package:hesperis/data/models/content/tarot_card_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'today_fakes.dart';

void main() {
  final now = DateTime(2026, 11, 21, 19, 30);
  final today = DateTime(2026, 11, 21);
  final profile = UserProfileLocalModel(
    name: 'Nərmin',
    birthDate: DateTime(1997, 11, 14),
  );

  group('TodayMessage', () {
    test('combines phase, card and personal day keys', () {
      final card = fakeCard('major_17', 'Ulduz');
      final m = TodayMessage.compose(
        day: today,
        phase: MoonPhase.waxingGibbous,
        card: DrawnCard(card),
        personalDay: 7,
      );
      expect(m.templateKey, LocaleKeys.todayMsgTemplate);
      expect(m.phaseKey, LocaleKeys.todayMsgPhaseWaxingGibbous);
      expect(m.dayKey, LocaleKeys.todayMsgDay7);
      expect(m.cardName, 'Ulduz');
      expect([
        LocaleKeys.todayMsgCard1,
        LocaleKeys.todayMsgCard2,
        LocaleKeys.todayMsgCard3,
      ], contains(m.cardKey));

      final text = m.resolve((key) => '<$key|{card}|{phase}|{day}>');
      expect(text, contains('Ulduz'));
      expect(text, contains(LocaleKeys.todayMsgDay7));
    });

    test('reversed card and missing profile use fallbacks', () {
      final m = TodayMessage.compose(
        day: today,
        phase: MoonPhase.fullMoon,
        card: DrawnCard(fakeCard('x', 'X'), reversed: true),
      );
      expect(m.cardKey, LocaleKeys.todayMsgCardReversed);
      expect(m.dayKey, LocaleKeys.todayMsgDayNone);
    });

    test('no card uses the no-card template', () {
      final m = TodayMessage.compose(day: today, phase: MoonPhase.newMoon);
      expect(m.templateKey, LocaleKeys.todayMsgTemplateNoCard);
      expect(m.cardKey, isNull);
      expect(
        m.resolve(
          (k) => k == LocaleKeys.todayMsgTemplateNoCard ? '{phase}. {day}' : k,
        ),
        '${LocaleKeys.todayMsgPhaseNewMoon}. ${LocaleKeys.todayMsgDayNone}',
      );
    });

    test('rotation is stable per day and changes across days', () {
      expect(dayOfYear(DateTime(2026)), 1);
      expect(dayOfYear(DateTime(2026, 12, 31)), 365);
      expect(rotatingIndex(today, 7), rotatingIndex(now, 7));
      expect(
        rotatingIndex(today, 7),
        isNot(rotatingIndex(today.add(const Duration(days: 1)), 7)),
      );
    });
  });

  test('day parts', () {
    expect(TodayData.dayPartOf(DateTime(2026, 1, 1, 6)), DayPart.morning);
    expect(TodayData.dayPartOf(DateTime(2026, 1, 1, 12)), DayPart.afternoon);
    expect(TodayData.dayPartOf(DateTime(2026, 1, 1, 18)), DayPart.evening);
    expect(TodayData.dayPartOf(DateTime(2026, 1, 1, 23)), DayPart.night);
    expect(TodayData.dayPartOf(DateTime(2026, 1, 1, 3)), DayPart.night);
  });

  group('TodayCubit', () {
    final stores = TodayStores();
    setUp(stores.open);
    tearDown(stores.close);

    test('loads profile, sky, card, progress and streak', () async {
      final tarot = FakeTarot();
      await stores.activeDay(today.subtract(const Duration(days: 1)));
      await stores.progress.update(
        today,
        (p) => p.copyWith(mood: 3, cardId: 'major_00'),
      );
      final cubit = TodayCubit(
        MemoryProfile(profile),
        stores.progress,
        tarot,
        () => 'az',
        clock: () => now,
      );

      await cubit.load();
      final data = cubit.data!;

      expect(data.name, 'Nərmin');
      expect(data.sunSign, ZodiacSign.scorpio);
      expect(
        data.personalDay,
        Numerology.personalDay(profile.birthDate, today),
      );
      expect(data.phase, MoonCalculator.phase(now.toUtc()));
      // The card revealed today (in progress) wins over the computed one.
      expect(data.dailyCard?.card.id, 'major_00');
      expect(data.drawnCardName, 'Dəli');
      expect(data.progress.stepsDone, 2);
      expect(data.streak, 2);
      expect(data.dayPart, DayPart.evening);
      expect(data.affirmationIndex, inInclusiveRange(0, 6));
      expect(tarot.lastSeed, 'Nərmin');
      await cubit.close();
    });

    test('works without a profile and refreshes silently', () async {
      final cubit = TodayCubit(
        MemoryProfile(),
        stores.progress,
        FakeTarot(),
        () => 'en',
        clock: () => now,
      );
      await cubit.load();
      expect(cubit.data!.name, '');
      expect(cubit.data!.sunSign, isNull);
      expect(cubit.data!.personalDay, isNull);
      expect(cubit.data!.message.dayKey, LocaleKeys.todayMsgDayNone);

      final states = <BaseState<TodayData>>[];
      final sub = cubit.stream.listen(states.add);
      await stores.progress.update(today, (p) => p.copyWith(closed: true));
      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      expect(states.whereType<Loading<TodayData>>(), isEmpty);
      expect(cubit.data!.progress.closed, isTrue);
      await sub.cancel();
      await cubit.close();
    });
  });
}
