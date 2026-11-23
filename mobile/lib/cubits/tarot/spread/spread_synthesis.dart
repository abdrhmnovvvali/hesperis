import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import 'spread_models.dart';

/// Builds the "Ümumi mesaj" from the drawn cards with localized templates.
/// `tr` resolves a `LocaleKeys` value (usually `context.tr`).
class SpreadSynthesis {
  const SpreadSynthesis._();

  static String build(SpreadReading reading, String Function(String) tr) {
    final cards = reading.cards;
    if (cards.length < 3) return '';
    String keyword(int i) {
      final words = cards[i].card.keywords;
      return words.isEmpty ? cards[i].card.name : words.first.toLowerCase();
    }

    final body = tr(LocaleKeys.tarotSynthesis).fill({
      'first': cards[0].card.name,
      'firstKeyword': keyword(0),
      'second': cards[1].card.name,
      'secondKeyword': keyword(1),
      'third': cards[2].card.name,
      'thirdKeyword': keyword(2),
    });
    final reversed = cards.where((c) => c.reversed).length;
    final tail = switch (reversed) {
      0 => tr(LocaleKeys.tarotSynthesisFlow),
      1 => tr(LocaleKeys.tarotSynthesisOneReversed),
      _ => tr(LocaleKeys.tarotSynthesisManyReversed),
    };
    return '$body $tail';
  }
}
