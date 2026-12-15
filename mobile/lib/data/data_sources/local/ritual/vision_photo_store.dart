import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Vision board photos, kept only in the app's private documents folder.
/// The board stores file names; the folder is resolved on [init] because
/// the container path changes between installs and updates.
class VisionPhotoStore {
  VisionPhotoStore({this._root, ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  Directory? _root;
  Directory? _dir;
  final _random = Random();

  Future<Directory> init() async {
    if (_dir != null) return _dir!;
    final root = _root ??= await getApplicationDocumentsDirectory();
    return _dir = await Directory('${root.path}/vision')
        .create(recursive: true);
  }

  /// Valid after [init].
  File file(String name) => File('${_dir!.path}/$name');

  /// Lets the user pick up to [limit] photos from the library and copies
  /// resized JPEGs into the vision folder. Empty when cancelled.
  Future<List<String>> pickMany({int limit = 10}) async {
    final picked = await _picker.pickMultiImage(
      limit: limit,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    return [
      for (final p in picked.take(limit)) await save(await p.readAsBytes()),
    ];
  }

  Future<String> save(Uint8List bytes) async {
    final dir = await init();
    final name =
        '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        '${_random.nextInt(1 << 20).toRadixString(36)}.jpg';
    await File('${dir.path}/$name').writeAsBytes(bytes, flush: true);
    return name;
  }

  Future<void> delete(String name) async {
    await init();
    final f = file(name);
    if (f.existsSync()) await f.delete();
  }

  /// Writes an exported board image to the temp folder for sharing.
  Future<File> writeExport(Uint8List png) async {
    final tmp = await getTemporaryDirectory();
    final f = File(
      '${tmp.path}/hesperis_vision_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    return f.writeAsBytes(png, flush: true);
  }
}
