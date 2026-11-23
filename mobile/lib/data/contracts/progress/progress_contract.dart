import '../../models/local/daily_progress_model.dart';

abstract interface class ProgressContract {
  /// Today's progress (empty model if nothing saved yet).
  DailyProgressModel forDay(DateTime day);

  Future<DailyProgressModel> update(
    DateTime day,
    DailyProgressModel Function(DailyProgressModel current) change,
  );

  /// Consecutive days (ending today or yesterday) that count for the streak.
  int currentStreak(DateTime today);

  int longestStreak();

  /// Last [days] days, oldest first (missing days are empty models).
  List<DailyProgressModel> history(DateTime today, int days);

  int get totalActiveDays;
}
