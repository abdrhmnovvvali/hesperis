import '../../../cubits/tarot/spread/spread_models.dart';
import '../../models/tarot_reading/tarot_reading_model.dart';

/// Server-side tarot readings: the deep (AI) interpretation and its unlock
/// with Premium or rewarded videos (per reading).
abstract interface class TarotReadingContract {
  /// `POST /tarot/readings` for a finished spread.
  Future<TarotReadingModel> create(SpreadReading reading, String language);

  /// `GET /tarot/readings/:id`.
  Future<TarotReadingModel> get(String id);

  /// `POST /tarot/readings/:id/deep`.
  Future<DeepReadingResult> deep(String id);

  /// Loads and shows one rewarded video for [reading], then waits until the
  /// server has counted it.
  Future<AdRewardOutcome> watchAd(TarotReadingModel reading);

  /// Makes the server count a reward the user just earned for [readingId]:
  /// the DEV client report while test ad units are in use, otherwise polling
  /// until AdMob's server callback has landed (`adsWatched > before`).
  /// Null when the server has not counted it in time.
  Future<TarotReadingModel?> recordReward(
    String readingId, {
    required int before,
  });
}

sealed class DeepReadingResult {
  const DeepReadingResult();
}

final class DeepReady extends DeepReadingResult {
  const DeepReady(this.reading);

  final DeepReadingModel reading;
}

/// 403 `{code: "locked"}`: needs Premium or more videos.
final class DeepLocked extends DeepReadingResult {
  const DeepLocked({required this.adsWatched, required this.adsRequired});

  final int adsWatched;
  final int adsRequired;
}

/// 503: the AI is still writing it; try again shortly.
final class DeepBusy extends DeepReadingResult {
  const DeepBusy();
}

sealed class AdRewardOutcome {
  const AdRewardOutcome();
}

/// The video was watched and the server counted it.
final class AdRewarded extends AdRewardOutcome {
  const AdRewarded(this.reading);

  final TarotReadingModel reading;
}

/// Closed before the reward.
final class AdDismissed extends AdRewardOutcome {
  const AdDismissed();
}

/// No ad could be loaded (no fill, no consent, offline).
final class AdUnavailable extends AdRewardOutcome {
  const AdUnavailable();
}

/// Watched, but the server did not confirm it in time.
final class AdNotVerified extends AdRewardOutcome {
  const AdNotVerified();
}

/// No server session (offline / server down).
class TarotReadingUnavailable implements Exception {
  const TarotReadingUnavailable();
}
