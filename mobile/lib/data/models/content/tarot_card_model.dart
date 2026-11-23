import 'package:equatable/equatable.dart';

enum TarotArcana { major, minor }

enum TarotSuit { cups, swords, wands, pentacles }

enum YesNo { yes, no, maybe }

/// One of the 78 cards, localized. Content: `assets/content/tarot/{lang}.json`.
class TarotCardModel extends Equatable {
  const TarotCardModel({
    required this.id,
    required this.arcana,
    required this.number,
    required this.name,
    required this.keywords,
    required this.upright,
    required this.reversed,
    required this.question,
    required this.yesNo,
    this.suit,
    this.love,
    this.career,
  });

  /// `major_17`, `cups_05` …
  final String id;
  final TarotArcana arcana;
  final TarotSuit? suit;

  /// Major: 0–21. Minor: 1 (Ace) … 14 (King).
  final int number;
  final String name;
  final List<String> keywords;
  final String upright;
  final String reversed;
  final String? love;
  final String? career;
  final String question;
  final YesNo yesNo;

  bool get isMajor => arcana == TarotArcana.major;

  static const _roman = [
    '0',
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
    'VIII',
    'IX',
    'X',
    'XI',
    'XII',
    'XIII',
    'XIV',
    'XV',
    'XVI',
    'XVII',
    'XVIII',
    'XIX',
    'XX',
    'XXI',
  ];

  /// Label printed at the top of the card face.
  String get numeral => isMajor
      ? _roman[number]
      : switch (number) {
          1 => 'A',
          11 => 'P',
          12 => 'Kn',
          13 => 'Q',
          14 => 'K',
          _ => _roman[number],
        };

  @override
  List<Object?> get props => [id];
}

/// A card as drawn: card + orientation.
class DrawnCard extends Equatable {
  const DrawnCard(this.card, {this.reversed = false});

  final TarotCardModel card;
  final bool reversed;

  String get meaning => reversed ? card.reversed : card.upright;

  /// Reversed cards soften a yes into maybe and a maybe into no.
  YesNo get answer => !reversed
      ? card.yesNo
      : switch (card.yesNo) {
          YesNo.yes => YesNo.maybe,
          YesNo.maybe || YesNo.no => YesNo.no,
        };

  @override
  List<Object?> get props => [card, reversed];
}
