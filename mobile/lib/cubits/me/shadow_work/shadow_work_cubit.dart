import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/me/me_contract.dart';
import '../../../data/data_sources/local/me/me_content.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../../../data/models/local/me/shadow_draft_model.dart';
import 'shadow_progress.dart';

class ShadowWorkState extends Equatable {
  const ShadowWorkState({
    this.progress = const ShadowProgress({}),
    this.topic = 0,
    this.prompt = 0,
    this.answer = '',
    this.ready = false,
    this.saving = false,
  });

  final ShadowProgress progress;
  final int topic;
  final int prompt;
  final String answer;
  final bool ready;
  final bool saving;

  ShadowTopic get current => shadowTopics[topic];
  bool get canSave => answer.trim().isNotEmpty && !saving;

  ShadowWorkState copyWith({
    ShadowProgress? progress,
    int? topic,
    int? prompt,
    String? answer,
    bool? ready,
    bool? saving,
  }) => ShadowWorkState(
    progress: progress ?? this.progress,
    topic: topic ?? this.topic,
    prompt: prompt ?? this.prompt,
    answer: answer ?? this.answer,
    ready: ready ?? this.ready,
    saving: saving ?? this.saving,
  );

  @override
  List<Object?> get props => [progress, topic, prompt, answer, ready, saving];
}

class ShadowWorkCubit extends Cubit<ShadowWorkState> {
  ShadowWorkCubit(this._journal, this._me, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const ShadowWorkState());

  final JournalContract _journal;
  final MeContract _me;
  final DateTime Function() _clock;

  ShadowProgress _progress() =>
      ShadowProgress.fromEntries(_journal.entries(type: JournalType.shadow));

  Future<void> load() async {
    final progress = _progress();
    final draft = await _me.shadowDraft();
    var topic = progress.allDone ? 0 : progress.currentTopic;
    var prompt = progress.nextPrompt(topic);
    var answer = '';
    if (draft != null) {
      final i = shadowTopics.indexWhere((t) => t.id == draft.topicId);
      if (i >= 0 && progress.status(i) != ShadowTopicStatus.locked) {
        topic = i;
        prompt = draft.promptIndex % ShadowProgress.promptsPerTopic;
        answer = draft.text;
      }
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        progress: progress,
        topic: topic,
        prompt: prompt,
        answer: answer,
        ready: true,
      ),
    );
  }

  /// Done and current topics can be opened; locked ones can't.
  bool selectTopic(int index) {
    if (state.progress.status(index) == ShadowTopicStatus.locked &&
        !state.progress.allDone) {
      return false;
    }
    emit(
      state.copyWith(
        topic: index,
        prompt: state.progress.nextPrompt(index),
        answer: '',
      ),
    );
    return true;
  }

  /// "Daha dərin →": cycles the topic's 3 prompts.
  void deeper() => emit(
    state.copyWith(prompt: (state.prompt + 1) % ShadowProgress.promptsPerTopic),
  );

  void setAnswer(String value) => emit(state.copyWith(answer: value));

  /// "Sonra davam et": keeps the unsaved answer for next time.
  Future<void> saveDraft() => _me.saveShadowDraft(
    state.answer.trim().isEmpty
        ? null
        : ShadowDraftModel(
            topicId: state.current.id,
            promptIndex: state.prompt,
            text: state.answer,
          ),
  );

  /// Saves the answer as a [JournalType.shadow] entry. [promptText] is the
  /// localized question shown to the user.
  Future<bool> save(String promptText) async {
    if (!state.canSave) return false;
    emit(state.copyWith(saving: true));
    final now = _clock();
    await _journal.save(
      JournalEntryModel(
        id: ShadowProgress.entryId(state.topic, state.prompt, now),
        type: JournalType.shadow,
        body: state.answer.trim(),
        createdAt: now,
        prompt: promptText,
        moonPhase: MoonCalculator.phase(now.toUtc()).name,
      ),
    );
    await _me.saveShadowDraft(null);
    final progress = _progress();
    if (isClosed) return true;
    emit(
      state.copyWith(
        progress: progress,
        answer: '',
        saving: false,
        prompt: progress.nextPrompt(state.topic),
      ),
    );
    return true;
  }
}
