import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/auth/social_auth_models.dart';
import '../../../models/remote/response/social_auth_response.dart';
import '../../../models/remote/response/token_pair_response.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<TokenPairResponse> signInAnonymously(String installationId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.authAnonymous,
      data: {'deviceId': installationId},
    );
    return TokenPairResponse.fromJson(res.data!);
  }

  /// `POST /auth/social` — signs in to (or creates) the account that owns
  /// this Apple / Google identity.
  Future<SocialAuthResponse> signInWithSocial(
    SocialCredential credential, {
    String? deviceId,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.authSocial,
      data: {...credential.toJson(), 'deviceId': ?deviceId},
    );
    return SocialAuthResponse.fromJson(res.data!);
  }

  /// `POST /auth/logout` — revokes this install's refresh token.
  Future<void> logout(String refreshToken) => _dio.post<void>(
    Endpoints.authLogout,
    data: {'refreshToken': refreshToken},
  );
}
