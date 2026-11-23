import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/helpers/logger.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/contracts/tarot_feature/tarot_feature_contract.dart';
import '../tarot_access.dart';
import 'spread_models.dart';

class SpreadDrawState extends Equatable {
  const SpreadDrawState({
    required this.type,
    this.picked = const [],
    this.question = '',
    this.drawing = false,
  });

  final SpreadType type;

  /// Fan positions picked, in pick order (slot 1, 2, 3).
  final List<int> picked;
  final String question;
  final bool drawing;

  int get remaining => type.size - picked.length;
  bool get ready => remaining == 0;

  SpreadDrawState copyWith({
    List<int>? picked,
    String? question,
    bool? drawing,
  }) => SpreadDrawState(
    type: type,
    picked: picked ?? this.picked,
    question: question ?? this.question,
    drawing: drawing ?? this.drawing,
  );

  @override
  List<Object?> get props => [type, picked, question, drawing];
}

sealed class SpreadDrawResult {
  const SpreadDrawResult();
}

final class SpreadDrawn extends SpreadDrawResult {
  const SpreadDrawn(this.reading);

  final SpreadReading reading;
}

/// The free reading for today is used up (or the spread is PRO).
final class SpreadNeedsPremium extends SpreadDrawResult {
  const SpreadNeedsPremium();
}

final class SpreadDrawFailed extends SpreadDrawResult {
  const SpreadDrawFailed();
}

/// Picking face-down cards from the fan, then drawing the real cards.
class SpreadDrawCubit extends Cubit<SpreadDrawState> {
  SpreadDrawCubit(
    this._tarot,
    this._feature, {
    SpreadType type = SpreadType.ppf,
    this._language = settingsLanguage,
    this._clock = systemClock,
  }) : super(SpreadDrawState(type: type));

  static const fanSize = 13;

  final TarotContract _tarot;
  final TarotFeatureContract _feature;
  final LanguageReader _language;
  final Clock _clock;

  /// Picks [index] if there is room, unpicks it if already picked.
  void toggle(int index) {
    if (index < 0 || index >= fanSize || state.drawing) return;
    final picked = [...state.picked];
    if (!picked.remove(index)) {
      if (state.ready) return;
      picked.add(index);
    }
    emit(state.copyWith(picked: picked));
  }

  void setQuestion(String value) => emit(state.copyWith(question: value));

  /// Draws real cards once enough are picked. Uses today's free reading.
  Future<SpreadDrawResult?> draw() async {
    if (!state.ready || state.drawing) return null;
    if (state.type.premium && !TarotAccess.isPremium) {
      return const SpreadNeedsPremium();
    }
    emit(state.copyWith(drawing: true));
    try {
      if (!TarotAccess.isPremium && !await _feature.consumeReading(_clock())) {
        return const SpreadNeedsPremium();
      }
      final cards = await _tarot.draw(state.type.size, _language());
      return SpreadDrawn(
        SpreadReading(
          type: state.type,
          cards: cards,
          question: state.question.trim(),
        ),
      );
    } catch (e) {
      log.error('SpreadDrawCubit.draw: $e');
      return const SpreadDrawFailed();
    } finally {
      if (!isClosed) emit(state.copyWith(drawing: false));
    }
  }

  /// Back to an empty fan (keeps the question).
  void reset() => emit(state.copyWith(picked: const []));
}
