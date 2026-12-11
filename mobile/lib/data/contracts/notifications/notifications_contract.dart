import '../../models/local/me/me_prefs_model.dart';

/// Push notifications: OS permission, this install's FCM token on the
/// server, and the reminder settings the server schedules from.
abstract interface class NotificationsContract {
  Future<bool> isPermitted();

  /// Shows the OS prompt (if the user hasn't decided yet) and returns
  /// whether pushes are allowed. When allowed, the token is registered in
  /// the background.
  Future<bool> requestPermissionAndRegister();

  /// Entering the app: shows the OS prompt only if the user has never
  /// decided (e.g. skipped it in onboarding or restored an account), then
  /// registers and syncs settings when allowed. Never throws.
  Future<void> promptIfUndecided();

  /// The user chose "Later" in onboarding: [promptIfUndecided] stays quiet
  /// for the rest of this app session and asks on a later launch.
  void deferPrompt();

  /// App start: if permitted, (re)registers the token, listens for token
  /// refreshes and re-sends the settings (time zone / language may have
  /// changed). Otherwise only retries a pending settings sync. Never throws.
  Future<void> registerIfPermitted();

  /// Pushes the reminder settings ([prefs], or the saved ones) with the
  /// device time zone and app language. Offline → marked pending and
  /// retried on the next start. Never throws.
  Future<void> syncSettings([MePrefsModel? prefs]);

  /// Account deletion: stop pushes to this install. Best effort, never
  /// throws.
  Future<void> unregister();

  /// Route of the push that launched the app, if any (consumed once).
  Future<String?> takeLaunchRoute();

  /// Routes of pushes tapped while the app was in the background.
  Stream<String> get openedRoutes;
}
