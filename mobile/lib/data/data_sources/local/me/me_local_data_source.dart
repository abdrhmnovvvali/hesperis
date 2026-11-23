import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../../../core/helpers/logger.dart';
import '../../../models/local/me/love_test_result_model.dart';
import '../../../models/local/me/me_prefs_model.dart';
import '../../../models/local/me/shadow_draft_model.dart';

/// The Me feature's own box (prefs + test results). Opened lazily on first
/// use so app start-up does not wait for it.
class MeLocalDataSource {
  MeLocalDataSource([Future<Box<String>> Function()? open])
    : _open = open ?? (() => Hive.openBox<String>(boxName));

  static const boxName = 'meBox';
  static const _prefsKey = 'prefs';
  static const _loveTestKey = 'love_test';
  static const _shadowDraftKey = 'shadow_draft';

  final Future<Box<String>> Function() _open;
  Box<String>? _box;

  Future<Box<String>> get _ready async => _box ??= await _open();

  Future<T?> _read<T>(String key, T Function(dynamic) fromJson) async {
    final raw = (await _ready).get(key);
    if (raw == null) return null;
    try {
      return fromJson(json.decode(raw));
    } catch (e) {
      log.error('[$boxName] corrupt $key: $e');
      return null;
    }
  }

  Future<MePrefsModel> prefs() async =>
      await _read(_prefsKey, MePrefsModel.fromJson) ?? const MePrefsModel();

  Future<void> savePrefs(MePrefsModel prefs) async =>
      (await _ready).put(_prefsKey, json.encode(prefs.toJson()));

  Future<LoveTestResultModel?> loveTest() =>
      _read(_loveTestKey, LoveTestResultModel.fromJson);

  Future<void> saveLoveTest(LoveTestResultModel result) async =>
      (await _ready).put(_loveTestKey, json.encode(result.toJson()));

  Future<ShadowDraftModel?> shadowDraft() =>
      _read(_shadowDraftKey, ShadowDraftModel.fromJson);

  Future<void> saveShadowDraft(ShadowDraftModel? draft) async {
    final box = await _ready;
    if (draft == null) {
      await box.delete(_shadowDraftKey);
    } else {
      await box.put(_shadowDraftKey, json.encode(draft.toJson()));
    }
  }

  Future<void> clear() async => (await _ready).clear();
}
