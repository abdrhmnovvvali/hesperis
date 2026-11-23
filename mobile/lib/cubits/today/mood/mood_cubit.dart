import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/contracts/progress/progress_contract.dart';

/// Feeling tags offered in the check-in (ids are stored; labels are
/// `today_tag_<id>`).
const moodTagIds = [
  'anxious',
  'grateful',
  'inspired',
  'lonely',
  'loving',
  'stressed',
  'hopeful',
  'restless',
];

/// 5 moods: 0 heavy … 4 bright (same scale as `DailyProgressModel.mood`).
const moodCount = 5;

class MoodState extends Equatable {
  const MoodState({
    this.mood,
    this.energy = 6,
    this.tags = const {},
    this.note = '',
    this.saving = false,
    this.saved = false,
  });

  final int? mood;
  final int energy;
  final Set<String> tags;
  final String note;
  final bool saving;
  final bool saved;

  bool get canSave => mood != null && !saving;

  MoodState copyWith({
    int? mood,
    int? energy,
    Set<String>? tags,
    String? note,
    bool? saving,
    bool? saved,
  }) => MoodState(
    mood: mood ?? this.mood,
    energy: energy ?? this.energy,
    tags: tags ?? this.tags,
    note: note ?? this.note,
    saving: saving ?? this.saving,
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [mood, energy, tags, note, saving, saved];
}

/// Morning mood check-in. Prefills today's saved answer, if any.
class MoodCubit extends Cubit<MoodState> {
  MoodCubit(this._progress, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const MoodState()) {
    final p = _progress.forDay(_clock());
    if (p.moodDone) {
      emit(
        MoodState(
          mood: p.mood,
          energy: p.energy ?? 6,
          tags: p.moodTags,
          note: p.moodNote ?? '',
        ),
      );
    }
  }

  final ProgressContract _progress;
  final DateTime Function() _clock;

  void pickMood(int mood) => emit(state.copyWith(mood: mood.clamp(0, 4)));

  void setEnergy(int energy) =>
      emit(state.copyWith(energy: energy.clamp(1, 10)));

  void toggleTag(String id) {
    final tags = {...state.tags};
    if (!tags.remove(id)) tags.add(id);
    emit(state.copyWith(tags: tags));
  }

  void setNote(String note) => emit(state.copyWith(note: note));

  Future<void> save() async {
    if (!state.canSave) return;
    emit(state.copyWith(saving: true));
    final note = state.note.trim();
    await _progress.update(
      _clock(),
      (p) => p.copyWith(
        mood: state.mood,
        energy: state.energy,
        moodTags: state.tags,
        moodNote: note,
      ),
    );
    if (!isClosed) emit(state.copyWith(saving: false, saved: true));
  }
}
