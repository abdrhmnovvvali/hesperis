import '../../models/places/place_model.dart';

abstract interface class PlacesContract {
  /// Shortest query the server accepts.
  static const minQueryLength = 2;

  /// Cities matching [query]. Null when the server can't be reached, so the
  /// UI can offer to keep the typed text instead.
  Future<List<PlaceModel>?> search(String query, String languageCode);
}
