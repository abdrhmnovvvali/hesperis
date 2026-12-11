import 'package:dio/dio.dart';

import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/endpoints.dart';
import '../../../models/content/horoscope_model.dart';
import '../../../models/remote/response/horoscope_response.dart';

class HoroscopeRemoteDataSource {
  HoroscopeRemoteDataSource(this._dio);

  final Dio _dio;

  Future<HoroscopeModel> fetch(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String language,
  ) async =>
      HoroscopeResponse.parse(await fetchJson(sign, period, date, language));

  /// The server's JSON, as [HoroscopeResponse.parse] reads it.
  Future<Map<String, dynamic>> fetchJson(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String language,
  ) async {
    final day =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.horoscope(sign.name),
      queryParameters: {'period': period.name, 'date': day, 'lang': language},
      // The first reader of the day waits while the AI writes it.
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
    return res.data!;
  }
}
