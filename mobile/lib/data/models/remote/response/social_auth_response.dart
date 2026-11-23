/// `POST /auth/social` response.
class SocialAuthResponse {
  const SocialAuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.isNewUser,
    required this.hasProfile,
  });

  factory SocialAuthResponse.fromJson(Map<String, dynamic> json) =>
      SocialAuthResponse(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        userId: json['userId'] as String,
        isNewUser: json['isNewUser'] as bool? ?? false,
        hasProfile: json['hasProfile'] as bool? ?? false,
      );

  final String accessToken;
  final String refreshToken;
  final String userId;
  final bool isNewUser;
  final bool hasProfile;
}
