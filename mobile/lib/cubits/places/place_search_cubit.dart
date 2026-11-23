import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../core/base/cubit/base_cubit.dart';
import '../../data/contracts/places/places_contract.dart';
import '../../data/models/places/place_model.dart';

/// Results for one query. [offline] = the server could not be reached.
class PlaceResults extends Equatable {
  const PlaceResults({
    required this.query,
    this.places = const [],
    this.offline = false,
  });

  final String query;
  final List<PlaceModel> places;
  final bool offline;

  @override
  List<Object?> get props => [query, places, offline];
}

/// Debounced birth place search (onboarding and Me → birth details).
class PlaceSearchCubit extends BaseCubit<PlaceResults> {
  PlaceSearchCubit(
    this._places,
    this._languageCode, {
    this.debounce = const Duration(milliseconds: 300),
  });

  final PlacesContract _places;
  final String _languageCode;
  final Duration debounce;

  Timer? _timer;
  String _latest = '';

  /// Call on every keystroke; the request goes out after [debounce].
  void query(String text) {
    _latest = text.trim();
    _timer?.cancel();
    if (_latest.length < PlacesContract.minQueryLength) {
      if (state is! Initial<PlaceResults>) emit(const Initial());
      return;
    }
    _timer = Timer(debounce, () => _search(_latest));
  }

  Future<void> _search(String q) async {
    await run(
      () async {
        final places = await _places.search(q, _languageCode);
        return PlaceResults(
          query: q,
          places: places ?? const [],
          offline: places == null,
        );
      },
      requiresNetwork: false,
      showLoading: data == null,
    );
    if (isClosed) return;
    // The field was cleared while the request ran.
    if (_latest.length < PlacesContract.minQueryLength) {
      emit(const Initial());
      return;
    }
    // Typing during a request is dropped by `run`; catch up with it.
    final shown = data?.query;
    if (shown != null && shown != _latest && !isBusy) {
      await _search(_latest);
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
