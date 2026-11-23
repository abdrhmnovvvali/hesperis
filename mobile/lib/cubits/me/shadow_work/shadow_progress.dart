import 'package:equatable/equatable.dart';

import '../../../data/data_sources/local/me/me_content.dart';
import '../../../data/models/local/journal_entry_model.dart';

enum ShadowTopicStatus { done, current, locked }

/// Shadow work progress derived from saved journal entries. Entries written
/// on the Shadow work screen get ids `shadow_<topicId>_<promptIndex>_<µs>`;
/// a topic is done once all 3 of its prompts have an answer.
class ShadowProgress extends Equatable {
  const ShadowProgress(this.answered);

  factory ShadowProgress.fromEntries(Iterable<JournalEntryModel> entries) {
    final answered = <int, Set<int>>{};
    for (final e in entries) {
      final ref = parseEntryId(e.id);
      if (ref == null) continue;
      answered.putIfAbsent(ref.$1, () => {}).add(ref.$2);
    }
    return ShadowProgress(answered);
  }

  static const promptsPerTopic = 3;
  static int get topicCount => shadowTopics.length;

  /// Topic index → answered prompt indexes.
  final Map<int, Set<int>> answered;

  static String entryId(int topic, int prompt, DateTime at) =>
      'shadow_${shadowTopics[topic].id}_${prompt}_${at.microsecondsSinceEpoch}';

  /// (topicIndex, promptIndex) or null for entries not from Shadow work.
  static (int, int)? parseEntryId(String id) {
    final parts = id.split('_');
    if (parts.length != 4 || parts.first != 'shadow') return null;
    final topic = shadowTopics.indexWhere((t) => t.id == parts[1]);
    final prompt = int.tryParse(parts[2]);
    if (topic < 0 || prompt == null) return null;
    if (prompt < 0 || prompt >= promptsPerTopic) return null;
    return (topic, prompt);
  }

  bool isDone(int topic) => (answered[topic]?.length ?? 0) >= promptsPerTopic;

  /// First topic not yet done (== [topicCount] when all are done).
  int get currentTopic {
    for (var i = 0; i < topicCount; i++) {
      if (!isDone(i)) return i;
    }
    return topicCount;
  }

  int get doneCount => List.generate(topicCount, (i) => i).where(isDone).length;

  bool get allDone => currentTopic >= topicCount;

  ShadowTopicStatus status(int topic) {
    if (isDone(topic)) return ShadowTopicStatus.done;
    if (topic == currentTopic) return ShadowTopicStatus.current;
    return ShadowTopicStatus.locked;
  }

  /// First unanswered prompt of [topic] (0 when all answered).
  int nextPrompt(int topic) {
    final done = answered[topic] ?? const {};
    for (var i = 0; i < promptsPerTopic; i++) {
      if (!done.contains(i)) return i;
    }
    return 0;
  }

  @override
  List<Object?> get props => [answered];
}
