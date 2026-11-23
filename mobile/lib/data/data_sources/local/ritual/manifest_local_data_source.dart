import '../../../../core/base/hive/keyed_hive.dart';
import '../../../../core/constants/hive_keys.dart';
import '../../../models/local/ritual/manifest_state_model.dart';
import 'lazy_box.dart';

/// 369 / 555 runs in `manifestBox`, keyed by method id.
class ManifestLocalDataSource {
  ManifestLocalDataSource({String boxName = HiveKeys.manifestBox})
    : _lazy = LazyStringBox(boxName);

  final LazyStringBox _lazy;

  Future<KeyedHive<ManifestStateModel>> get _hive async =>
      KeyedHive(await _lazy.box, ManifestStateModel.fromJson);

  Future<ManifestStateModel?> read(ManifestMethod method) async =>
      (await _hive).get(method.id);

  Future<void> write(ManifestStateModel state) async =>
      (await _hive).put(state.method.id, state);

  Future<void> delete(ManifestMethod method) async =>
      (await _hive).delete(method.id);
}
