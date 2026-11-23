import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/astro/astro_event_model.dart';
import '../../../models/astro/sky_model.dart';
import '../../../models/local/user_profile_local_model.dart';

/// `/astro/*` ephemeris endpoints. Journal content is never sent here —
/// only the birth data the chart needs.
class AstroRemoteDataSource {
  AstroRemoteDataSource(this._dio);

  final Dio _dio;

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// `POST /astro/natal` body for [p] (time and place only when known).
  static Map<String, dynamic> natalBody(UserProfileLocalModel p) => {
    'birthDate':
        '${p.birthDate.year.toString().padLeft(4, '0')}-'
        '${_two(p.birthDate.month)}-${_two(p.birthDate.day)}',
    if (p.knowsBirthTime)
      'birthTime': '${_two(p.birthHour!)}:${_two(p.birthMinute ?? 0)}',
    if (p.hasCoordinates) ...{
      'latitude': p.latitude,
      'longitude': p.longitude,
      'timezone': p.timezone,
    } else
      // No place: the phone's zone, with its historical offset for that date.
      'utcOffsetMinutes': DateTime(
        p.birthDate.year,
        p.birthDate.month,
        p.birthDate.day,
        p.birthHour ?? 12,
        p.birthMinute ?? 0,
      ).timeZoneOffset.inMinutes,
  };

  /// Raw chart JSON (cached as-is so it can be re-parsed offline).
  Future<Map<String, dynamic>> natal(UserProfileLocalModel p) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.astroNatal,
      data: natalBody(p),
    );
    return res.data!;
  }

  /// `GET /astro/sky?at=` — planets, Moon and retrogrades at [at].
  Future<SkyModel> sky(DateTime at) async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.astroSky,
      queryParameters: {'at': at.toUtc().toIso8601String()},
    );
    return SkyModel.fromJson(res.data!);
  }

  /// `GET /astro/calendar?month=YYYY-MM` — events sorted by time.
  Future<List<AstroEventModel>> calendar(int year, int month) async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.astroCalendar,
      queryParameters: {'month': '$year-${_two(month)}'},
    );
    final events = res.data!['events'] as List<dynamic>? ?? const [];
    return [
      for (final e in events)
        ?AstroEventModel.tryParse(e as Map<String, dynamic>),
    ];
  }
}
