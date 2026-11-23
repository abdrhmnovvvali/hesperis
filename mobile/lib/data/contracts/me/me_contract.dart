import '../../models/local/me/love_test_result_model.dart';
import '../../models/local/me/me_prefs_model.dart';
import '../../models/local/me/shadow_draft_model.dart';

/// Local-only data of the Me section (prefs, test results, account wipe).
abstract interface class MeContract {
  Future<MePrefsModel> prefs();

  Future<void> savePrefs(MePrefsModel prefs);

  Future<LoveTestResultModel?> loveTestResult();

  Future<void> saveLoveTestResult(LoveTestResultModel result);

  Future<ShadowDraftModel?> shadowDraft();

  /// `null` removes the draft.
  Future<void> saveShadowDraft(ShadowDraftModel? draft);

  /// Deletes everything this install knows about the user (journal,
  /// progress, profile, tokens, Me prefs) and resets onboarding.
  Future<void> deleteAccount();

  /// Signs out: the server account stays (restorable with Apple / Google),
  /// this install's session ends and everything stored on the device is
  /// wiped, like [deleteAccount] without deleting the server account.
  Future<void> signOut();
}
