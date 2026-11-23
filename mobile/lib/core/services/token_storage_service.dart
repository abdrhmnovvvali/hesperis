import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps JWT tokens in the iOS Keychain / Android Keystore-backed storage.
/// Tokens are never written to Hive or any plain-text store.
///
/// Values are cached in memory after [load] so the Dio interceptor can read
/// them synchronously on every request.
class TokenStorageService {
  TokenStorageService([FlutterSecureStorage? storage])
    : _storage = storage ?? defaultStorage;

  /// - iOS: readable after the first unlock (needed for background refresh),
  ///   bound to this device — never synced to iCloud or restored elsewhere.
  /// - Android: AES-GCM data encrypted with a Keystore-wrapped key; corrupt
  ///   data (e.g. restored from a backup without its key) is reset.
  static const defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final FlutterSecureStorage _storage;

  static const _accessKey = 'hesperis.access_token';
  static const _refreshKey = 'hesperis.refresh_token';

  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get hasTokens => _accessToken != null && _refreshToken != null;

  /// Reads tokens into memory. A half-saved or unreadable pair is discarded.
  Future<void> load() async {
    try {
      _accessToken = await _storage.read(key: _accessKey);
      _refreshToken = await _storage.read(key: _refreshKey);
    } catch (_) {
      await clear();
      return;
    }
    if (!hasTokens) await clear();
  }

  Future<void> save({required String access, required String refresh}) async {
    _accessToken = access;
    _refreshToken = refresh;
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
