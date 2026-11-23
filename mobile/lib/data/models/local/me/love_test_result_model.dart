import '../../../../core/base/model/base_model.dart';

/// The five love languages scored by the personality test.
enum LoveLanguage { words, time, gifts, service, touch }

/// Saved result of the "Sevgi dilin" test.
class LoveTestResultModel extends BaseModel {
  const LoveTestResultModel({required this.scores, required this.takenAt});

  factory LoveTestResultModel.fromJson(dynamic json) => LoveTestResultModel(
    scores: {
      for (final e in (json['scores'] as Map).entries)
        LoveLanguage.values.byName(e.key as String): e.value as int,
    },
    takenAt: DateTime.parse(json['taken_at'] as String),
  );

  /// Raw answer counts per language.
  final Map<LoveLanguage, int> scores;
  final DateTime takenAt;

  int get total => scores.values.fold(0, (a, b) => a + b);

  /// Highest score; ties resolve in [LoveLanguage] order.
  LoveLanguage get dominant {
    var best = LoveLanguage.values.first;
    for (final l in LoveLanguage.values) {
      if ((scores[l] ?? 0) > (scores[best] ?? 0)) best = l;
    }
    return best;
  }

  /// Whole-number percentages that add up to 100 (largest remainder).
  Map<LoveLanguage, int> get percentages {
    final t = total;
    if (t == 0) return {for (final l in LoveLanguage.values) l: 0};
    final raw = {
      for (final l in LoveLanguage.values) l: (scores[l] ?? 0) * 100 / t,
    };
    final result = {for (final e in raw.entries) e.key: e.value.floor()};
    var rest = 100 - result.values.fold(0, (a, b) => a + b);
    final byRemainder = raw.keys.toList()
      ..sort((a, b) => (raw[b]! - result[b]!).compareTo(raw[a]! - result[a]!));
    for (final l in byRemainder) {
      if (rest <= 0) break;
      result[l] = result[l]! + 1;
      rest--;
    }
    return result;
  }

  @override
  Map<String, dynamic> toJson() => {
    'scores': {for (final e in scores.entries) e.key.name: e.value},
    'taken_at': takenAt.toIso8601String(),
  };

  @override
  List<Object?> get props => [scores, takenAt];
}
