import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/contracts/tarot_feature/tarot_feature_contract.dart';
import '../../../data/models/content/tarot_card_model.dart';
import '../tarot_access.dart';

class TarotLibraryData extends Equatable {
  const TarotLibraryData({required this.cards, required this.favorites});

  final List<TarotCardModel> cards;
  final Set<String> favorites;

  @override
  List<Object?> get props => [cards, favorites];
}

/// Loads the 78-card deck + favorites.
class TarotLibraryCubit extends BaseCubit<TarotLibraryData> {
  TarotLibraryCubit(
    this._tarot,
    this._feature, {
    this._language = settingsLanguage,
  });

  final TarotContract _tarot;
  final TarotFeatureContract _feature;
  final LanguageReader _language;

  Future<void> load() => run(
    () async => TarotLibraryData(
      cards: await _tarot.deck(_language()),
      favorites: await _feature.favorites(),
    ),
    requiresNetwork: false,
    showLoading: data == null,
  );
}

enum LibrarySection {
  major,
  cups,
  swords,
  wands,
  pentacles;

  bool matches(TarotCardModel card) => switch (this) {
    LibrarySection.major => card.isMajor,
    LibrarySection.cups => card.suit == TarotSuit.cups,
    LibrarySection.swords => card.suit == TarotSuit.swords,
    LibrarySection.wands => card.suit == TarotSuit.wands,
    LibrarySection.pentacles => card.suit == TarotSuit.pentacles,
  };
}

class LibraryFilterState extends Equatable {
  const LibraryFilterState({
    this.section = LibrarySection.major,
    this.query = '',
  });

  final LibrarySection section;
  final String query;

  bool get searching => query.trim().isNotEmpty;

  /// A search looks through the whole deck; otherwise the selected tab.
  List<TarotCardModel> apply(List<TarotCardModel> cards) {
    if (!searching) return cards.where(section.matches).toList();
    final q = normalize(query.trim());
    return cards
        .where(
          (c) =>
              normalize(c.name).contains(q) ||
              c.keywords.any((k) => normalize(k).contains(q)),
        )
        .toList();
  }

  /// Case-folds Azerbaijani/Turkish dotted and dotless i the same way, so
  /// "ulduz", "ULDUZ" and "İ"/"ı" spellings all match.
  static String normalize(String s) => s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'i')
      .toLowerCase()
      .replaceAll('ı', 'i');

  @override
  List<Object?> get props => [section, query];
}

/// Search box + suit tabs.
class LibraryFilterCubit extends Cubit<LibraryFilterState> {
  LibraryFilterCubit() : super(const LibraryFilterState());

  void setSection(LibrarySection section) =>
      emit(LibraryFilterState(section: section, query: state.query));

  void setQuery(String query) =>
      emit(LibraryFilterState(section: state.section, query: query));
}
