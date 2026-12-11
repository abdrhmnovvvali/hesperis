import 'dart:convert';

import '../../../../core/constants/hive_keys.dart';
import '../../../../core/helpers/logger.dart';
import '../ritual/lazy_box.dart';

/// Server AI texts kept on the device until they go stale (a day's
/// horoscope until the next midnight, an unlocked analysis for a month), so
/// opening the app again doesn't download them again. Expired entries are
/// dropped on read and once per launch.
class AiCacheDataSource {
  AiCacheDataSource({
    String boxName = HiveKeys.aiCacheBox,
    DateTime Function()? clock,
  }) : _lazy = LazyStringBox(boxName),
       _now = clock ?? DateTime.now;

  final LazyStringBox _lazy;
  final DateTime Function() _now;
  Future<void>? _purge;

  static const _expires = 'e';
  static const _data = 'd';

  /// The stored JSON for [key], or null when missing or expired.
  Future<Object?> read(String key) async {
    try {
      await (_purge ??= purgeExpired());
      final box = await _lazy.box;
      final raw = box.get(key);
      if (raw == null) return null;
      final entry = json.decode(raw) as Map<String, dynamic>;
      if (_expired(entry)) {
        await box.delete(key);
        return null;
      }
      return entry[_data];
    } catch (e) {
      log.error('[aiCache] read $key failed: $e');
      return null;
    }
  }

  Future<void> write(String key, Object value, DateTime expiresAt) async {
    try {
      final entry = {_expires: expiresAt.millisecondsSinceEpoch, _data: value};
      await (await _lazy.box).put(key, json.encode(entry));
    } catch (e) {
      log.error('[aiCache] write $key failed: $e');
    }
  }

  /// Deletes every expired (or unreadable) entry.
  Future<void> purgeExpired() async {
    try {
      final box = await _lazy.box;
      final stale = [
        for (final key in box.keys)
          if (_staleRaw(box.get(key))) key,
      ];
      if (stale.isNotEmpty) await box.deleteAll(stale);
    } catch (e) {
      log.error('[aiCache] purge failed: $e');
    }
  }

  bool _staleRaw(String? raw) {
    if (raw == null) return true;
    try {
      return _expired(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return true;
    }
  }

  bool _expired(Map<String, dynamic> entry) {
    final at = (entry[_expires] as num?)?.toInt();
    return at == null ||
        !_now().isBefore(DateTime.fromMillisecondsSinceEpoch(at));
  }
}
