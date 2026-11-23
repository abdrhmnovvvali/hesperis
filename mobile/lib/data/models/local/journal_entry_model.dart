import '../../../core/base/model/base_model.dart';
import '../insight/insight_model.dart';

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
    this.interpretation,
    this.interpretationHash,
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
    // Optional: entries saved before AI dream readings simply lack it.
    interpretation: switch (json['interpretation']) {
      final Map<String, dynamic> i => InsightResultModel.fromJson(i),
      _ => null,
    },
    interpretationHash: (json['interpretation_hash'] as num?)?.toInt(),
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

  /// AI dream interpretation, kept with the entry so it reads offline.
  final InsightResultModel? interpretation;

  /// `stableHash` of the dream text that was interpreted (to tell when the
  /// entry has changed since).
  final int? interpretationHash;

  JournalEntryModel copyWith({
    String? body,
    String? title,
    int? mood,
    InsightResultModel? interpretation,
    int? interpretationHash,
  }) => JournalEntryModel(
    id: id,
    type: type,
    body: body ?? this.body,
    createdAt: createdAt,
    title: title ?? this.title,
    mood: mood ?? this.mood,
    prompt: prompt,
    cardId: cardId,
    moonPhase: moonPhase,
    interpretation: interpretation ?? this.interpretation,
    interpretationHash: interpretationHash ?? this.interpretationHash,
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
    if (interpretation != null) 'interpretation': interpretation!.toJson(),
    if (interpretationHash != null) 'interpretation_hash': interpretationHash,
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
    interpretation,
    interpretationHash,
  ];
}
