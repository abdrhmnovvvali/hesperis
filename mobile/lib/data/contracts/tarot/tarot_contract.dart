import '../../models/content/tarot_card_model.dart';

abstract interface class TarotContract {
  /// All 78 cards in [languageCode] (cached after first load).
  Future<List<TarotCardModel>> deck(String languageCode);

  Future<TarotCardModel?> byId(String id, String languageCode);

  /// Same card for the same user + day; different tomorrow.
  Future<DrawnCard> dailyCard(
    DateTime day,
    String userSeed,
    String languageCode,
  );

  /// [count] distinct random cards, each possibly reversed.
  Future<List<DrawnCard>> draw(
    int count,
    String languageCode, {
    bool allowReversed = true,
  });
}
