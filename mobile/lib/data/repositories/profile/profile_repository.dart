import 'dart:async';

import '../../../core/controllers/settings_controller.dart';
import '../../../core/helpers/logger.dart';
import '../../contracts/profile/profile_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/local/profile/profile_local_data_source.dart';
import '../../data_sources/remote/account/account_remote_data_source.dart';
import '../../models/local/user_profile_local_model.dart';

/// Device is the source of truth; the server gets a copy for restore and
/// server-side features (natal chart, personal messages).
class ProfileRepository implements ProfileContract {
  ProfileRepository(this._local, this._remote, this._session);

  final ProfileLocalDataSource _local;
  final AccountRemoteDataSource _remote;
  final SessionContract _session;

  @override
  UserProfileLocalModel? get current => _local.read();

  @override
  Future<void> save(UserProfileLocalModel profile) async {
    final ok = await _local.write(profile);
    if (!ok) throw StateError('Profile could not be saved');
    await _setPending(true);
    // Never block the UI on the network.
    unawaited(syncPending());
  }

  @override
  Future<void> syncPending() async {
    final profile = current;
    if (profile == null || !SettingsController.settings.profileSyncPending) {
      return;
    }
    try {
      if (!await _session.ensureSession()) return;
      await _remote.putProfile(profile, SettingsController.language);
      await _setPending(false);
      log.success('Profile synced');
    } catch (e) {
      log.warning('Profile sync deferred: $e');
    }
  }

  Future<void> _setPending(bool value) => SettingsController.save(
    SettingsController.settings.copyWith(profileSyncPending: value),
  );
}
