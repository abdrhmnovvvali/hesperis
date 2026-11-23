import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/contracts/me/me_contract.dart';
import '../../../data/data_sources/local/me/me_content.dart';
import '../../../data/models/local/me/love_test_result_model.dart';

class LoveTestState extends Equatable {
  const LoveTestState({
    required this.answers,
    this.index = 0,
    this.result,
    this.ready = false,
  });

  LoveTestState.initial()
    : this(answers: List<int?>.filled(loveQuestions.length, null));

  /// Selected option index per question.
  final List<int?> answers;
  final int index;

  /// Non-null = result screen is shown.
  final LoveTestResultModel? result;
  final bool ready;

  int get total => answers.length;
  int? get selected => answers[index];
  bool get isFirst => index == 0;
  bool get isLast => index == total - 1;
  bool get canNext => selected != null;

  /// Rough time left at ~10 s per question, at least 1 minute.
  int get minutesLeft {
    final seconds = (total - index) * 10;
    return seconds <= 60 ? 1 : (seconds / 60).ceil();
  }

  LoveTestState copyWith({
    List<int?>? answers,
    int? index,
    LoveTestResultModel? result,
    bool clearResult = false,
    bool? ready,
  }) => LoveTestState(
    answers: answers ?? this.answers,
    index: index ?? this.index,
    result: clearResult ? null : result ?? this.result,
    ready: ready ?? this.ready,
  );

  @override
  List<Object?> get props => [answers, index, result, ready];
}

class LoveTestCubit extends Cubit<LoveTestState> {
  LoveTestCubit(this._me, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(LoveTestState.initial());

  final MeContract _me;
  final DateTime Function() _clock;

  /// Shows the last saved result, if any.
  Future<void> load() async {
    final saved = await _me.loveTestResult();
    if (!isClosed) emit(state.copyWith(result: saved, ready: true));
  }

  void pick(int option) {
    final answers = [...state.answers]..[state.index] = option;
    emit(state.copyWith(answers: answers));
  }

  void back() {
    if (!state.isFirst) emit(state.copyWith(index: state.index - 1));
  }

  /// Next question, or scores + saves the result after the last one.
  Future<void> next() async {
    if (!state.canNext) return;
    if (!state.isLast) {
      emit(state.copyWith(index: state.index + 1));
      return;
    }
    final result = LoveTestResultModel(
      scores: score(state.answers),
      takenAt: _clock(),
    );
    await _me.saveLoveTestResult(result);
    if (!isClosed) emit(state.copyWith(result: result));
  }

  void retake() => emit(LoveTestState.initial().copyWith(ready: true));

  /// Counts answers per love language.
  static Map<LoveLanguage, int> score(List<int?> answers) {
    final scores = {for (final l in LoveLanguage.values) l: 0};
    for (var q = 0; q < answers.length && q < loveQuestions.length; q++) {
      final a = answers[q];
      if (a == null) continue;
      final lang = LoveLanguage.values.byName(
        loveQuestions[q].options[a].language,
      );
      scores[lang] = scores[lang]! + 1;
    }
    return scores;
  }
}
