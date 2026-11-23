import 'dart:async';

import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/contracts/session/session_contract.dart';
import '../../controllers/settings_controller.dart';
import '../../di/locator.dart';
import '../initializer.dart';

/// After onboarding: makes sure the install has a server session and pushes
/// any profile change that couldn't be sent earlier. Never blocks startup.
class AccountSyncInitializer implements Initializer {
  const AccountSyncInitializer();

  @override
  Future<void> initialize() async {
    if (!SettingsController.onboardCompleted) return;
    unawaited(() async {
      await locator<SessionContract>().ensureSession();
      await locator<ProfileContract>().syncPending();
    }());
  }
}
