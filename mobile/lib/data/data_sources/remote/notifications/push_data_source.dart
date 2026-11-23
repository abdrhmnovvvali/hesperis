import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/helpers/logger.dart';
import '../../../models/notifications/push_models.dart';

/// Firebase Cloud Messaging behind an interface, so repositories and tests
/// never touch platform channels. Push `data` maps are passed through as-is.
///
/// Uses FCM registration tokens (`getToken` / `onTokenRefresh` /
/// `deleteToken`), which firebase_messaging 17.1 marks deprecated in favour
/// of Firebase Installation IDs (`register` / `onRegistered`). The backend
/// sends to registration tokens, so we stay on them until it moves to FIDs.
abstract interface class PushDataSource {
  PushPlatform? get platform;

  Future<PushPermission> permission();

  /// Shows the OS prompt when the user hasn't decided yet.
  Future<PushPermission> requestPermission();

  /// `null` when push is unavailable (no Firebase, no APNs token yet).
  Future<String?> getToken();

  Stream<String> get onTokenRefresh;

  Future<void> deleteToken();

  /// Data of the push that launched the app from terminated state.
  Future<Map<String, dynamic>?> initialMessageData();

  /// Data of pushes tapped while the app was in the background.
  Stream<Map<String, dynamic>> get openedMessageData;
}

class FirebasePushDataSource implements PushDataSource {
  /// Firebase may have failed to start; every call then degrades to "off".
  bool get _available => Firebase.apps.isNotEmpty;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  PushPlatform? get platform => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => PushPlatform.ios,
    TargetPlatform.android => PushPlatform.android,
    _ => null,
  };

  static PushPermission _map(AuthorizationStatus s) => switch (s) {
    AuthorizationStatus.authorized ||
    AuthorizationStatus.provisional => PushPermission.granted,
    AuthorizationStatus.notDetermined => PushPermission.notDetermined,
    AuthorizationStatus.denied ||
    AuthorizationStatus.deniedPermanently => PushPermission.denied,
  };

  @override
  Future<PushPermission> permission() async {
    if (!_available) return PushPermission.denied;
    final settings = await _fcm.getNotificationSettings();
    return _map(settings.authorizationStatus);
  }

  @override
  Future<PushPermission> requestPermission() async {
    if (!_available) return PushPermission.denied;
    // Android 13+ shows the POST_NOTIFICATIONS prompt; older Android
    // reports authorized.
    final settings = await _fcm.requestPermission();
    return _map(settings.authorizationStatus);
  }

  @override
  Future<String?> getToken() async {
    if (!_available) return null;
    if (platform == PushPlatform.ios) {
      // FCM needs the APNs token first; it arrives shortly after the app
      // registers with APNs (never on some simulators).
      String? apns;
      for (var i = 0; i < 5 && apns == null; i++) {
        apns = await _fcm.getAPNSToken();
        if (apns == null) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }
      if (apns == null) {
        log.warning('No APNs token, skipping FCM registration');
        return null;
      }
    }
    // ignore: deprecated_member_use
    return _fcm.getToken();
  }

  @override
  Stream<String> get onTokenRefresh =>
      // ignore: deprecated_member_use
      _available ? _fcm.onTokenRefresh : const Stream.empty();

  @override
  Future<void> deleteToken() async {
    // ignore: deprecated_member_use
    if (_available) await _fcm.deleteToken();
  }

  @override
  Future<Map<String, dynamic>?> initialMessageData() async {
    if (!_available) return null;
    return (await _fcm.getInitialMessage())?.data;
  }

  @override
  Stream<Map<String, dynamic>> get openedMessageData => _available
      ? FirebaseMessaging.onMessageOpenedApp.map((m) => m.data)
      : const Stream.empty();
}
