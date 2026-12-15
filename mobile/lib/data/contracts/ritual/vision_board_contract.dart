import 'dart:io';
import 'dart:typed_data';

import '../../models/local/ritual/vision_board_model.dart';

abstract interface class VisionBoardContract {
  Future<VisionBoardModel> load();

  Future<VisionBoardModel> rename(String title);

  Future<VisionBoardModel> add(VisionItemModel item);

  Future<VisionBoardModel> remove(String id);

  /// Removes several items at once, with their photo files.
  Future<VisionBoardModel> removeAll(Set<String> ids);

  Future<VisionBoardModel> toggleGoal(String itemId, int goalIndex);

  /// Picks up to [limit] photos from the library into private storage;
  /// their file names, empty when cancelled.
  Future<List<String>> pickPhotos({int limit});

  /// Deletes a picked photo that was not added to the board.
  Future<void> discardPhoto(String name);

  /// The photo's file; valid once [load] or [pickPhotos] has run.
  File photoFile(String name);

  /// Saves an exported board image for sharing.
  Future<File> saveExport(Uint8List png);
}
