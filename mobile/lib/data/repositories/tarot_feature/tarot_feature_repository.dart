import '../../contracts/tarot_feature/tarot_feature_contract.dart';
import '../../data_sources/local/tarot_feature/tarot_feature_local_data_source.dart';
import '../../models/local/daily_progress_model.dart';
import '../../models/local/tarot_feature/tarot_readings_model.dart';

class TarotFeatureRepository implements TarotFeatureContract {
  TarotFeatureRepository(this._local);

  final TarotFeatureLocalDataSource _local;

  @override
  Future<Set<String>> favorites() => _local.favorites();

  @override
  Future<bool> toggleFavorite(String cardId) async {
    final ids = await _local.favorites();
    final added = ids.add(cardId);
    if (!added) ids.remove(cardId);
    await _local.saveFavorites(ids);
    return added;
  }

  @override
  Future<TarotReadingsModel> readings(DateTime day) async {
    final key = DailyProgressModel.keyFor(day);
    return await _local.readings(key) ?? TarotReadingsModel(date: key);
  }

  @override
  Future<bool> consumeReading(DateTime day) async {
    final current = await readings(day);
    if (!current.canRead) return false;
    await _local.saveReadings(current.copyWith(used: current.used + 1));
    return true;
  }
}
