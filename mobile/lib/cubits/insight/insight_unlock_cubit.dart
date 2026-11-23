import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/helpers/logger.dart';
import '../../data/contracts/insight/insight_contract.dart';
import '../../data/models/insight/insight_model.dart';

enum InsightUnlockError {
  /// No ad to show right now (no fill / offline / consent).
  noAd,

  /// Closed before the reward.
  dismissed,

  /// Watched, but the server has not counted it yet.
  notVerified,

  /// Anything else (server down, …).
  generic,
}

class InsightUnlockState extends Equatable {
  const InsightUnlockState({
    required this.insight,
    this.watching = false,
    this.error,
  });

  final InsightModel insight;
  final bool watching;
  final InsightUnlockError? error;

  int get watched => insight.adsWatched.clamp(0, insight.adsRequired);
  int get required => insight.adsRequired;
  bool get unlocked => insight.unlocked;

  /// 1-based number of the next video ("Watch video (n/3)").
  int get nextVideo => (watched + 1).clamp(1, required);

  @override
  List<Object?> get props => [insight, watching, error];
}

/// The unlock sheet of one insight: 3 rewarded videos (or Premium). Once
/// [InsightUnlockState.unlocked], the sheet closes and the text loads.
class InsightUnlockCubit extends Cubit<InsightUnlockState> {
  InsightUnlockCubit(this._insights, InsightModel insight)
    : super(InsightUnlockState(insight: insight));

  final InsightContract _insights;

  /// Re-reads the progress when the sheet opens (a video confirmed late by
  /// AdMob's server callback shows up here). Silent on failure.
  Future<void> refresh() async {
    if (state.watching || state.unlocked) return;
    try {
      final latest = await _insights.get(state.insight.id);
      final newer =
          latest.unlocked || latest.adsWatched > state.insight.adsWatched;
      if (!isClosed && !state.watching && newer) {
        emit(InsightUnlockState(insight: latest, error: state.error));
      }
    } catch (e) {
      log.warning('InsightUnlockCubit.refresh: $e');
    }
  }

  Future<void> watch() async {
    if (state.watching || state.unlocked) return;
    emit(InsightUnlockState(insight: state.insight, watching: true));
    InsightUnlockError? error;
    var insight = state.insight;
    try {
      switch (await _insights.watchAd(insight)) {
        case InsightAdRewarded(insight: final updated):
          insight = updated;
        case InsightAdDismissed():
          error = InsightUnlockError.dismissed;
        case InsightAdUnavailable():
          error = InsightUnlockError.noAd;
        case InsightAdNotVerified():
          error = InsightUnlockError.notVerified;
      }
    } catch (e) {
      log.error('InsightUnlockCubit.watch: $e');
      error = InsightUnlockError.generic;
    }
    if (!isClosed) emit(InsightUnlockState(insight: insight, error: error));
  }
}
