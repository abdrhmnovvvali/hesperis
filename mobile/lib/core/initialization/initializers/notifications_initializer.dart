import 'dart:async';

import '../../../data/contracts/notifications/notifications_contract.dart';
import '../../../router/app_router.dart';
import '../../controllers/settings_controller.dart';
import '../../di/locator.dart';
import '../../helpers/logger.dart';
import '../../helpers/push_navigation.dart';
import '../initializer.dart';

/// Push taps (cold start + background) and the per-launch token / settings
/// refresh. Runs after the locator and Firebase; never blocks startup on
/// the network.
class NotificationsInitializer implements Initializer {
  const NotificationsInitializer();

  @override
  Future<void> initialize() async {
    try {
      final notifications = locator<NotificationsContract>();

      notifications.openedRoutes.listen(_open);

      // Cold start from a tapped push: the splash screen opens it.
      PushNavigation.launchRoute = await notifications
          .takeLaunchRoute()
          .timeout(const Duration(seconds: 2), onTimeout: () => null);

      if (SettingsController.onboardCompleted) {
        unawaited(notifications.registerIfPermitted());
      }
    } catch (e, s) {
      log.warning('Notifications init failed: $e\n$s');
    }
  }

  static void _open(String route) {
    if (!SettingsController.onboardCompleted) return;
    final current = appRouter.routeInformationProvider.value.uri.path;
    if (current == AppRoutes.splash) {
      // Splash is still deciding; let it open the push route.
      PushNavigation.launchRoute = route;
    } else {
      appRouter.go(route);
    }
  }
}
