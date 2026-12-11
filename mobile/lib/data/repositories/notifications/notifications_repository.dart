import 'dart:async';

import '../../../core/controllers/settings_controller.dart';
import '../../../core/helpers/logger.dart';
import '../../../router/notification_routes.dart';
import '../../contracts/notifications/notifications_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/local/me/me_local_data_source.dart';
import '../../data_sources/local/notifications/device_timezone_data_source.dart';
import '../../data_sources/remote/notifications/notifications_remote_data_source.dart';
import '../../data_sources/remote/notifications/push_data_source.dart';
import '../../models/local/me/me_prefs_model.dart';
import '../../models/notifications/notification_settings_model.dart';
import '../../models/notifications/push_models.dart';

class NotificationsRepository implements NotificationsContract {
  NotificationsRepository(
    this._push,
    this._remote,
    this._session,
    this._prefs,
    this._timezone,
  );

  final PushDataSource _push;
  final NotificationsRemoteDataSource _remote;
  final SessionContract _session;
  final MeLocalDataSource _prefs;
  final DeviceTimezoneDataSource _timezone;

  StreamSubscription<String>? _refreshSub;
  Future<void>? _syncing;

  /// Bumped by every [syncSettings]; only the newest PATCH clears pending.
  int _generation = 0;

  @override
  Future<bool> isPermitted() async {
    try {
      return await _push.permission() == PushPermission.granted;
    } catch (e) {
      log.warning('Push permission check failed: $e');
      return false;
    }
  }

  /// Set by [deferPrompt]; in memory only, so the next launch asks.
  bool _deferred = false;

  @override
  void deferPrompt() => _deferred = true;

  @override
  Future<void> promptIfUndecided() async {
    if (_deferred) return;
    try {
      if (await _push.permission() != PushPermission.notDetermined) return;
    } catch (e) {
      log.warning('Push permission check failed: $e');
      return;
    }
    if (await requestPermissionAndRegister()) await syncSettings();
  }

  @override
  Future<bool> requestPermissionAndRegister() async {
    final PushPermission result;
    try {
      result = await _push.requestPermission();
    } catch (e) {
      log.warning('Push permission request failed: $e');
      return false;
    }
    if (result != PushPermission.granted) return false;
    // The prompt is answered; the network part must not hold the UI.
    unawaited(_register());
    return true;
  }

  @override
  Future<void> registerIfPermitted() async {
    if (!SettingsController.onboardCompleted) return;
    if (await isPermitted()) {
      await _register();
      // Time zone and language can change between launches.
      await syncSettings();
    } else if (SettingsController.settings.notificationsSyncPending) {
      await syncSettings();
    }
  }

  Future<void> _register() async {
    try {
      final platform = _push.platform;
      if (platform == null) return;
      _refreshSub ??= _push.onTokenRefresh.listen(
        (token) => _putToken(token, platform),
      );
      final token = await _push.getToken();
      if (token != null) await _putToken(token, platform);
    } catch (e) {
      log.warning('Push registration failed: $e');
    }
  }

  Future<void> _putToken(String token, PushPlatform platform) async {
    try {
      if (!await _session.ensureSession()) return;
      await _remote.putDevice(token, platform);
      log.success('Push token registered');
    } catch (e) {
      log.warning('Push token registration deferred: $e');
    }
  }

  @override
  Future<void> syncSettings([MePrefsModel? prefs]) async {
    final generation = ++_generation;
    // Serialized in call order (the chain is fixed before the first await):
    // a slow earlier PATCH must never land after a newer one.
    final previous = _syncing;
    final current = _syncing = () async {
      await _setPending(true);
      // Before onboarding ends there is no account to sync to yet; the
      // pending flag carries the change over.
      if (!SettingsController.onboardCompleted) return;
      await previous;
      // A newer call sends the full, newer state anyway.
      if (generation != _generation) return;
      await _patch(prefs, generation);
    }();
    await current;
    if (identical(_syncing, current)) _syncing = null;
  }

  Future<void> _patch(MePrefsModel? prefs, int generation) async {
    try {
      final body = NotificationSettingsModel.fromPrefs(
        prefs ?? await _prefs.prefs(),
        timezone: await _timezone.current(),
        language: SettingsController.language,
      );
      if (!await _session.ensureSession()) return;
      await _remote.patchSettings(body);
      if (generation == _generation) await _setPending(false);
      log.success('Notification settings synced');
    } catch (e) {
      log.warning('Notification settings sync deferred: $e');
    }
  }

  @override
  Future<void> unregister() async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    try {
      final token = await _push.getToken();
      if (token != null && _session.hasSession) {
        await _remote.deleteDevice(token);
      }
    } catch (e) {
      log.warning('Push token unregister failed: $e');
    }
    try {
      // A new token is issued next time; the old one stops working.
      await _push.deleteToken();
    } catch (e) {
      log.warning('Push token delete failed: $e');
    }
  }

  @override
  Future<String?> takeLaunchRoute() async {
    try {
      return NotificationRoutes.resolve(await _push.initialMessageData());
    } catch (e) {
      log.warning('Initial push unavailable: $e');
      return null;
    }
  }

  @override
  Stream<String> get openedRoutes => _push.openedMessageData
      .map(NotificationRoutes.resolve)
      .where((r) => r != null)
      .cast<String>();

  Future<void> _setPending(bool value) async {
    final settings = SettingsController.settings;
    if (settings.notificationsSyncPending == value) return;
    await SettingsController.save(
      settings.copyWith(notificationsSyncPending: value),
    );
  }
}
