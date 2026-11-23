import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/helpers/logger.dart';
import '../../../data/contracts/tarot_reading/tarot_reading_contract.dart';
import '../../../data/models/tarot_reading/tarot_reading_model.dart';

enum DeepUnlockError {
  /// No ad to show right now (no fill / offline / consent).
  noAd,

  /// Closed before the reward.
  dismissed,

  /// Watched, but the server has not counted it yet.
  notVerified,

  /// Anything else (server down, …).
  generic,
}

class DeepUnlockState extends Equatable {
  const DeepUnlockState({
    required this.reading,
    this.watching = false,
    this.error,
  });

  final TarotReadingModel reading;
  final bool watching;
  final DeepUnlockError? error;

  int get watched => reading.adsWatched.clamp(0, reading.adsRequired);
  int get required => reading.adsRequired;
  bool get unlocked => reading.unlocked;

  /// 1-based number of the next video ("Video izlə (n/3)").
  int get nextVideo => (watched + 1).clamp(1, required);

  @override
  List<Object?> get props => [reading, watching, error];
}

/// The "unlock the deep reading" sheet: 3 rewarded videos for this reading.
/// Once [DeepUnlockState.unlocked], the sheet closes and the deep reading
/// opens by itself.
class DeepUnlockCubit extends Cubit<DeepUnlockState> {
  DeepUnlockCubit(this._readings, TarotReadingModel reading)
    : super(DeepUnlockState(reading: reading));

  final TarotReadingContract _readings;

  /// Re-reads the progress when the sheet opens (a video confirmed late by
  /// AdMob's server callback shows up here). Silent on failure.
  Future<void> refresh() async {
    if (state.watching || state.unlocked) return;
    try {
      final latest = await _readings.get(state.reading.id);
      final newer =
          latest.unlocked || latest.adsWatched > state.reading.adsWatched;
      if (!isClosed && !state.watching && newer) {
        emit(DeepUnlockState(reading: latest, error: state.error));
      }
    } catch (e) {
      log.warning('DeepUnlockCubit.refresh: $e');
    }
  }

  Future<void> watch() async {
    if (state.watching || state.unlocked) return;
    emit(DeepUnlockState(reading: state.reading, watching: true));
    DeepUnlockError? error;
    var reading = state.reading;
    try {
      switch (await _readings.watchAd(reading)) {
        case AdRewarded(reading: final updated):
          reading = updated;
        case AdDismissed():
          error = DeepUnlockError.dismissed;
        case AdUnavailable():
          error = DeepUnlockError.noAd;
        case AdNotVerified():
          error = DeepUnlockError.notVerified;
      }
    } catch (e) {
      log.error('DeepUnlockCubit.watch: $e');
      error = DeepUnlockError.generic;
    }
    if (!isClosed) emit(DeepUnlockState(reading: reading, error: error));
  }
}
