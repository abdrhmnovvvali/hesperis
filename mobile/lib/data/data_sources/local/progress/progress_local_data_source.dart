import '../../../../core/base/hive/keyed_hive.dart';
import '../../../models/local/daily_progress_model.dart';

class ProgressLocalDataSource {
  ProgressLocalDataSource(this._hive);

  final KeyedHive<DailyProgressModel> _hive;

  DailyProgressModel? read(String dateKey) => _hive.get(dateKey);

  Future<void> write(DailyProgressModel model) => _hive.put(model.date, model);

  List<DailyProgressModel> all() => _hive.values();
}
