import 'package:equatable/equatable.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/contracts/ritual/manifest_contract.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../../../data/models/local/ritual/manifest_state_model.dart';

class ManifestView extends Equatable {
  const ManifestView({
    required this.method,
    required this.today,
    this.state,
    this.justCompleted,
  });

  final ManifestMethod method;
  final DateTime today;

  /// Null → show the intention editor.
  final ManifestStateModel? state;

  /// Session index that was just completed (shows the "done" card until
  /// the user moves on).
  final int? justCompleted;

  int get day => state?.dayNumber(today) ?? 1;
  int? get currentSession => state?.currentSession(today);
  List<int> get counts =>
      state?.countsFor(today) ?? List.filled(method.sessions.length, 0);
  bool get dayComplete => state?.dayComplete(today) ?? false;
  bool get runComplete => state?.runComplete(today) ?? false;

  ManifestView copyWith({
    ManifestStateModel? state,
    int? justCompleted,
    bool clearState = false,
    bool clearCompleted = false,
  }) => ManifestView(
    method: method,
    today: today,
    state: clearState ? null : state ?? this.state,
    justCompleted: clearCompleted ? null : justCompleted ?? this.justCompleted,
  );

  @override
  List<Object?> get props => [method, today, state, justCompleted];
}

class ManifestCubit extends BaseCubit<ManifestView> {
  ManifestCubit(
    this.method,
    this._manifest,
    this._progress,
    this._journal, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ManifestMethod method;
  final ManifestContract _manifest;
  final ProgressContract _progress;
  final JournalContract _journal;
  final DateTime Function() _clock;

  ManifestView get _view =>
      data ?? ManifestView(method: method, today: _clock());

  Future<void> load() => run(
    () async => ManifestView(
      method: method,
      today: _clock(),
      state: await _manifest.load(method),
    ),
    requiresNetwork: false,
  );

  /// Sets the intention and starts a new run. Also saved to the journal.
  Future<void> start(String intention, {required String journalTitle}) async {
    final text = intention.trim();
    if (text.isEmpty) return;
    final now = _clock();
    final state = await _manifest.start(method, text, now);
    await _journal.save(
      JournalEntryModel(
        // Stable per run: restarting the same day updates the entry.
        id: 'intention_${method.id}_${state.startedOn}',
        type: JournalType.intention,
        body: text,
        createdAt: now,
        title: journalTitle,
        moonPhase: MoonCalculator.phase(now.toUtc()).name,
      ),
    );
    if (!isClosed) {
      emit(Success(ManifestView(method: method, today: now, state: state)));
    }
  }

  /// Counts one writing. Returns true when it completed a session.
  Future<bool> write(String text) async {
    final today = _clock();
    final result = await _manifest.write(method, today, text);
    if (result == null) return false;
    final done = result.completedSession;
    if (done != null) {
      await _progress.update(today, (p) => p.copyWith(intentionDone: true));
    }
    if (!isClosed) {
      emit(
        Success(
          ManifestView(
            method: method,
            today: today,
            state: result.state,
            justCompleted: done,
          ),
        ),
      );
    }
    return done != null;
  }

  void continueToNextSession() =>
      emit(Success(_view.copyWith(clearCompleted: true)));

  /// Clears the run; the editor shows again.
  Future<void> reset() async {
    await _manifest.reset(method);
    if (!isClosed) {
      emit(Success(ManifestView(method: method, today: _clock())));
    }
  }
}
