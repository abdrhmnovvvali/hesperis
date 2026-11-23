import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/auth/social_auth_models.dart';

/// `/me/identities` — Apple / Google identities linked to the account.
class IdentitiesRemoteDataSource {
  IdentitiesRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<LinkedIdentity>> list() async {
    final res = await _dio.get<List<dynamic>>(Endpoints.meIdentities);
    return LinkedIdentity.listFromJson(res.data);
  }

  /// 409 `identity_in_use` / `provider_already_linked` surface as
  /// [DioException]s; the repository maps them.
  Future<List<LinkedIdentity>> link(SocialCredential credential) async {
    final res = await _dio.post<List<dynamic>>(
      Endpoints.meIdentities,
      data: credential.toJson(),
    );
    return LinkedIdentity.listFromJson(res.data);
  }

  Future<void> unlink(SocialProvider provider) =>
      _dio.delete<void>(Endpoints.meIdentity(provider.name));
}
