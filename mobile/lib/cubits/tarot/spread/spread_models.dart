import 'package:equatable/equatable.dart';

import '../../../data/models/content/tarot_card_model.dart';

/// Spreads listed on the Tarot tab. Only [ppf] is free.
enum SpreadType {
  ppf('ppf', ['past', 'present', 'future'], premium: false),
  mindBodySpirit('mbs', ['mind', 'body', 'spirit']),
  love('love', ['you', 'partner', 'bond']),
  career('career', ['situation', 'challenge', 'advice']);

  const SpreadType(this.query, this.positions, {this.premium = true});

  /// Value of the `?type=` query parameter.
  final String query;

  /// Position ids; label keys are `tarot_pos_<id>`.
  final List<String> positions;
  final bool premium;

  int get size => positions.length;

  static SpreadType fromQuery(String? value) => SpreadType.values.firstWhere(
    (t) => t.query == value,
    orElse: () => SpreadType.ppf,
  );
}

/// A finished spread, passed to the result screen via `extra`.
class SpreadReading extends Equatable {
  const SpreadReading({
    required this.type,
    required this.cards,
    this.question = '',
  });

  final SpreadType type;
  final List<DrawnCard> cards;
  final String question;

  @override
  List<Object?> get props => [type, cards, question];
}
