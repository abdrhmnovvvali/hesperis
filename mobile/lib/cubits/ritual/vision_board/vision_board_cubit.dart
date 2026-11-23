import 'dart:math';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/ritual/vision_board_contract.dart';
import '../../../data/models/local/ritual/vision_board_model.dart';

class VisionBoardCubit extends BaseCubit<VisionBoardModel> {
  VisionBoardCubit(this._contract);

  final VisionBoardContract _contract;
  final _random = Random();

  Future<void> load() => run(_contract.load, requiresNetwork: false);

  Future<void> _apply(Future<VisionBoardModel> Function() change) async {
    final board = await change();
    if (!isClosed) emit(Success(board));
  }

  Future<void> rename(String title) => _apply(() => _contract.rename(title));

  Future<void> addQuote(String text, VisionCategory category) =>
      _add(VisionItemType.quote, category, text: text);

  Future<void> addGoals(List<String> goals, VisionCategory category) => _add(
    VisionItemType.goals,
    category,
    goals: [
      for (final g in goals)
        if (g.trim().isNotEmpty) VisionGoal(text: g.trim()),
    ],
  );

  Future<void> addMood(String caption, VisionCategory category, int palette) =>
      _add(VisionItemType.mood, category, text: caption, palette: palette);

  Future<void> _add(
    VisionItemType type,
    VisionCategory category, {
    String text = '',
    List<VisionGoal> goals = const [],
    int palette = 0,
  }) {
    final now = DateTime.now();
    return _apply(
      () => _contract.add(
        VisionItemModel(
          id:
              '${now.microsecondsSinceEpoch.toRadixString(36)}'
              '${_random.nextInt(1 << 20).toRadixString(36)}',
          type: type,
          category: category,
          createdAt: now,
          text: text.trim(),
          goals: goals,
          palette: palette,
        ),
      ),
    );
  }

  Future<void> remove(String id) => _apply(() => _contract.remove(id));

  Future<void> toggleGoal(String itemId, int index) =>
      _apply(() => _contract.toggleGoal(itemId, index));
}
