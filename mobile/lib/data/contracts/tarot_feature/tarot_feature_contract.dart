import '../../models/local/tarot_feature/tarot_readings_model.dart';

/// Tarot-only local state: favorite cards and the daily free-reading quota.
abstract interface class TarotFeatureContract {
  /// Ids of cards the user bookmarked.
  Future<Set<String>> favorites();

  /// Toggles [cardId]; returns `true` when it is now a favorite.
  Future<bool> toggleFavorite(String cardId);

  /// Today's free spread quota.
  Future<TarotReadingsModel> readings(DateTime day);

  /// Uses one free reading. Returns `false` when none are left.
  Future<bool> consumeReading(DateTime day);
}
