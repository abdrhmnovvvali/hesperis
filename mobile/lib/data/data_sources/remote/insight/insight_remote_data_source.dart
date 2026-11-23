import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/insight/insight_model.dart';

class InsightRemoteDataSource {
  InsightRemoteDataSource(this._dio);

  final Dio _dio;

  /// `POST /insights` with `{kind, language, ...fields}`.
  Future<InsightModel> create({
    required String kind,
    required String language,
    required Map<String, Object> fields,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.insights,
      data: {...fields, 'kind': kind, 'language': language},
    );
    return InsightModel.fromJson(res.data!);
  }

  /// `GET /insights/:id`.
  Future<InsightModel> get(String id) async {
    final res = await _dio.get<Map<String, dynamic>>(Endpoints.insight(id));
    return InsightModel.fromJson(res.data!);
  }

  /// `POST /insights/:id/result`. 403 locked / 503 still writing surface as
  /// [DioException].
  Future<InsightResultModel> result(String id, {String? dreamText}) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.insightResult(id),
      data: {'text': ?dreamText},
      options: Options(receiveTimeout: const Duration(seconds: 30)),
    );
    return InsightResultModel.fromJson(res.data!);
  }

  /// DEV only: `POST /insights/:id/ad-reward`.
  Future<InsightModel> reportAdReward(String id, String transactionId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.insightAdReward(id),
      data: {'transactionId': transactionId},
    );
    return InsightModel.fromJson(res.data!);
  }
}
