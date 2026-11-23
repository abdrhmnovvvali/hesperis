import 'package:hesperis/cubits/today/achievements/achievements_cubit.dart';
import 'package:hesperis/cubits/today/evening/evening_cubit.dart';
import 'package:hesperis/cubits/today/mood/mood_cubit.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'today_fakes.dart';

void main() {
  final now = DateTime(2026, 11, 21, 21, 15); // Saturday
  final today = DateTime(2026, 11, 21);
  final stores = TodayStores();

  setUp(stores.open);
  tearDown(stores.close);

  group('MoodCubit', () {
    test('needs a mood before saving, then persists everything', () async {
      final cubit = MoodCubit(stores.progress, clock: () => now);
      expect(cubit.state.canSave, isFalse);

      cubit
        ..pickMood(3)
        ..setEnergy(12)
        ..toggleTag('grateful')
        ..toggleTag('inspired')
        ..toggleTag('inspired')
        ..setNote('  sakit səhər ');
      expect(cubit.state.energy, 10);
      expect(cubit.state.tags, {'grateful'});

      await cubit.save();
      expect(cubit.state.saved, isTrue);
      final p = stores.progress.forDay(today);
      expect(p.mood, 3);
      expect(p.energy, 10);
      expect(p.moodTags, {'grateful'});
      expect(p.moodNote, 'sakit səhər');
      await cubit.close();
    });

    test('prefills today\'s saved check-in', () async {
      await stores.progress.update(
        today,
        (p) => p.copyWith(mood: 1, energy: 4, moodTags: {'lonely'}),
      );
      final cubit = MoodCubit(stores.progress, clock: () => now);
      expect(cubit.state.mood, 1);
      expect(cubit.state.energy, 4);
      expect(cubit.state.tags, {'lonely'});
      await cubit.close();
    });
  });

  group('EveningCubit', () {
    test('projected streak', () {
      final empty = DailyProgressModel(date: DailyProgressModel.keyFor(today));
      expect(
        EveningCubit.projectedStreakAfterClose(today: empty, currentStreak: 3),
        3,
      );
      expect(
        EveningCubit.projectedStreakAfterClose(
          today: empty.copyWith(mood: 2),
          currentStreak: 3,
        ),
        4,
      );
      expect(
        EveningCubit.projectedStreakAfterClose(
          today: empty.copyWith(mood: 2, cardId: 'x'),
          currentStreak: 5,
        ),
        5,
      );
    });

    test('reads intention, closes the day and writes the journal', () async {
      await stores.activeDay(today.subtract(const Duration(days: 1)));
      await stores.progress.update(today, (p) => p.copyWith(mood: 3));
      await stores.journal.save(
        JournalEntryModel(
          id: 'i1',
          type: JournalType.intention,
          body: 'Bu gün özümə qarşı səbirli olacağam.',
          createdAt: DateTime(2026, 11, 21, 8, 42),
        ),
      );
      final cubit = EveningCubit(
        stores.progress,
        stores.journal,
        clock: () => now,
      );
      expect(cubit.state.intention, 'Bu gün özümə qarşı səbirli olacağam.');
      expect(cubit.state.intentionAt?.hour, 8);
      expect(cubit.state.projectedStreak, 2);
      expect(cubit.state.canClose, isFalse);

      cubit
        ..setKept(IntentionKept.partly)
        ..setGratitude(0, 'Anamın səhər zəngi')
        ..setGratitude(2, '  ')
        ..setAnswer('Dünən, layihəni bitirəndə.');
      expect(cubit.state.canClose, isTrue);

      final streak = await cubit.closeDay(
        prompt: 'Son dəfə nə vaxt özünlə fəxr etdin?',
        gratitudeTitle: 'Minnətdarlıq',
      );
      expect(streak, 2);

      final p = stores.progress.forDay(today);
      expect(p.closed, isTrue);
      expect(p.gratitude, ['Anamın səhər zəngi']);
      expect(p.intentionKept, 'partly');
      expect(p.dailyAnswer, 'Dünən, layihəni bitirəndə.');

      final gratitude = stores.journal.entries(type: JournalType.gratitude);
      expect(gratitude, hasLength(1));
      expect(gratitude.single.body, contains('Anamın səhər zəngi'));
      expect(gratitude.single.mood, 3);
      final daily = stores.journal.entries(type: JournalType.daily).single;
      expect(daily.prompt, 'Son dəfə nə vaxt özünlə fəxr etdin?');

      // Closing again the same day updates instead of duplicating.
      await cubit.closeDay(prompt: 'q', gratitudeTitle: 't');
      expect(stores.journal.entries(type: JournalType.gratitude), hasLength(1));
      await cubit.close();
    });
  });

  group('AchievementsCubit', () {
    test('week statuses are Monday-first', () {
      final history = [
        for (var i = 6; i >= 0; i--)
          DailyProgressModel(
            date: DailyProgressModel.keyFor(today.subtract(Duration(days: i))),
          ),
      ];
      // Mark Monday 16 Nov as done.
      history[1] = history[1].copyWith(mood: 1, closed: true);
      expect(history[1].date, '2026-11-16');
      final week = AchievementsCubit.weekStatuses(today, history);
      expect(week, [
        WeekDayStatus.done,
        WeekDayStatus.missed,
        WeekDayStatus.missed,
        WeekDayStatus.missed,
        WeekDayStatus.missed,
        WeekDayStatus.today,
        WeekDayStatus.upcoming,
      ]);
    });

    test('badges earn at their thresholds', () {
      final badges = AchievementsCubit.badgesFor(
        const AchievementStats(
          activeDays: 29,
          longestStreak: 7,
          cardsDrawn: 3,
          gratitudeEntries: 9,
        ),
      );
      bool earned(String id) => badges.firstWhere((b) => b.id == id).earned;
      expect(badges, hasLength(12));
      expect(earned('first_step'), isTrue);
      expect(earned('moon_cycle'), isTrue);
      expect(earned('streak_7'), isTrue);
      expect(earned('streak_30'), isFalse);
      expect(earned('cards_22'), isFalse);
      expect(earned('gratitude_7'), isTrue);
      expect(badges.firstWhere((b) => b.id == 'cards_22').shown, 3);
    });

    test('load computes stats from progress and journal', () async {
      for (var i = 0; i < 3; i++) {
        await stores.activeDay(today.subtract(Duration(days: i)));
      }
      await stores.progress.update(
        today,
        (p) => p.copyWith(intentionDone: true, closed: true),
      );
      await stores.journal.save(
        JournalEntryModel(
          id: 'g',
          type: JournalType.gratitude,
          body: 'x',
          createdAt: now,
        ),
      );
      final cubit = AchievementsCubit(
        stores.progress,
        stores.journal,
        clock: () => now,
      );
      await cubit.load();
      final data = cubit.data!;
      expect(data.stats.currentStreak, 3);
      expect(data.stats.longestStreak, 3);
      expect(data.stats.cardsDrawn, 3);
      expect(data.stats.fullDays, 1);
      expect(data.stats.eveningCloses, 1);
      expect(data.stats.gratitudeEntries, 1);
      expect(data.freezesLeft, 2);
      expect(data.week[5], WeekDayStatus.done);
      expect(
        data.badges.where((b) => b.earned).map((b) => b.id),
        containsAll(['first_step', 'full_day']),
      );
      await cubit.close();
    });
  });
}
