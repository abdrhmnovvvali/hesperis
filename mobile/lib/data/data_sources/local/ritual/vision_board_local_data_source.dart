import '../../../../core/base/hive/base_hive.dart';
import '../../../../core/constants/hive_keys.dart';
import '../../../models/local/ritual/vision_board_model.dart';
import 'lazy_box.dart';

/// The vision board as one JSON document in `visionBoardBox`.
class VisionBoardLocalDataSource {
  VisionBoardLocalDataSource({String boxName = HiveKeys.visionBoardBox})
    : _lazy = LazyStringBox(boxName);

  final LazyStringBox _lazy;

  Future<BaseHive<VisionBoardModel>> get _hive async =>
      BaseHive(await _lazy.box, VisionBoardModel.fromJson);

  Future<VisionBoardModel> read() async =>
      (await _hive).getData() ?? const VisionBoardModel();

  Future<void> write(VisionBoardModel board) async =>
      (await _hive).saveData(board);
}
