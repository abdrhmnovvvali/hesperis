import 'dart:math';

import '../../../core/utils/stable_hash.dart';
import '../../contracts/tarot/tarot_contract.dart';
import '../../data_sources/local/tarot/tarot_content_data_source.dart';
import '../../models/content/tarot_card_model.dart';

class TarotRepository implements TarotContract {
  TarotRepository(this._content, [Random? random])
    : _random = random ?? Random.secure();

  final TarotContentDataSource _content;
  final Random _random;
  final Map<String, List<TarotCardModel>> _cache = {};

  @override
  Future<List<TarotCardModel>> deck(String languageCode) async =>
      _cache[languageCode] ??= await _content.load(languageCode);

  @override
  Future<TarotCardModel?> byId(String id, String languageCode) async {
    for (final card in await deck(languageCode)) {
      if (card.id == id) return card;
    }
    return null;
  }

  @override
  Future<DrawnCard> dailyCard(
    DateTime day,
    String userSeed,
    String languageCode,
  ) async {
    final cards = await deck(languageCode);
    final seed = stableHash([day.year, day.month, day.day, userSeed]);
    final rnd = Random(seed);
    return DrawnCard(
      cards[rnd.nextInt(cards.length)],
      reversed: rnd.nextDouble() < 0.25,
    );
  }

  @override
  Future<List<DrawnCard>> draw(
    int count,
    String languageCode, {
    bool allowReversed = true,
  }) async {
    final cards = [...await deck(languageCode)]..shuffle(_random);
    return [
      for (final card in cards.take(count))
        DrawnCard(card, reversed: allowReversed && _random.nextDouble() < 0.3),
    ];
  }
}
