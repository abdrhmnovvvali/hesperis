import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/models/local/journal_entry_model.dart';

/// Route input: `/me/journal/<id>` or
/// `/me/journal/new?type=dream&card=major_17&prompt=...`.
class JournalEditorArgs extends Equatable {
  const JournalEditorArgs({this.entryId, this.type, this.cardId, this.prompt});

  factory JournalEditorArgs.fromQuery(
    Map<String, String> query, {
    String? entryId,
  }) {
    String? clean(String? v) => (v == null || v.trim().isEmpty) ? null : v;
    return JournalEditorArgs(
      entryId: entryId,
      type: JournalType.values.asNameMap()[query['type']],
      cardId: clean(query['card']),
      prompt: clean(query['prompt']),
    );
  }

  final String? entryId;
  final JournalType? type;
  final String? cardId;
  final String? prompt;

  @override
  List<Object?> get props => [entryId, type, cardId, prompt];
}

enum JournalEditorStatus { editing, saving, saved, deleted, notFound }

class JournalEditorState extends Equatable {
  const JournalEditorState({
    required this.type,
    required this.createdAt,
    required this.moonPhase,
    this.id,
    this.title = '',
    this.body = '',
    this.mood,
    this.prompt,
    this.cardId,
    this.cardName,
    this.dirty = false,
    this.status = JournalEditorStatus.editing,
  });

  /// Null for a new entry.
  final String? id;
  final JournalType type;
  final String title;
  final String body;
  final int? mood;
  final String? prompt;
  final String? cardId;
  final String? cardName;
  final DateTime createdAt;
  final MoonPhase moonPhase;
  final bool dirty;
  final JournalEditorStatus status;

  bool get isNew => id == null;
  bool get canSave =>
      (body.trim().isNotEmpty || title.trim().isNotEmpty) &&
      status == JournalEditorStatus.editing;

  JournalEditorState copyWith({
    String? id,
    JournalType? type,
    String? title,
    String? body,
    int? mood,
    String? cardName,
    bool? dirty,
    JournalEditorStatus? status,
  }) => JournalEditorState(
    id: id ?? this.id,
    type: type ?? this.type,
    title: title ?? this.title,
    body: body ?? this.body,
    mood: mood ?? this.mood,
    prompt: prompt,
    cardId: cardId,
    cardName: cardName ?? this.cardName,
    createdAt: createdAt,
    moonPhase: moonPhase,
    dirty: dirty ?? this.dirty,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    body,
    mood,
    prompt,
    cardId,
    cardName,
    createdAt,
    moonPhase,
    dirty,
    status,
  ];
}

class JournalEditorCubit extends Cubit<JournalEditorState> {
  JournalEditorCubit(
    this._journal,
    this._tarot,
    ProgressContract progress, {
    required JournalEditorArgs args,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(_initial(_journal, progress, args, (clock ?? DateTime.now)()));

  final JournalContract _journal;
  final TarotContract _tarot;
  final DateTime Function() _clock;

  static JournalEditorState _initial(
    JournalContract journal,
    ProgressContract progress,
    JournalEditorArgs args,
    DateTime now,
  ) {
    if (args.entryId != null) {
      final e = journal.byId(args.entryId!);
      if (e == null) {
        return JournalEditorState(
          type: JournalType.daily,
          createdAt: now,
          moonPhase: MoonCalculator.phase(now.toUtc()),
          status: JournalEditorStatus.notFound,
        );
      }
      return JournalEditorState(
        id: e.id,
        type: e.type,
        title: e.title ?? '',
        body: e.body,
        mood: e.mood,
        prompt: e.prompt,
        cardId: e.cardId,
        createdAt: e.createdAt,
        moonPhase:
            MoonPhase.values.asNameMap()[e.moonPhase] ??
            MoonCalculator.phase(e.createdAt.toUtc()),
      );
    }
    return JournalEditorState(
      type: args.type ?? JournalType.daily,
      prompt: args.prompt,
      // Attached card, else today's daily card as automatic context.
      cardId: args.cardId ?? progress.forDay(now).cardId,
      createdAt: now,
      moonPhase: MoonCalculator.phase(now.toUtc()),
    );
  }

  /// Resolves the card name for the context chip.
  Future<void> loadCardName(String languageCode) async {
    final id = state.cardId;
    if (id == null) return;
    final card = await _tarot.byId(id, languageCode);
    if (card != null && !isClosed) emit(state.copyWith(cardName: card.name));
  }

  void setType(JournalType type) {
    if (type == state.type) return;
    emit(state.copyWith(type: type, dirty: true));
  }

  void setTitle(String value) =>
      emit(state.copyWith(title: value, dirty: true));

  void setBody(String value) => emit(state.copyWith(body: value, dirty: true));

  void setMood(int mood) => emit(state.copyWith(mood: mood, dirty: true));

  Future<bool> save() async {
    if (!state.canSave) return false;
    emit(state.copyWith(status: JournalEditorStatus.saving));
    final s = state;
    final title = s.title.trim();
    final entry = JournalEntryModel(
      id: s.id ?? 'j_${_clock().microsecondsSinceEpoch}',
      type: s.type,
      body: s.body.trim(),
      createdAt: s.createdAt,
      title: title.isEmpty ? null : title,
      mood: s.mood,
      prompt: s.prompt,
      cardId: s.cardId,
      moonPhase: s.moonPhase.name,
    );
    await _journal.save(entry);
    if (!isClosed) {
      emit(
        state.copyWith(
          id: entry.id,
          dirty: false,
          status: JournalEditorStatus.saved,
        ),
      );
    }
    return true;
  }

  Future<void> delete() async {
    final id = state.id;
    if (id == null) return;
    await _journal.delete(id);
    if (!isClosed) {
      emit(state.copyWith(dirty: false, status: JournalEditorStatus.deleted));
    }
  }
}
