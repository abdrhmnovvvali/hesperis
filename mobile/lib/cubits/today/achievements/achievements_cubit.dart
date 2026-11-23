import 'package:equatable/equatable.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/models/local/daily_progress_model.dart';
import '../../../data/models/local/journal_entry_model.dart';

enum WeekDayStatus { done, today, missed, upcoming }

/// Counters the badges are computed from.
class AchievementStats extends Equatable {
  const AchievementStats({
    this.activeDays = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.cardsDrawn = 0,
    this.intentionSessions = 0,
    this.gratitudeEntries = 0,
    this.moodCheckins = 0,
    this.fullDays = 0,
    this.eveningCloses = 0,
    this.journalEntries = 0,
  });

  final int activeDays;
  final int currentStreak;
  final int longestStreak;
  final int cardsDrawn;
  final int intentionSessions;
  final int gratitudeEntries;
  final int moodCheckins;
  final int fullDays;
  final int eveningCloses;
  final int journalEntries;

  @override
  List<Object?> get props => [
    activeDays,
    currentStreak,
    longestStreak,
    cardsDrawn,
    intentionSessions,
    gratitudeEntries,
    moodCheckins,
    fullDays,
    eveningCloses,
    journalEntries,
  ];
}

/// One badge. Name key: `today_badge_<id>`.
class AchievementBadge extends Equatable {
  const AchievementBadge({
    required this.id,
    required this.value,
    required this.target,
  });

  final String id;
  final int value;
  final int target;

  bool get earned => value >= target;

  /// Progress shown on locked badges, capped at [target].
  int get shown => value > target ? target : value;

  @override
  List<Object?> get props => [id, value, target];
}

class AchievementsData extends Equatable {
  const AchievementsData({
    required this.stats,
    required this.week,
    required this.badges,
    required this.freezesLeft,
  });

  final AchievementStats stats;

  /// Monday … Sunday of the current week.
  final List<WeekDayStatus> week;
  final List<AchievementBadge> badges;
  final int freezesLeft;

  int get earnedCount => badges.where((b) => b.earned).length;

  @override
  List<Object?> get props => [stats, week, badges, freezesLeft];
}

class AchievementsCubit extends BaseCubit<AchievementsData> {
  AchievementsCubit(this._progress, this._journal, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Streak freezes per month (display only until backend sync exists).
  // TODO(backend): real freeze accounting once streaks sync server-side.
  static const freezesPerMonth = 2;

  /// How far back history is scanned for counters.
  static const historyDays = 400;

  final ProgressContract _progress;
  final JournalContract _journal;
  final DateTime Function() _clock;

  Future<void> load() => run(_build, requiresNetwork: false);

  Future<AchievementsData> _build() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final history = _progress.history(today, historyDays);
    final current = _progress.currentStreak(today);
    final stats = AchievementStats(
      activeDays: _progress.totalActiveDays,
      currentStreak: current,
      longestStreak: _max(_progress.longestStreak(), current),
      cardsDrawn: history.where((p) => p.cardDone).length,
      intentionSessions: history.where((p) => p.intentionDone).length,
      gratitudeEntries: _journal.entries(type: JournalType.gratitude).length,
      moodCheckins: history.where((p) => p.moodDone).length,
      fullDays: history
          .where((p) => p.stepsDone == DailyProgressModel.totalSteps)
          .length,
      eveningCloses: history.where((p) => p.closed).length,
      journalEntries: _journal.count,
    );
    return AchievementsData(
      stats: stats,
      week: weekStatuses(today, history),
      badges: badgesFor(stats),
      freezesLeft: freezesPerMonth,
    );
  }

  static int _max(int a, int b) => a > b ? a : b;

  /// Monday-first statuses of the week containing [today]. [history] holds
  /// at least the last 7 days, oldest first, ending today.
  static List<WeekDayStatus> weekStatuses(
    DateTime today,
    List<DailyProgressModel> history,
  ) {
    final byKey = {for (final p in history) p.date: p};
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        () {
          final day = DateTime(monday.year, monday.month, monday.day + i);
          final p = byKey[DailyProgressModel.keyFor(day)];
          if (p?.countsForStreak ?? false) return WeekDayStatus.done;
          if (day == today) return WeekDayStatus.today;
          return day.isAfter(today)
              ? WeekDayStatus.upcoming
              : WeekDayStatus.missed;
        }(),
    ];
  }

  static List<AchievementBadge> badgesFor(AchievementStats s) => [
    AchievementBadge(id: 'first_step', value: s.activeDays, target: 1),
    AchievementBadge(id: 'moon_cycle', value: s.activeDays, target: 29),
    AchievementBadge(id: 'streak_7', value: s.longestStreak, target: 7),
    AchievementBadge(id: 'cards_22', value: s.cardsDrawn, target: 22),
    AchievementBadge(
      id: 'intention_21',
      value: s.intentionSessions,
      target: 21,
    ),
    AchievementBadge(id: 'gratitude_7', value: s.gratitudeEntries, target: 7),
    AchievementBadge(id: 'mood_14', value: s.moodCheckins, target: 14),
    AchievementBadge(id: 'full_day', value: s.fullDays, target: 1),
    AchievementBadge(id: 'evening_10', value: s.eveningCloses, target: 10),
    AchievementBadge(id: 'journal_10', value: s.journalEntries, target: 10),
    AchievementBadge(id: 'streak_30', value: s.longestStreak, target: 30),
    AchievementBadge(id: 'streak_100', value: s.longestStreak, target: 100),
  ];
}
