import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../../core/helpers/configs.dart';
import '../../../../core/helpers/logger.dart';

enum RewardedAdResult {
  /// Watched to the reward and closed.
  earned,

  /// Closed before the reward.
  dismissed,

  /// No ad (no fill, no consent, SDK error, offline).
  failedToLoad,
}

/// Loads and shows one rewarded video.
abstract interface class RewardedAdDataSource {
  /// [userId] and [customData] go to AdMob's server-side verification
  /// callback (our user id and the reading id). Completes when the ad is
  /// closed (or could not be shown).
  Future<RewardedAdResult> show({
    required String userId,
    required String customData,
  });
}

/// Google AdMob implementation. The SDK is started lazily the first time an
/// ad is needed, after the UMP consent flow, so app start never waits on it.
class AdMobRewardedAdDataSource implements RewardedAdDataSource {
  AdMobRewardedAdDataSource({String? adUnitId})
    : _adUnitId = adUnitId ?? Configs.admobRewardedUnit;

  final String _adUnitId;
  Future<bool>? _ready;

  static const _loadTimeout = Duration(seconds: 30);

  /// Consent info → consent form if required → iOS tracking prompt → SDK
  /// init. Single-flight;
  /// a failed attempt is retried on the next ad.
  Future<bool> _ensureReady() => _ready ??= _prepare().then((ok) {
    if (!ok) _ready = null;
    return ok;
  });

  Future<bool> _prepare() async {
    try {
      await _requestConsentInfo();
      await _showConsentFormIfRequired();
    } catch (e) {
      // Consent failures fall through to canRequestAds: a cached decision
      // from an earlier session may still allow ads.
      log.warning('UMP consent flow failed: $e');
    }
    await _askTrackingIfUndecided();
    try {
      if (!await ConsentInformation.instance.canRequestAds()) {
        log.warning('Ads not allowed by consent state');
        return false;
      }
      await MobileAds.instance.initialize();
      return true;
    } catch (e) {
      log.warning('MobileAds init failed: $e');
      return false;
    }
  }

  /// iOS App Tracking Transparency, asked once, right before the first ad.
  /// A "no" only makes ads less personal; rewarded videos still play.
  Future<void> _askTrackingIfUndecided() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (e) {
      log.warning('Tracking prompt failed: $e');
    }
  }

  Future<void> _requestConsentInfo() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      done.complete,
      (error) => done.completeError(StateError(error.message)),
    );
    return done.future;
  }

  Future<void> _showConsentFormIfRequired() {
    final done = Completer<void>();
    ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error != null) log.warning('Consent form: ${error.message}');
      done.complete();
    });
    return done.future;
  }

  Future<RewardedAd?> _load() {
    final done = Completer<RewardedAd?>();
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: done.complete,
        onAdFailedToLoad: (error) {
          log.warning('Rewarded ad failed to load: ${error.message}');
          done.complete(null);
        },
      ),
    );
    return done.future.timeout(_loadTimeout, onTimeout: () => null);
  }

  @override
  Future<RewardedAdResult> show({
    required String userId,
    required String customData,
  }) async {
    if (!await _ensureReady()) return RewardedAdResult.failedToLoad;
    final ad = await _load();
    if (ad == null) return RewardedAdResult.failedToLoad;

    final done = Completer<RewardedAdResult>();
    var earned = false;
    void finish(Ad ad, RewardedAdResult result) {
      ad.dispose();
      if (!done.isCompleted) done.complete(result);
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => finish(
        ad,
        earned ? RewardedAdResult.earned : RewardedAdResult.dismissed,
      ),
      onAdFailedToShowFullScreenContent: (ad, error) {
        log.warning('Rewarded ad failed to show: ${error.message}');
        finish(
          ad,
          earned ? RewardedAdResult.earned : RewardedAdResult.failedToLoad,
        );
      },
    );
    try {
      await ad.setServerSideOptions(
        ServerSideVerificationOptions(userId: userId, customData: customData),
      );
      await ad.show(onUserEarnedReward: (_, _) => earned = true);
    } catch (e) {
      log.warning('Rewarded ad show failed: $e');
      finish(ad, RewardedAdResult.failedToLoad);
    }
    return done.future;
  }
}
