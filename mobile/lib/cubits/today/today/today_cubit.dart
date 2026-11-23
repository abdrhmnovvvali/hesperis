import 'package:equatable/equatable.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../core/astro/numerology.dart';
import '../../../core/astro/zodiac.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/models/content/tarot_card_model.dart';
import '../../../data/models/local/daily_progress_model.dart';
import 'today_message.dart';

enum DayPart { morning, afternoon, evening, night }

/// Everything the Today tab shows, computed on device.
class TodayData extends Equatable {
  const TodayData({
    required this.now,
    required this.name,
    required this.phase,
    required this.illumination,
    required this.waxing,
    required this.progress,
    required this.streak,
    required this.message,
    required this.affirmationIndex,
    this.sunSign,
    this.personalDay,
    this.dailyCard,
    this.drawnCardName,
  });

  final DateTime now;

  /// Empty when there is no profile yet.
  final String name;
  final ZodiacSign? sunSign;
  final int? personalDay;
  final MoonPhase phase;
  final double illumination;
  final bool waxing;

  /// Card of the day suggested for this user (hero message source).
  final DrawnCard? dailyCard;

  /// Name of the card actually drawn today (ritual step subtitle).
  final String? drawnCardName;
  final DailyProgressModel progress;
  final int streak;
  final TodayMessage message;

  /// 0-based index into the 7 localized affirmations.
  final int affirmationIndex;

  DayPart get dayPart => dayPartOf(now);

  int get illuminationPercent => (illumination * 100).round();

  static DayPart dayPartOf(DateTime t) => switch (t.hour) {
    >= 5 && < 12 => DayPart.morning,
    >= 12 && < 18 => DayPart.afternoon,
    >= 18 && < 23 => DayPart.evening,
    _ => DayPart.night,
  };

  @override
  List<Object?> get props => [
    now,
    name,
    sunSign,
    personalDay,
    phase,
    illumination,
    waxing,
    dailyCard,
    drawnCardName,
    progress,
    streak,
    affirmationIndex,
  ];
}

class TodayCubit extends BaseCubit<TodayData> {
  TodayCubit(
    this._profile,
    this._progress,
    this._tarot,
    this._language, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const affirmationCount = 7;

  final ProfileContract _profile;
  final ProgressContract _progress;
  final TarotContract _tarot;

  /// Current content language (`SettingsController.language`).
  final String Function() _language;
  final DateTime Function() _clock;

  /// First load shows the skeleton; refreshes (returning to the tab,
  /// app resume) update silently.
  Future<void> load() => run(
    _build,
    requiresNetwork: false,
    showLoading: state is! Success<TodayData>,
  );

  Future<TodayData> _build() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final utc = now.toUtc();
    final lang = _language();
    final profile = _profile.current;
    final progress = _progress.forDay(today);

    DrawnCard? daily;
    String? drawnName;
    try {
      daily = await _tarot.dailyCard(today, profile?.name ?? '', lang);
      if (progress.cardId != null) {
        // The card actually revealed today wins over the computed one.
        final drawn = await _tarot.byId(progress.cardId!, lang);
        if (drawn != null) {
          daily = DrawnCard(drawn, reversed: progress.cardReversed);
          drawnName = drawn.name;
        }
      }
    } catch (_) {
      // Deck unavailable: the message falls back to the no-card template.
    }

    final phase = MoonCalculator.phase(utc);
    final personalDay = profile == null
        ? null
        : Numerology.personalDay(profile.birthDate, today);

    return TodayData(
      now: now,
      name: profile?.name.trim() ?? '',
      sunSign: profile?.sunSign,
      personalDay: personalDay,
      phase: phase,
      illumination: MoonCalculator.illumination(utc),
      waxing: MoonCalculator.isWaxing(utc),
      dailyCard: daily,
      drawnCardName: drawnName,
      progress: progress,
      streak: _progress.currentStreak(today),
      message: TodayMessage.compose(
        day: today,
        phase: phase,
        card: daily,
        personalDay: personalDay,
      ),
      affirmationIndex: rotatingIndex(today, affirmationCount),
    );
  }
}
