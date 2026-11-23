import 'dart:convert';

import '../../../../core/constants/hive_keys.dart';
import '../../../../core/helpers/logger.dart';
import '../ritual/lazy_box.dart';

/// Server astro JSON in `astroBox` (opened on first use), keyed by the
/// request inputs. Results are deterministic for the same inputs, so
/// entries never expire.
class AstroCacheDataSource {
  AstroCacheDataSource({String boxName = HiveKeys.astroBox})
    : _lazy = LazyStringBox(boxName);

  final LazyStringBox _lazy;

  Future<Object?> read(String key) async {
    try {
      final raw = (await _lazy.box).get(key);
      return raw == null ? null : json.decode(raw);
    } catch (e) {
      log.error('[astroBox] read $key failed: $e');
      return null;
    }
  }

  Future<void> write(String key, Object value) async {
    try {
      await (await _lazy.box).put(key, json.encode(value));
    } catch (e) {
      log.error('[astroBox] write $key failed: $e');
    }
  }
}
