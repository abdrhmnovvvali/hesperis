import 'dart:convert';

import '../../../../core/constants/hive_keys.dart';
import 'lazy_box.dart';

/// Favorite affirmation ids, stored as a JSON list under one key of the
/// shared `favoritesBox`.
class AffirmationFavoritesDataSource {
  AffirmationFavoritesDataSource({String boxName = HiveKeys.favoritesBox})
    : _lazy = LazyStringBox(boxName);

  final LazyStringBox _lazy;

  static const _key = 'ritual_affirmations';

  Future<Set<String>> read() async {
    final raw = (await _lazy.box).get(_key);
    if (raw == null) return {};
    try {
      return (json.decode(raw) as List).cast<String>().toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> write(Set<String> ids) async =>
      (await _lazy.box).put(_key, json.encode(ids.toList()));
}
