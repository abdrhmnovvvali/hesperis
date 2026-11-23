import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/local/user_profile_local_model.dart';
import '../../../models/remote/response/me_response.dart';

class AccountRemoteDataSource {
  AccountRemoteDataSource(this._dio);

  final Dio _dio;

  /// `GET /me` — account info and the saved profile (if any).
  Future<MeResponse> getMe() async {
    final res = await _dio.get<Map<String, dynamic>>(Endpoints.me);
    return MeResponse.fromJson(res.data!);
  }

  /// `PUT /me/profile` — the backend validates and stores birth data.
  Future<void> putProfile(
    UserProfileLocalModel p,
    String language,
  ) => _dio.put<void>(
    Endpoints.meProfile,
    data: {
      'name': p.name,
      'birthDate': p.toJson()['birth_date'],
      if (p.knowsBirthTime)
        'birthTime':
            '${p.birthHour.toString().padLeft(2, '0')}:${(p.birthMinute ?? 0).toString().padLeft(2, '0')}',
      if (p.birthPlace != null) 'birthPlace': p.birthPlace,
      if (p.hasCoordinates) ...{
        'latitude': p.latitude,
        'longitude': p.longitude,
        'timezone': p.timezone,
      },
      'interests': p.interests.map((e) => e.name).toList(),
      if (p.relationship != null) 'relationship': p.relationship!.name,
      'language': language,
    },
  );

  /// `DELETE /me` — removes the account and all server-side data.
  Future<void> deleteAccount() => _dio.delete<void>(Endpoints.me);
}
