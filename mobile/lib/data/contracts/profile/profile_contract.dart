import '../../models/local/user_profile_local_model.dart';

abstract interface class ProfileContract {
  UserProfileLocalModel? get current;

  /// Saves locally (always) and pushes to the server in the background.
  Future<void> save(UserProfileLocalModel profile);

  /// Retries a server push that failed earlier (offline, server down).
  Future<void> syncPending();
}
