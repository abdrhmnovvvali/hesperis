import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/contracts/ritual/affirmation_contract.dart';
import '../../../data/data_sources/local/ritual/affirmation_content.dart';

class AffirmationsState extends Equatable {
  const AffirmationsState({
    required this.category,
    required this.items,
    this.index = 0,
    this.favorites = const {},
  });

  final AffirmationCategory category;
  final List<Affirmation> items;
  final int index;
  final Set<String> favorites;

  Affirmation get current => items[index];
  bool get isFavorite => favorites.contains(current.id);

  AffirmationsState copyWith({
    AffirmationCategory? category,
    List<Affirmation>? items,
    int? index,
    Set<String>? favorites,
  }) => AffirmationsState(
    category: category ?? this.category,
    items: items ?? this.items,
    index: index ?? this.index,
    favorites: favorites ?? this.favorites,
  );

  @override
  List<Object?> get props => [category, items, index, favorites];
}

class AffirmationsCubit extends Cubit<AffirmationsState> {
  AffirmationsCubit(
    this._contract,
    this._language, {
    AffirmationCategory initial = AffirmationCategory.morning,
  }) : super(
         AffirmationsState(
           category: initial,
           items: _contract.byCategory(initial, _language),
         ),
       );

  final AffirmationContract _contract;
  final String _language;

  Future<void> loadFavorites() async {
    final favs = await _contract.favorites();
    if (!isClosed) emit(state.copyWith(favorites: favs));
  }

  void selectCategory(AffirmationCategory category) {
    if (category == state.category) return;
    emit(
      state.copyWith(
        category: category,
        items: _contract.byCategory(category, _language),
        index: 0,
      ),
    );
  }

  void next() =>
      emit(state.copyWith(index: (state.index + 1) % state.items.length));

  void previous() => emit(
    state.copyWith(
      index: (state.index - 1 + state.items.length) % state.items.length,
    ),
  );

  Future<void> toggleFavorite() async {
    final favs = await _contract.toggleFavorite(state.current.id);
    if (!isClosed) emit(state.copyWith(favorites: favs));
  }
}
