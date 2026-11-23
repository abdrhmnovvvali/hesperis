import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../helpers/logger.dart';
import '../model/base_model.dart';

/// Many [BaseModel]s in one box, addressed by key (date, id…).
class KeyedHive<T extends BaseModel> {
  KeyedHive(this._box, this._fromJson);

  final Box<String> _box;
  final T Function(dynamic) _fromJson;

  T? get(String key) {
    final raw = _box.get(key);
    if (raw == null) return null;
    try {
      return _fromJson(json.decode(raw));
    } catch (e) {
      log.error('[${_box.name}] corrupt entry $key: $e');
      return null;
    }
  }

  Future<void> put(String key, T value) =>
      _box.put(key, json.encode(value.toJson()));

  Future<void> delete(String key) => _box.delete(key);

  List<T> values() =>
      _box.keys.map((k) => get(k as String)).whereType<T>().toList();

  Iterable<String> get keys => _box.keys.cast<String>();

  Future<void> clear() => _box.clear();
}
