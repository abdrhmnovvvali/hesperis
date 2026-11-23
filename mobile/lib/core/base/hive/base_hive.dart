import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../helpers/logger.dart';
import '../model/base_model.dart';

/// Stores a single [BaseModel] (or a list of them) as JSON in a Hive box.
class BaseHive<T extends BaseModel> {
  BaseHive(this._box, this._fromJson);

  final Box<String> _box;
  final T Function(dynamic) _fromJson;

  static const _key = 'data';

  Future<bool> saveData(T data) async {
    try {
      await _box.put(_key, json.encode(data.toJson()));
      return true;
    } catch (e, s) {
      log.error('[${_box.name}] save failed: $e\n$s');
      return false;
    }
  }

  T? getData() {
    try {
      final raw = _box.get(_key);
      return raw == null ? null : _fromJson(json.decode(raw));
    } catch (e, s) {
      log.error('[${_box.name}] read failed: $e\n$s');
      return null;
    }
  }

  Future<bool> saveListData(List<T> items) async {
    try {
      await _box.put(_key, json.encode(items.map((e) => e.toJson()).toList()));
      return true;
    } catch (e, s) {
      log.error('[${_box.name}] list save failed: $e\n$s');
      return false;
    }
  }

  List<T> getListData() {
    try {
      final raw = _box.get(_key);
      if (raw == null) return [];
      return (json.decode(raw) as List).map(_fromJson).toList();
    } catch (e, s) {
      log.error('[${_box.name}] list read failed: $e\n$s');
      return [];
    }
  }

  Future<void> clearData() => _box.clear();
}
