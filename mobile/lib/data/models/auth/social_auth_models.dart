import 'package:equatable/equatable.dart';

/// Identity providers the backend accepts (`provider` in the API).
enum SocialProvider {
  apple,
  google;

  /// Unknown names (a provider added on the server later) → null.
  static SocialProvider? tryParse(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return null;
  }
}

/// What the native SDK handed back, ready for `POST /auth/social` or
/// `POST /me/identities`.
class SocialCredential extends Equatable {
  const SocialCredential({
    required this.provider,
    required this.idToken,
    this.nonce,
    this.authorizationCode,
  });

  final SocialProvider provider;
  final String idToken;

  /// Apple: the RAW nonce (the token carries its sha256).
  final String? nonce;

  /// Apple: one-time code the server exchanges so it can revoke tokens later.
  final String? authorizationCode;

  Map<String, dynamic> toJson() => {
    'provider': provider.name,
    'idToken': idToken,
    if (nonce != null) 'nonce': nonce,
    if (authorizationCode != null) 'authorizationCode': authorizationCode,
  };

  @override
  List<Object?> get props => [provider, idToken, nonce, authorizationCode];
}

/// Result of the native sign-in UI. Cancelling is not an error.
sealed class SocialAuthResult {
  const SocialAuthResult();
}

final class SocialAuthSuccess extends SocialAuthResult {
  const SocialAuthSuccess(this.credential);

  final SocialCredential credential;
}

final class SocialAuthCancelled extends SocialAuthResult {
  const SocialAuthCancelled();
}

/// A provider linked to the current account (`GET /me/identities`).
class LinkedIdentity extends Equatable {
  const LinkedIdentity({required this.provider, this.email, this.linkedAt});

  /// Null-safe: entries for providers this app version doesn't know are
  /// dropped by [listFromJson].
  static List<LinkedIdentity> listFromJson(Object? json) {
    final out = <LinkedIdentity>[];
    for (final e in (json as List?) ?? const []) {
      if (e is! Map) continue;
      final provider = SocialProvider.tryParse(e['provider'] as String?);
      if (provider == null) continue;
      out.add(
        LinkedIdentity(
          provider: provider,
          email: e['email'] as String?,
          linkedAt: DateTime.tryParse('${e['linkedAt']}'),
        ),
      );
    }
    return out;
  }

  final SocialProvider provider;
  final String? email;
  final DateTime? linkedAt;

  @override
  List<Object?> get props => [provider, email, linkedAt];
}
