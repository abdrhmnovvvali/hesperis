import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/helpers/logger.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/models/content/tarot_card_model.dart';
import '../tarot_access.dart';

class YesNoState extends Equatable {
  const YesNoState({this.question = '', this.drawn, this.drawing = false});

  final String question;
  final DrawnCard? drawn;
  final bool drawing;

  /// Bəli / Hələ tez / Xeyr — reversed cards soften the card's answer.
  YesNo? get answer => drawn?.answer;
  bool get shown => drawn != null;

  YesNoState copyWith({String? question, bool? drawing}) => YesNoState(
    question: question ?? this.question,
    drawn: drawn,
    drawing: drawing ?? this.drawing,
  );

  @override
  List<Object?> get props => [question, drawn, drawing];
}

/// One question, one card.
class YesNoCubit extends Cubit<YesNoState> {
  YesNoCubit(this._tarot, {this._language = settingsLanguage})
    : super(const YesNoState());

  final TarotContract _tarot;
  final LanguageReader _language;

  void setQuestion(String value) => emit(state.copyWith(question: value));

  Future<void> draw() async {
    if (state.drawing) return;
    emit(state.copyWith(drawing: true));
    try {
      final cards = await _tarot.draw(1, _language());
      if (isClosed) return;
      emit(YesNoState(question: state.question, drawn: cards.first));
    } catch (e) {
      log.error('YesNoCubit.draw: $e');
      if (!isClosed) emit(state.copyWith(drawing: false));
    }
  }

  /// "Yeni sual ver": clears the card and the question.
  void reset() => emit(const YesNoState());
}
