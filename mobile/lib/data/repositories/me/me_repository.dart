import '../../../core/helpers/logger.dart';
import '../../contracts/me/me_contract.dart';
import '../../data_sources/local/me/me_local_data_source.dart';
import '../../models/local/me/love_test_result_model.dart';
import '../../models/local/me/me_prefs_model.dart';
import '../../models/local/me/shadow_draft_model.dart';

/// One step of the account wipe (clear a box, drop tokens…).
typedef WipeStep = Future<void> Function();

class MeRepository implements MeContract {
  MeRepository(
    this._local, [
    this._wipeSteps = const [],
    this._remoteDelete,
    this._remoteSignOut,
  ]);

  final MeLocalDataSource _local;
  final List<WipeStep> _wipeSteps;

  /// `DELETE /me`. Runs first; if it fails nothing local is wiped, so the
  /// user can retry instead of leaving orphaned data on the server.
  final WipeStep? _remoteDelete;

  /// `POST /auth/logout`. Best effort: signing out works offline too.
  final WipeStep? _remoteSignOut;

  @override
  Future<MePrefsModel> prefs() => _local.prefs();

  @override
  Future<void> savePrefs(MePrefsModel prefs) => _local.savePrefs(prefs);

  @override
  Future<LoveTestResultModel?> loveTestResult() => _local.loveTest();

  @override
  Future<void> saveLoveTestResult(LoveTestResultModel result) =>
      _local.saveLoveTest(result);

  @override
  Future<ShadowDraftModel?> shadowDraft() => _local.shadowDraft();

  @override
  Future<void> saveShadowDraft(ShadowDraftModel? draft) =>
      _local.saveShadowDraft(draft);

  /// Deletes the server account first, then runs every local wipe step
  /// even if one fails, and rethrows the first local error.
  @override
  Future<void> deleteAccount() async {
    await _remoteDelete?.call();
    await _wipe();
  }

  @override
  Future<void> signOut() async {
    try {
      await _remoteSignOut?.call();
    } catch (e) {
      log.warning('Server sign-out failed: $e');
    }
    await _wipe();
  }

  /// Runs every local wipe step even if one fails, then rethrows the first
  /// error.
  Future<void> _wipe() async {
    Object? firstError;
    for (final step in [..._wipeSteps, _local.clear]) {
      try {
        await step();
      } catch (e, s) {
        log.error('Wipe step failed: $e\n$s');
        firstError ??= e;
      }
    }
    if (firstError != null) throw firstError;
  }
}
