import '../../../core/base/model/base_model.dart';

/// One calendar day of the daily ritual. Key: `yyyy-MM-dd`.
class DailyProgressModel extends BaseModel {
  const DailyProgressModel({
    required this.date,
    this.mood,
    this.energy,
    this.moodTags = const {},
    this.moodNote,
    this.cardId,
    this.cardReversed = false,
    this.intentionDone = false,
    this.closed = false,
    this.gratitude = const [],
    this.intentionKept,
    this.dailyAnswer,
  });

  factory DailyProgressModel.fromJson(dynamic json) => DailyProgressModel(
    date: json['date'] as String,
    mood: json['mood'] as int?,
    energy: json['energy'] as int?,
    moodTags: ((json['mood_tags'] as List?) ?? []).cast<String>().toSet(),
    moodNote: json['mood_note'] as String?,
    cardId: json['card_id'] as String?,
    cardReversed: json['card_reversed'] as bool? ?? false,
    intentionDone: json['intention_done'] as bool? ?? false,
    closed: json['closed'] as bool? ?? false,
    gratitude: ((json['gratitude'] as List?) ?? []).cast<String>(),
    intentionKept: json['intention_kept'] as String?,
    dailyAnswer: json['daily_answer'] as String?,
  );

  static String keyFor(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  final String date;

  /// 0 heavy … 4 bright. Null = not checked in.
  final int? mood;

  /// 1–10.
  final int? energy;
  final Set<String> moodTags;
  final String? moodNote;

  /// Daily tarot card drawn today.
  final String? cardId;
  final bool cardReversed;

  /// 369 / intention step done today.
  final bool intentionDone;

  /// Evening close done.
  final bool closed;
  final List<String> gratitude;

  /// yes / partly / no — did the morning intention hold.
  final String? intentionKept;
  final String? dailyAnswer;

  bool get moodDone => mood != null;
  bool get cardDone => cardId != null;

  /// The 4 ritual steps: mood, card, intention, close.
  int get stepsDone =>
      [moodDone, cardDone, intentionDone, closed].where((e) => e).length;

  static const totalSteps = 4;

  /// A day counts for the streak once at least 2 steps are done.
  bool get countsForStreak => stepsDone >= 2;

  DailyProgressModel copyWith({
    int? mood,
    int? energy,
    Set<String>? moodTags,
    String? moodNote,
    String? cardId,
    bool? cardReversed,
    bool? intentionDone,
    bool? closed,
    List<String>? gratitude,
    String? intentionKept,
    String? dailyAnswer,
  }) => DailyProgressModel(
    date: date,
    mood: mood ?? this.mood,
    energy: energy ?? this.energy,
    moodTags: moodTags ?? this.moodTags,
    moodNote: moodNote ?? this.moodNote,
    cardId: cardId ?? this.cardId,
    cardReversed: cardReversed ?? this.cardReversed,
    intentionDone: intentionDone ?? this.intentionDone,
    closed: closed ?? this.closed,
    gratitude: gratitude ?? this.gratitude,
    intentionKept: intentionKept ?? this.intentionKept,
    dailyAnswer: dailyAnswer ?? this.dailyAnswer,
  );

  @override
  Map<String, dynamic> toJson() => {
    'date': date,
    'mood': mood,
    'energy': energy,
    'mood_tags': moodTags.toList(),
    'mood_note': moodNote,
    'card_id': cardId,
    'card_reversed': cardReversed,
    'intention_done': intentionDone,
    'closed': closed,
    'gratitude': gratitude,
    'intention_kept': intentionKept,
    'daily_answer': dailyAnswer,
  };

  @override
  List<Object?> get props => [
    date,
    mood,
    energy,
    moodTags,
    moodNote,
    cardId,
    cardReversed,
    intentionDone,
    closed,
    gratitude,
    intentionKept,
    dailyAnswer,
  ];
}
