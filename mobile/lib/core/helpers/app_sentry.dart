import 'package:sentry_flutter/sentry_flutter.dart';

import 'configs.dart';

class AppSentry {
  const AppSentry._();

  static bool get isEnabled => Configs.sentryDsn.isNotEmpty;

  static Future<void> captureError(Object error, StackTrace? stackTrace) async {
    if (!isEnabled) return;
    await Sentry.captureException(error, stackTrace: stackTrace);
  }
}
