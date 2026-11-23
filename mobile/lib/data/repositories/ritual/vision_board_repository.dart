import '../../contracts/ritual/vision_board_contract.dart';
import '../../data_sources/local/ritual/vision_board_local_data_source.dart';
import '../../models/local/ritual/vision_board_model.dart';

class VisionBoardRepository implements VisionBoardContract {
  VisionBoardRepository(this._local);

  final VisionBoardLocalDataSource _local;

  Future<VisionBoardModel> _save(VisionBoardModel board) async {
    await _local.write(board);
    return board;
  }

  @override
  Future<VisionBoardModel> load() => _local.read();

  @override
  Future<VisionBoardModel> rename(String title) async {
    final board = await _local.read();
    final t = title.trim();
    return _save(
      VisionBoardModel(title: t.isEmpty ? null : t, items: board.items),
    );
  }

  @override
  Future<VisionBoardModel> add(VisionItemModel item) async {
    final board = await _local.read();
    return _save(board.copyWith(items: [...board.items, item]));
  }

  @override
  Future<VisionBoardModel> remove(String id) async {
    final board = await _local.read();
    return _save(
      board.copyWith(items: board.items.where((e) => e.id != id).toList()),
    );
  }

  @override
  Future<VisionBoardModel> toggleGoal(String itemId, int goalIndex) async {
    final board = await _local.read();
    return _save(
      board.copyWith(
        items: [
          for (final item in board.items)
            if (item.id == itemId &&
                goalIndex >= 0 &&
                goalIndex < item.goals.length)
              item.copyWith(
                goals: [
                  for (var i = 0; i < item.goals.length; i++)
                    i == goalIndex ? item.goals[i].toggled() : item.goals[i],
                ],
              )
            else
              item,
        ],
      ),
    );
  }
}
