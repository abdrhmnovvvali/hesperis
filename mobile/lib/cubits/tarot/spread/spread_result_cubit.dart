import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/helpers/logger.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../tarot_access.dart';
import 'spread_models.dart';

class SpreadResultState extends Equatable {
  const SpreadResultState({
    required this.reading,
    this.selected = 1,
    this.saved = false,
  });

  final SpreadReading reading;
  final int selected;
  final bool saved;

  SpreadResultState copyWith({int? selected, bool? saved}) => SpreadResultState(
    reading: reading,
    selected: selected ?? this.selected,
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [reading, selected, saved];
}

class SpreadResultCubit extends Cubit<SpreadResultState> {
  SpreadResultCubit(
    this._journal,
    SpreadReading reading, {
    this._clock = systemClock,
  }) : super(
         SpreadResultState(
           reading: reading,
           selected: reading.cards.length > 1 ? 1 : 0,
         ),
       );

  final JournalContract _journal;
  final Clock _clock;

  void select(int index) {
    if (index < 0 || index >= state.reading.cards.length) return;
    emit(state.copyWith(selected: index));
  }

  /// Saves the reading as a tarot journal entry (once).
  /// [title] and [body] come localized from the page.
  Future<bool> save({required String title, required String body}) async {
    if (state.saved) return true;
    try {
      final now = _clock();
      final cards = state.reading.cards;
      await _journal.save(
        JournalEntryModel(
          id: 'tarot_${now.microsecondsSinceEpoch}',
          type: JournalType.tarot,
          body: body,
          createdAt: now,
          title: title,
          prompt: state.reading.question.isEmpty
              ? null
              : state.reading.question,
          // The central ("present") card represents the reading.
          cardId: cards.isEmpty ? null : cards[cards.length ~/ 2].card.id,
        ),
      );
      if (!isClosed) emit(state.copyWith(saved: true));
      return true;
    } catch (e) {
      log.error('SpreadResultCubit.save: $e');
      return false;
    }
  }
}
