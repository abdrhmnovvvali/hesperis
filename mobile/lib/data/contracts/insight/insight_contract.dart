import '../../models/insight/insight_model.dart';
import '../../models/insight/insight_request.dart';

/// AI insights (dream, natal chart, compatibility, numerology) and their
/// unlock with Premium or rewarded videos (per insight).
abstract interface class InsightContract {
  /// `POST /insights`. The server starts writing the text right away.
  Future<InsightModel> create(InsightRequest request, String language);

  /// `GET /insights/:id`.
  Future<InsightModel> get(String id);

  /// `POST /insights/:id/result`. [dreamText] must be sent again for dreams
  /// (the server never stores them).
  Future<InsightResultOutcome> result(String id, {String? dreamText});

  /// Loads and shows one rewarded video for [insight], then waits until the
  /// server has counted it.
  Future<InsightAdOutcome> watchAd(InsightModel insight);
}

sealed class InsightResultOutcome {
  const InsightResultOutcome();
}

final class InsightReady extends InsightResultOutcome {
  const InsightReady(this.result);

  final InsightResultModel result;
}

/// 403 `{code: "locked"}`: needs Premium or more videos.
final class InsightLocked extends InsightResultOutcome {
  const InsightLocked({required this.adsWatched, required this.adsRequired});

  final int adsWatched;
  final int adsRequired;
}

/// 503 / timeout: the AI is still writing it; try again shortly.
final class InsightBusy extends InsightResultOutcome {
  const InsightBusy();
}

sealed class InsightAdOutcome {
  const InsightAdOutcome();
}

/// The video was watched and the server counted it.
final class InsightAdRewarded extends InsightAdOutcome {
  const InsightAdRewarded(this.insight);

  final InsightModel insight;
}

/// Closed before the reward.
final class InsightAdDismissed extends InsightAdOutcome {
  const InsightAdDismissed();
}

/// No ad could be loaded (no fill, no consent, offline).
final class InsightAdUnavailable extends InsightAdOutcome {
  const InsightAdUnavailable();
}

/// Watched, but the server did not confirm it in time.
final class InsightAdNotVerified extends InsightAdOutcome {
  const InsightAdNotVerified();
}

/// No server session (offline / server down).
class InsightUnavailable implements Exception {
  const InsightUnavailable();
}

/// 404 on a natal insight: the server has no birth profile yet.
class InsightNoBirthProfile implements Exception {
  const InsightNoBirthProfile();
}
