import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/moon_calculator.dart';
import '../../../core/astro/zodiac.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/me/me_contract.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/models/local/daily_progress_model.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../../../data/models/local/me/love_test_result_model.dart';
import '../../../data/models/local/user_profile_local_model.dart';
import '../shadow_work/shadow_progress.dart';

/// One bar of the 7-day mood chart.
class MoodDay extends Equatable {
  const MoodDay({required this.date, required this.phase, this.score});

  factory MoodDay.from(DailyProgressModel p) {
    final date = DateTime.parse(p.date);
    return MoodDay(
      date: date,
      phase: MoonCalculator.phase(
        DateTime(date.year, date.month, date.day, 21).toUtc(),
      ),
      score: scoreOf(p),
    );
  }

  final DateTime date;
  final MoonPhase phase;

  /// 1–10, null when nothing was logged.
  final int? score;

  /// Energy (1–10) if logged, else mood 0–4 mapped to 2–10.
  static int? scoreOf(DailyProgressModel p) =>
      p.energy?.clamp(1, 10) ?? (p.mood == null ? null : (p.mood! + 1) * 2);

  @override
  List<Object?> get props => [date, phase, score];
}

enum MoodInsightKind { empty, risingWaxing, risingWaning, falling, steady }

class MoodInsight extends Equatable {
  const MoodInsight(this.kind, {this.days = 0, this.average = 0});

  /// Reads the last days (oldest first). [waxingToday] = Moon is growing.
  factory MoodInsight.compute(List<MoodDay> week, {required bool waxingToday}) {
    final logged = week.where((d) => d.score != null).toList();
    if (logged.length < 2) return const MoodInsight(MoodInsightKind.empty);
    var rising = 0;
    for (var i = logged.length - 1; i > 0; i--) {
      if (logged[i].score! > logged[i - 1].score!) {
        rising++;
      } else {
        break;
      }
    }
    var falling = 0;
    for (var i = logged.length - 1; i > 0; i--) {
      if (logged[i].score! < logged[i - 1].score!) {
        falling++;
      } else {
        break;
      }
    }
    final avg = logged.fold<int>(0, (a, d) => a + d.score!) / logged.length;
    if (rising >= 2) {
      return MoodInsight(
        waxingToday
            ? MoodInsightKind.risingWaxing
            : MoodInsightKind.risingWaning,
        days: rising,
      );
    }
    if (falling >= 2) {
      return MoodInsight(MoodInsightKind.falling, days: falling);
    }
    return MoodInsight(MoodInsightKind.steady, average: avg.round());
  }

  final MoodInsightKind kind;
  final int days;
  final int average;

  @override
  List<Object?> get props => [kind, days, average];
}

class MeOverview extends Equatable {
  const MeOverview({
    required this.week,
    required this.insight,
    required this.shadow,
    required this.entries,
    this.profile,
    this.moonSign,
    this.risingSign,
    this.loveResult,
  });

  final UserProfileLocalModel? profile;

  /// From the server chart when cached, else estimated on device from the
  /// birth moment (noon if time unknown).
  final ZodiacSign? moonSign;

  /// Ascendant of the cached server chart; null until it has been fetched
  /// (needs birth time and place).
  final ZodiacSign? risingSign;
  final List<MoodDay> week;
  final MoodInsight insight;
  final ShadowProgress shadow;
  final LoveTestResultModel? loveResult;

  /// Newest first.
  final List<JournalEntryModel> entries;

  List<JournalEntryModel> filtered(JournalType? type) =>
      type == null ? entries : entries.where((e) => e.type == type).toList();

  @override
  List<Object?> get props => [
    profile,
    moonSign,
    risingSign,
    week,
    insight,
    shadow,
    loveResult,
    entries,
  ];
}

/// Loads everything the Me tab root shows. Call [load] again after
/// returning from the editor / shadow work / test.
class MeOverviewCubit extends BaseCubit<MeOverview> {
  MeOverviewCubit(
    this._journal,
    this._progress,
    this._profile,
    this._me,
    this._astro, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final JournalContract _journal;
  final ProgressContract _progress;
  final ProfileContract _profile;
  final MeContract _me;
  final AstroContract _astro;
  final DateTime Function() _clock;
  UserProfileLocalModel? _chartRequestedFor;

  Future<void> load() async {
    await run(
      _build,
      requiresNetwork: false,
      showLoading: state is! Success<MeOverview>,
    );
    await _fetchChartOnce();
  }

  /// The tab never waits for the network: it shows the cached chart, and
  /// fetches it once per profile in the background when it is missing.
  Future<void> _fetchChartOnce() async {
    final profile = data?.profile;
    if (profile == null ||
        _chartRequestedFor == profile ||
        !profile.canComputeAscendant ||
        data?.risingSign != null) {
      return;
    }
    _chartRequestedFor = profile;
    final chart = await _astro.natalChart(profile);
    if (chart.ascendant != null && !isClosed) {
      await run(_build, requiresNetwork: false, showLoading: false);
    }
  }

  Future<MeOverview> _build() async {
    final now = _clock();
    final profile = _profile.current;
    final week = _progress.history(now, 7).map(MoodDay.from).toList();
    final entries = _journal.entries();
    final chart = profile == null
        ? null
        : await _astro.cachedNatalChart(profile);
    return MeOverview(
      profile: profile,
      moonSign: profile == null
          ? null
          : chart?.of(Planet.moon).sign ??
                MoonCalculator.sign(profile.birthMoment.toUtc()),
      risingSign: chart?.ascendant?.sign,
      week: week,
      insight: MoodInsight.compute(
        week,
        waxingToday: MoonCalculator.isWaxing(now.toUtc()),
      ),
      shadow: ShadowProgress.fromEntries(
        entries.where((e) => e.type == JournalType.shadow),
      ),
      loveResult: await _me.loveTestResult(),
      entries: entries,
    );
  }
}

/// Selected journal filter on the Me tab (null = all).
class JournalFilterCubit extends Cubit<JournalType?> {
  JournalFilterCubit() : super(null);

  void select(JournalType? type) => emit(type);
}
