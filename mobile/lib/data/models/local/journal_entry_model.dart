import '../../../core/base/model/base_model.dart';

enum JournalType { daily, gratitude, dream, shadow, intention, tarot }

/// A private journal entry. Lives only in the encrypted journal box.
class JournalEntryModel extends BaseModel {
  const JournalEntryModel({
    required this.id,
    required this.type,
    required this.body,
    required this.createdAt,
    this.title,
    this.mood,
    this.prompt,
    this.cardId,
    this.moonPhase,
  });

  factory JournalEntryModel.fromJson(dynamic json) => JournalEntryModel(
    id: json['id'] as String,
    type: JournalType.values.byName(json['type'] as String),
    body: json['body'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    title: json['title'] as String?,
    mood: json['mood'] as int?,
    prompt: json['prompt'] as String?,
    cardId: json['card_id'] as String?,
    moonPhase: json['moon_phase'] as String?,
  );

  final String id;
  final JournalType type;
  final String body;
  final DateTime createdAt;
  final String? title;

  /// 0–4, same scale as daily mood.
  final int? mood;

  /// The question this entry answers (shadow work, daily question…).
  final String? prompt;
  final String? cardId;

  /// `MoonPhase.name` at the time of writing.
  final String? moonPhase;

  JournalEntryModel copyWith({String? body, String? title, int? mood}) =>
      JournalEntryModel(
        id: id,
        type: type,
        body: body ?? this.body,
        createdAt: createdAt,
        title: title ?? this.title,
        mood: mood ?? this.mood,
        prompt: prompt,
        cardId: cardId,
        moonPhase: moonPhase,
      );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'body': body,
    'created_at': createdAt.toIso8601String(),
    'title': title,
    'mood': mood,
    'prompt': prompt,
    'card_id': cardId,
    'moon_phase': moonPhase,
  };

  @override
  List<Object?> get props => [
    id,
    type,
    body,
    createdAt,
    title,
    mood,
    prompt,
    cardId,
    moonPhase,
  ];
}
