import 'dart:io';
import 'dart:typed_data';

import '../../contracts/ritual/vision_board_contract.dart';
import '../../data_sources/local/ritual/vision_board_local_data_source.dart';
import '../../data_sources/local/ritual/vision_photo_store.dart';
import '../../models/local/ritual/vision_board_model.dart';

class VisionBoardRepository implements VisionBoardContract {
  VisionBoardRepository(this._local, [VisionPhotoStore? photos])
    : _photos = photos ?? VisionPhotoStore();

  final VisionBoardLocalDataSource _local;
  final VisionPhotoStore _photos;

  Future<VisionBoardModel> _save(VisionBoardModel board) async {
    await _local.write(board);
    return board;
  }

  @override
  Future<VisionBoardModel> load() async {
    final board = await _local.read();
    // Photo tiles need the folder resolved before they are drawn; picking
    // a photo resolves it too.
    if (board.items.any((e) => e.photo != null)) await _photos.init();
    return board;
  }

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
  Future<VisionBoardModel> remove(String id) => removeAll({id});

  @override
  Future<VisionBoardModel> removeAll(Set<String> ids) async {
    final board = await _local.read();
    for (final item in board.items) {
      if (ids.contains(item.id) && item.photo != null) {
        await _photos.delete(item.photo!);
      }
    }
    return _save(
      board.copyWith(
        items: board.items.where((e) => !ids.contains(e.id)).toList(),
      ),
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

  @override
  Future<List<String>> pickPhotos({int limit = 10}) =>
      _photos.pickMany(limit: limit);

  @override
  Future<void> discardPhoto(String name) => _photos.delete(name);

  @override
  File photoFile(String name) => _photos.file(name);

  @override
  Future<File> saveExport(Uint8List png) => _photos.writeExport(png);
}
