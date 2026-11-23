import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/tarot_reading/tarot_reading_model.dart';

class TarotReadingRemoteDataSource {
  TarotReadingRemoteDataSource(this._dio);

  final Dio _dio;

  /// `POST /tarot/readings`. [cards] are `{id, reversed}` in position order.
  Future<TarotReadingModel> create({
    required String spread,
    required List<Map<String, Object>> cards,
    required String language,
    String? question,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.tarotReadings,
      data: {
        'spread': spread,
        'cards': cards,
        'question': ?question,
        'language': language,
      },
    );
    return TarotReadingModel.fromJson(res.data!);
  }

  /// `GET /tarot/readings/:id`.
  Future<TarotReadingModel> get(String id) async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.tarotReading(id),
    );
    return TarotReadingModel.fromJson(res.data!);
  }

  /// `POST /tarot/readings/:id/deep`. The first call waits while the AI
  /// writes it; 403 locked / 503 busy surface as [DioException].
  Future<DeepReadingModel> deep(String id) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.tarotReadingDeep(id),
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
    return DeepReadingModel.fromJson(res.data!);
  }

  /// DEV only: `POST /tarot/readings/:id/ad-reward`.
  Future<TarotReadingModel> reportAdReward(
    String id,
    String transactionId,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.tarotReadingAdReward(id),
      data: {'transactionId': transactionId},
    );
    return TarotReadingModel.fromJson(res.data!);
  }
}
