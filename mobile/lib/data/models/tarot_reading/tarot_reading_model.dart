import 'package:equatable/equatable.dart';

/// How a reading's deep interpretation was unlocked.
enum UnlockSource {
  premium,
  ads;

  static UnlockSource? fromJson(Object? value) => switch (value) {
    'premium' => premium,
    'ads' => ads,
    _ => null,
  };
}

/// `TarotReading` from the backend: one drawn spread and its unlock state.
/// The server decides premium, so [unlocked] is the source of truth.
class TarotReadingModel extends Equatable {
  const TarotReadingModel({
    required this.id,
    required this.spread,
    required this.unlocked,
    this.unlockedBy,
    this.adsWatched = 0,
    this.adsRequired = 3,
    this.deep,
  });

  factory TarotReadingModel.fromJson(Map<String, dynamic> json) =>
      TarotReadingModel(
        id: json['id'] as String,
        spread: json['spread'] as String,
        unlocked: json['unlocked'] as bool? ?? false,
        unlockedBy: UnlockSource.fromJson(json['unlockedBy']),
        adsWatched: (json['adsWatched'] as num?)?.toInt() ?? 0,
        adsRequired: (json['adsRequired'] as num?)?.toInt() ?? 3,
        deep: switch (json['deep']) {
          final Map<String, dynamic> d => DeepReadingModel.fromJson(d),
          _ => null,
        },
      );

  final String id;
  final String spread;
  final bool unlocked;
  final UnlockSource? unlockedBy;
  final int adsWatched;
  final int adsRequired;

  /// Already generated deep reading, if the server sent it along.
  final DeepReadingModel? deep;

  int get adsLeft => (adsRequired - adsWatched).clamp(0, adsRequired);

  TarotReadingModel copyWith({DeepReadingModel? deep}) => TarotReadingModel(
    id: id,
    spread: spread,
    unlocked: unlocked,
    unlockedBy: unlockedBy,
    adsWatched: adsWatched,
    adsRequired: adsRequired,
    deep: deep ?? this.deep,
  );

  @override
  List<Object?> get props => [
    id,
    spread,
    unlocked,
    unlockedBy,
    adsWatched,
    adsRequired,
    deep,
  ];
}

/// The AI-written interpretation of one reading.
class DeepReadingModel extends Equatable {
  const DeepReadingModel({
    required this.overview,
    required this.cards,
    required this.advice,
    this.answer,
  });

  factory DeepReadingModel.fromJson(Map<String, dynamic> json) =>
      DeepReadingModel(
        overview: json['overview'] as String? ?? '',
        cards: [
          for (final c in (json['cards'] as List?) ?? const [])
            if (c is Map<String, dynamic>) DeepReadingCard.fromJson(c),
        ],
        advice: json['advice'] as String? ?? '',
        answer: switch (json['answer']) {
          final String a when a.trim().isNotEmpty => a,
          _ => null,
        },
      );

  final String overview;

  /// Same order as the drawn cards.
  final List<DeepReadingCard> cards;
  final String advice;

  /// Direct reflection on the question; null when none was asked.
  final String? answer;

  @override
  List<Object?> get props => [overview, cards, advice, answer];
}

class DeepReadingCard extends Equatable {
  const DeepReadingCard({
    required this.position,
    required this.title,
    required this.body,
  });

  factory DeepReadingCard.fromJson(Map<String, dynamic> json) =>
      DeepReadingCard(
        position: json['position'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
      );

  final String position;
  final String title;
  final String body;

  @override
  List<Object?> get props => [position, title, body];
}
