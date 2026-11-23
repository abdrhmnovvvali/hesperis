import 'dart:math';

import '../../../core/controllers/session_controller.dart';
import '../../../core/controllers/settings_controller.dart';
import '../../../core/helpers/logger.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/remote/auth/auth_remote_data_source.dart';

class SessionRepository implements SessionContract {
  SessionRepository(this._auth);

  final AuthRemoteDataSource _auth;
  Future<bool>? _inFlight;

  @override
  bool get hasSession => SessionController.isLoggedIn;

  /// Single-flight: concurrent callers share one request, so an install
  /// never creates two anonymous accounts.
  @override
  Future<bool> ensureSession() {
    if (hasSession) return Future.value(true);
    return _inFlight ??= _signIn().whenComplete(() => _inFlight = null);
  }

  Future<bool> _signIn() async {
    try {
      final tokens = await _auth.signInAnonymously(await _installationId());
      await SessionController.saveTokens(
        access: tokens.accessToken,
        refresh: tokens.refreshToken,
      );
      log.success('Anonymous account ready (${tokens.userId})');
      return true;
    } catch (e) {
      log.warning('Anonymous sign-in failed: $e');
      return false;
    }
  }

  Future<String> _installationId() async {
    final settings = SettingsController.settings;
    if (settings.installationId != null) return settings.installationId!;
    final rnd = Random.secure();
    final id = List.generate(
      16,
      (_) => rnd.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await SettingsController.save(settings.copyWith(installationId: id));
    return id;
  }
}
