import '../../models/local/ritual/vision_board_model.dart';

abstract interface class VisionBoardContract {
  Future<VisionBoardModel> load();

  Future<VisionBoardModel> rename(String title);

  Future<VisionBoardModel> add(VisionItemModel item);

  Future<VisionBoardModel> remove(String id);

  Future<VisionBoardModel> toggleGoal(String itemId, int goalIndex);
}
