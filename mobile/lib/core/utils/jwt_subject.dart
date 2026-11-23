import 'dart:convert';

/// The `sub` claim (our user id) of a JWT, without verifying it. The token
/// is only read, never trusted: the server checks the signature.
String? jwtSubject(String? token) {
  if (token == null) return null;
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    final claims = jsonDecode(payload);
    if (claims is Map && claims['sub'] is String) {
      return claims['sub'] as String;
    }
  } catch (_) {}
  return null;
}
