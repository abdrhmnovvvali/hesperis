import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../../../core/constants/hive_keys.dart';
import '../../../models/local/tarot_feature/tarot_readings_model.dart';

/// Tarot entries in [HiveKeys.favoritesBox] (opened lazily on first use).
class TarotFeatureLocalDataSource {
  TarotFeatureLocalDataSource([Future<Box<String>> Function()? openBox])
    : _openBox = openBox ?? (() => Hive.openBox<String>(HiveKeys.favoritesBox));

  final Future<Box<String>> Function() _openBox;
  Future<Box<String>>? _box;

  static const _favoritesKey = 'tarot_favorites';
  static const _readingsKey = 'tarot_readings';

  Future<Box<String>> get _ready => _box ??= _openBox();

  Future<Set<String>> favorites() async {
    final raw = (await _ready).get(_favoritesKey);
    if (raw == null) return {};
    try {
      return (json.decode(raw) as List).cast<String>().toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> saveFavorites(Set<String> ids) async =>
      (await _ready).put(_favoritesKey, json.encode(ids.toList()));

  /// The stored quota, or null when it belongs to another day.
  Future<TarotReadingsModel?> readings(String dateKey) async {
    final raw = (await _ready).get(_readingsKey);
    if (raw == null) return null;
    try {
      final model = TarotReadingsModel.fromJson(json.decode(raw));
      return model.date == dateKey ? model : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveReadings(TarotReadingsModel model) async =>
      (await _ready).put(_readingsKey, json.encode(model.toJson()));
}
