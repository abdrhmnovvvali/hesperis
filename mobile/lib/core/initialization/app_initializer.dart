import 'package:flutter/widgets.dart';

import '../helpers/logger.dart';
import 'initializer.dart';
import 'initializers/account_sync_initializer.dart';
import 'initializers/bloc_observer_initializer.dart';
import 'initializers/device_orientation_initializer.dart';
import 'initializers/error_handlers_initializer.dart';
import 'initializers/firebase_initializer.dart';
import 'initializers/hive_initializer.dart';
import 'initializers/locator_initializer.dart';
import 'initializers/notifications_initializer.dart';
import 'initializers/sentry_initializer.dart';
import 'initializers/widgets_binding_initializer.dart';

/// Runs initializers in dependency-ordered phases, then launches the app.
///
/// ```
/// Phase 0 (first)     → WidgetsBinding
/// Phase 1 (parallel)  → Bloc observer, Error handlers, Orientation, Hive,
///                       Firebase (failure-tolerant)
/// Phase 2 (sequential)→ Locator (needs Hive), account sync (background),
///                       notifications (needs Firebase + locator)
/// Phase 3 (final)     → Sentry + runApp
/// ```
class AppInitializer {
  const AppInitializer._();

  static Future<void> run(Widget app) async {
    final stopwatch = Stopwatch()..start();

    await _run(const WidgetsBindingInitializer());

    await Future.wait(
      const <Initializer>[
        BlocObserverInitializer(),
        ErrorHandlersInitializer(),
        DeviceOrientationInitializer(),
        HiveInitializer(),
        FirebaseInitializer(),
      ].map(_run),
    );

    await _run(const LocatorInitializer());
    await _run(const AccountSyncInitializer());
    await _run(const NotificationsInitializer());

    log.success('Initialized in ${stopwatch.elapsedMilliseconds}ms');
    await _run(SentryInitializer(app));
  }

  static Future<void> _run(Initializer initializer) async {
    try {
      await initializer.initialize();
    } catch (e, s) {
      log.error('${initializer.runtimeType} failed: $e\n$s');
      rethrow;
    }
  }
}
