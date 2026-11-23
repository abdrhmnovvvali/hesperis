import '../di/locator.dart';
import '../services/token_storage_service.dart';

class SessionController {
  const SessionController._();

  static TokenStorageService get _tokens => locator<TokenStorageService>();

  static String? get accessToken => _tokens.accessToken;
  static String? get refreshToken => _tokens.refreshToken;
  static bool get isLoggedIn => accessToken != null;

  static Future<void> saveTokens({
    required String access,
    required String refresh,
  }) => _tokens.save(access: access, refresh: refresh);

  static Future<void> clear() => _tokens.clear();
}
