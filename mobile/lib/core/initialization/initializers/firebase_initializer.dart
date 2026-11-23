import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../config/firebase_options.dart';
import '../../helpers/logger.dart';
import '../initializer.dart';

/// Firebase core + FCM presentation options. Push is optional: on failure
/// the app runs without it (the push data source checks `Firebase.apps`).
class FirebaseInitializer implements Initializer {
  const FirebaseInitializer();

  @override
  Future<void> initialize() async {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options == null) return;
    try {
      await Firebase.initializeApp(options: options);
      // iOS: show banners for pushes that arrive while the app is open.
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
    } catch (e, s) {
      log.warning('Firebase init failed, push disabled: $e\n$s');
    }
  }
}
