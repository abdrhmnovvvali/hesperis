import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/places/place_model.dart';

class PlacesRemoteDataSource {
  PlacesRemoteDataSource(this._dio);

  final Dio _dio;

  /// `GET /places/search` — cities matching [query] (2–60 chars).
  Future<List<PlaceModel>> search(
    String query,
    String language, {
    int limit = 8,
  }) async {
    final res = await _dio.get<List<dynamic>>(
      Endpoints.placesSearch,
      queryParameters: {'q': query, 'lang': language, 'limit': limit},
    );
    return (res.data ?? const []).map(PlaceModel.fromJson).toList();
  }
}
