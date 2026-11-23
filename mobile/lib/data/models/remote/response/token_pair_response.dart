/// `POST /auth/anonymous` and `/auth/refresh` response.
class TokenPairResponse {
  const TokenPairResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
  });

  factory TokenPairResponse.fromJson(Map<String, dynamic> json) =>
      TokenPairResponse(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        userId: json['userId'] as String,
      );

  final String accessToken;
  final String refreshToken;
  final String userId;
}
