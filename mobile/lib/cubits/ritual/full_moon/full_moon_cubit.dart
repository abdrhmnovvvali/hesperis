import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/models/local/journal_entry_model.dart';

class FullMoonState extends Equatable {
  const FullMoonState({this.step = 0, this.saved = false});

  static const steps = 4;
  static const releaseStep = 2;

  /// 0 breath · 1 gratitude · 2 release · 3 completion.
  final int step;

  /// Release text was written to the journal.
  final bool saved;

  @override
  List<Object?> get props => [step, saved];
}

class FullMoonCubit extends Cubit<FullMoonState> {
  FullMoonCubit(this._journal, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const FullMoonState());

  final JournalContract _journal;
  final DateTime Function() _clock;

  void back() {
    if (state.step > 0) {
      emit(FullMoonState(step: state.step - 1, saved: state.saved));
    }
  }

  /// Advances; leaving the release step saves [releaseText] (if any) as a
  /// journal entry tagged with the full moon.
  Future<void> next({
    String releaseText = '',
    String journalTitle = '',
    String prompt = '',
  }) async {
    if (state.step >= FullMoonState.steps - 1) return;
    var saved = state.saved;
    final text = releaseText.trim();
    if (state.step == FullMoonState.releaseStep && text.isNotEmpty && !saved) {
      final now = _clock();
      await _journal.save(
        JournalEntryModel(
          id: 'fullmoon_${now.microsecondsSinceEpoch}',
          type: JournalType.daily,
          body: text,
          createdAt: now,
          title: journalTitle,
          prompt: prompt,
          moonPhase: MoonPhase.fullMoon.name,
        ),
      );
      saved = true;
    }
    if (!isClosed) emit(FullMoonState(step: state.step + 1, saved: saved));
  }
}
