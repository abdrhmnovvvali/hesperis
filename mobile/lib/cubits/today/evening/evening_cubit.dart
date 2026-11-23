import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/models/local/daily_progress_model.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../today/today_message.dart';

/// Values stored in `DailyProgressModel.intentionKept`.
enum IntentionKept { yes, partly, no }

class EveningState extends Equatable {
  const EveningState({
    required this.questionIndex,
    required this.projectedStreak,
    this.intention,
    this.intentionAt,
    this.kept,
    this.gratitude = const ['', '', ''],
    this.answer = '',
    this.saving = false,
  });

  /// Today's morning intention (latest intention journal entry of today).
  final String? intention;
  final DateTime? intentionAt;
  final IntentionKept? kept;
  final List<String> gratitude;
  final String answer;

  /// 0-based index into the 7 localized daily questions.
  final int questionIndex;

  /// Streak the user will have once the day is closed.
  final int projectedStreak;
  final bool saving;

  List<String> get filledGratitude => [
    for (final g in gratitude)
      if (g.trim().isNotEmpty) g.trim(),
  ];

  bool get canClose => filledGratitude.isNotEmpty && !saving;

  EveningState copyWith({
    IntentionKept? kept,
    List<String>? gratitude,
    String? answer,
    bool? saving,
  }) => EveningState(
    intention: intention,
    intentionAt: intentionAt,
    kept: kept ?? this.kept,
    gratitude: gratitude ?? this.gratitude,
    answer: answer ?? this.answer,
    questionIndex: questionIndex,
    projectedStreak: projectedStreak,
    saving: saving ?? this.saving,
  );

  @override
  List<Object?> get props => [
    intention,
    intentionAt,
    kept,
    gratitude,
    answer,
    questionIndex,
    projectedStreak,
    saving,
  ];
}

/// Evening close: intention recap, 3 gratitudes, question of the day.
class EveningCubit extends Cubit<EveningState> {
  EveningCubit(this._progress, this._journal, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const EveningState(questionIndex: 0, projectedStreak: 0)) {
    _init();
  }

  static const questionCount = 7;

  final ProgressContract _progress;
  final JournalContract _journal;
  final DateTime Function() _clock;

  DateTime get _today {
    final n = _clock();
    return DateTime(n.year, n.month, n.day);
  }

  void _init() {
    final today = _today;
    final p = _progress.forDay(today);
    final intention = _journal
        .entries(type: JournalType.intention)
        .where((e) => _sameDay(e.createdAt, today))
        .firstOrNull;
    final saved = [...p.gratitude.take(3)];
    while (saved.length < 3) {
      saved.add('');
    }
    emit(
      EveningState(
        intention: intention?.body.trim(),
        intentionAt: intention?.createdAt,
        kept: IntentionKept.values
            .where((k) => k.name == p.intentionKept)
            .firstOrNull,
        gratitude: saved,
        answer: p.dailyAnswer ?? '',
        questionIndex: rotatingIndex(today, questionCount),
        projectedStreak: projectedStreakAfterClose(
          today: p,
          currentStreak: _progress.currentStreak(today),
        ),
      ),
    );
  }

  /// Streak after closing: closing adds one step, so the day may start to
  /// count (≥ 2 steps) and extend the run that ended yesterday.
  static int projectedStreakAfterClose({
    required DailyProgressModel today,
    required int currentStreak,
  }) {
    if (today.countsForStreak) return currentStreak;
    final steps = today.stepsDone + (today.closed ? 0 : 1);
    return steps >= 2 ? currentStreak + 1 : currentStreak;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void setKept(IntentionKept kept) => emit(state.copyWith(kept: kept));

  void setGratitude(int index, String text) {
    final list = [...state.gratitude];
    list[index] = text;
    emit(state.copyWith(gratitude: list));
  }

  void setAnswer(String answer) => emit(state.copyWith(answer: answer));

  /// Saves progress + journal entries. [prompt] is the localized question.
  /// Returns the streak after closing (null if nothing was saved).
  Future<int?> closeDay({
    required String prompt,
    required String gratitudeTitle,
  }) async {
    if (!state.canClose) return null;
    emit(state.copyWith(saving: true));
    final now = _clock();
    final today = _today;
    final key = DailyProgressModel.keyFor(today);
    final gratitude = state.filledGratitude;
    final answer = state.answer.trim();

    final progress = await _progress.update(
      today,
      (p) => p.copyWith(
        closed: true,
        gratitude: gratitude,
        intentionKept: state.kept?.name,
        dailyAnswer: answer,
      ),
    );

    final phase = MoonCalculator.phase(now.toUtc()).name;
    // Deterministic ids: closing again the same day updates the entries.
    await _journal.save(
      JournalEntryModel(
        id: 'today_gratitude_$key',
        type: JournalType.gratitude,
        title: gratitudeTitle,
        body: gratitude.map((g) => '• $g').join('\n'),
        createdAt: now,
        mood: progress.mood,
        moonPhase: phase,
      ),
    );
    if (answer.isNotEmpty) {
      await _journal.save(
        JournalEntryModel(
          id: 'today_daily_$key',
          type: JournalType.daily,
          body: answer,
          prompt: prompt,
          createdAt: now,
          mood: progress.mood,
          moonPhase: phase,
        ),
      );
    }

    final streak = _progress.currentStreak(today);
    if (!isClosed) emit(state.copyWith(saving: false));
    return streak;
  }
}
