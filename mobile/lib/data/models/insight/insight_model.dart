import 'package:equatable/equatable.dart';

/// What an AI insight is about (`kind` on the backend).
enum InsightKind {
  dream,
  natal,
  compatibility,
  numerology;

  static InsightKind? fromJson(Object? value) =>
      values.asNameMap()[value as String?];
}

/// How an insight was unlocked.
enum InsightUnlockSource {
  /// The free dream interpretation of the day.
  free,
  premium,
  ads;

  static InsightUnlockSource? fromJson(Object? value) =>
      values.asNameMap()[value as String?];
}

/// `InsightDto` from the backend: one requested insight and its unlock
/// state. The server decides premium, so [unlocked] is the source of truth.
class InsightModel extends Equatable {
  const InsightModel({
    required this.id,
    required this.kind,
    required this.unlocked,
    this.unlockedBy,
    this.adsWatched = 0,
    this.adsRequired = 3,
  });

  factory InsightModel.fromJson(Map<String, dynamic> json) => InsightModel(
    id: json['id'] as String,
    kind: InsightKind.fromJson(json['kind']) ?? InsightKind.dream,
    unlocked: json['unlocked'] as bool? ?? false,
    unlockedBy: InsightUnlockSource.fromJson(json['unlockedBy']),
    adsWatched: (json['adsWatched'] as num?)?.toInt() ?? 0,
    adsRequired: (json['adsRequired'] as num?)?.toInt() ?? 3,
  );

  final String id;
  final InsightKind kind;
  final bool unlocked;
  final InsightUnlockSource? unlockedBy;
  final int adsWatched;
  final int adsRequired;

  int get adsLeft => (adsRequired - adsWatched).clamp(0, adsRequired);

  @override
  List<Object?> get props => [
    id,
    kind,
    unlocked,
    unlockedBy,
    adsWatched,
    adsRequired,
  ];
}

/// The AI-written text of one insight.
class InsightResultModel extends Equatable {
  const InsightResultModel({
    required this.title,
    required this.summary,
    required this.sections,
    required this.advice,
  });

  factory InsightResultModel.fromJson(Map<String, dynamic> json) =>
      InsightResultModel(
        title: json['title'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        sections: [
          for (final s in (json['sections'] as List?) ?? const [])
            if (s is Map<String, dynamic>) InsightSection.fromJson(s),
        ],
        advice: json['advice'] as String? ?? '',
      );

  final String title;
  final String summary;
  final List<InsightSection> sections;
  final String advice;

  /// Same shape as the API (also how a dream entry stores it locally).
  Map<String, dynamic> toJson() => {
    'title': title,
    'summary': summary,
    'sections': [for (final s in sections) s.toJson()],
    'advice': advice,
  };

  @override
  List<Object?> get props => [title, summary, sections, advice];
}

class InsightSection extends Equatable {
  const InsightSection({required this.heading, required this.body});

  factory InsightSection.fromJson(Map<String, dynamic> json) => InsightSection(
    heading: json['heading'] as String? ?? '',
    body: json['body'] as String? ?? '',
  );

  final String heading;
  final String body;

  Map<String, dynamic> toJson() => {'heading': heading, 'body': body};

  @override
  List<Object?> get props => [heading, body];
}
