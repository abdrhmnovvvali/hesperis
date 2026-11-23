import '../../contracts/progress/progress_contract.dart';
import '../../data_sources/local/progress/progress_local_data_source.dart';
import '../../models/local/daily_progress_model.dart';

class ProgressRepository implements ProgressContract {
  ProgressRepository(this._local);

  final ProgressLocalDataSource _local;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  DailyProgressModel forDay(DateTime day) {
    final key = DailyProgressModel.keyFor(day);
    return _local.read(key) ?? DailyProgressModel(date: key);
  }

  @override
  Future<DailyProgressModel> update(
    DateTime day,
    DailyProgressModel Function(DailyProgressModel current) change,
  ) async {
    final next = change(forDay(day));
    await _local.write(next);
    return next;
  }

  @override
  int currentStreak(DateTime today) {
    var day = _day(today);
    if (!forDay(day).countsForStreak) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (forDay(day).countsForStreak) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  @override
  int longestStreak() {
    final days =
        _local
            .all()
            .where((p) => p.countsForStreak)
            .map((p) => DateTime.parse(p.date))
            .toList()
          ..sort();
    var best = 0;
    var run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  @override
  List<DailyProgressModel> history(DateTime today, int days) => [
    for (var i = days - 1; i >= 0; i--)
      forDay(_day(today).subtract(Duration(days: i))),
  ];

  @override
  int get totalActiveDays => _local.all().where((p) => p.stepsDone > 0).length;
}
