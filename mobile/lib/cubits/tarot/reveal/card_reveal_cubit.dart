import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/helpers/logger.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/contracts/tarot_feature/tarot_feature_contract.dart';
import '../../../data/models/content/tarot_card_model.dart';
import '../tarot_access.dart';

enum CardRevealMode { daily, library }

enum CardRevealStatus { loading, ready, notFound, failure }

class CardRevealState extends Equatable {
  const CardRevealState({
    required this.mode,
    this.status = CardRevealStatus.loading,
    this.drawn,
    this.revealed = false,
    this.showOtherSide = false,
    this.favorite = false,
  });

  final CardRevealMode mode;
  final CardRevealStatus status;
  final DrawnCard? drawn;
  final bool revealed;

  /// Reading the opposite orientation's meaning ("Tərsini oxu").
  final bool showOtherSide;
  final bool favorite;

  /// Orientation whose meaning is currently on screen.
  bool get showsReversed => (drawn?.reversed ?? false) != showOtherSide;

  String get meaning {
    final card = drawn?.card;
    if (card == null) return '';
    return showsReversed ? card.reversed : card.upright;
  }

  CardRevealState copyWith({
    CardRevealStatus? status,
    DrawnCard? drawn,
    bool? revealed,
    bool? showOtherSide,
    bool? favorite,
  }) => CardRevealState(
    mode: mode,
    status: status ?? this.status,
    drawn: drawn ?? this.drawn,
    revealed: revealed ?? this.revealed,
    showOtherSide: showOtherSide ?? this.showOtherSide,
    favorite: favorite ?? this.favorite,
  );

  @override
  List<Object?> get props => [
    mode,
    status,
    drawn,
    revealed,
    showOtherSide,
    favorite,
  ];
}

/// Daily card (face down until tapped; recorded once in today's progress)
/// and the library detail view (always face up, no progress write).
class CardRevealCubit extends Cubit<CardRevealState> {
  CardRevealCubit(
    this._tarot,
    this._progress,
    this._profile,
    this._feature, {
    this._language = settingsLanguage,
    this._clock = systemClock,
  }) : super(const CardRevealState(mode: CardRevealMode.daily));

  final TarotContract _tarot;
  final ProgressContract _progress;
  final ProfileContract _profile;
  final TarotFeatureContract _feature;
  final LanguageReader _language;
  final Clock _clock;

  bool _recorded = false;

  Future<void> loadDaily() async {
    try {
      final today = _clock();
      final lang = _language();
      final progress = _progress.forDay(today);
      DrawnCard? drawn;
      if (progress.cardId case final id?) {
        final card = await _tarot.byId(id, lang);
        if (card != null) {
          drawn = DrawnCard(card, reversed: progress.cardReversed);
          _recorded = true;
        }
      }
      drawn ??= await _tarot.dailyCard(
        today,
        _profile.current?.name ?? '',
        lang,
      );
      final favorites = await _feature.favorites();
      emit(
        CardRevealState(
          mode: CardRevealMode.daily,
          status: CardRevealStatus.ready,
          drawn: drawn,
          revealed: _recorded,
          favorite: favorites.contains(drawn.card.id),
        ),
      );
    } catch (e) {
      log.error('CardRevealCubit.loadDaily: $e');
      emit(state.copyWith(status: CardRevealStatus.failure));
    }
  }

  Future<void> loadCard(String id) async {
    try {
      final card = await _tarot.byId(id, _language());
      if (card == null) {
        emit(
          const CardRevealState(
            mode: CardRevealMode.library,
            status: CardRevealStatus.notFound,
          ),
        );
        return;
      }
      final favorites = await _feature.favorites();
      emit(
        CardRevealState(
          mode: CardRevealMode.library,
          status: CardRevealStatus.ready,
          drawn: DrawnCard(card),
          revealed: true,
          favorite: favorites.contains(card.id),
        ),
      );
    } catch (e) {
      log.error('CardRevealCubit.loadCard: $e');
      emit(
        const CardRevealState(
          mode: CardRevealMode.library,
          status: CardRevealStatus.failure,
        ),
      );
    }
  }

  /// Tap on the card. The first reveal of the daily card is saved to today's
  /// progress; later taps just turn it over again.
  Future<void> flip() async {
    if (state.status != CardRevealStatus.ready) return;
    if (state.mode == CardRevealMode.library) return;
    final revealing = !state.revealed;
    emit(state.copyWith(revealed: revealing));
    if (revealing) await _record();
  }

  Future<void> _record() async {
    final drawn = state.drawn;
    if (_recorded || drawn == null) return;
    _recorded = true;
    await _progress.update(
      _clock(),
      (p) => p.copyWith(cardId: drawn.card.id, cardReversed: drawn.reversed),
    );
  }

  void toggleOrientation() =>
      emit(state.copyWith(showOtherSide: !state.showOtherSide));

  Future<void> toggleFavorite() async {
    final card = state.drawn?.card;
    if (card == null) return;
    final favorite = await _feature.toggleFavorite(card.id);
    if (!isClosed) emit(state.copyWith(favorite: favorite));
  }
}
