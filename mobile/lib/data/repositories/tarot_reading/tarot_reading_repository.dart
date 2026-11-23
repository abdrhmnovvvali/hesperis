import 'dart:math';

import 'package:dio/dio.dart';

import '../../../core/controllers/session_controller.dart';
import '../../../core/helpers/configs.dart';
import '../../../core/helpers/logger.dart';
import '../../../core/utils/jwt_subject.dart';
import '../../../cubits/tarot/spread/spread_models.dart';
import '../../contracts/session/session_contract.dart';
import '../../contracts/tarot_reading/tarot_reading_contract.dart';
import '../../data_sources/remote/ads/rewarded_ad_data_source.dart';
import '../../data_sources/remote/tarot_reading/tarot_reading_remote_data_source.dart';
import '../../models/tarot_reading/tarot_reading_model.dart';

/// Reads our user id (the access token's `sub`).
typedef UserIdReader = String? Function();

String? sessionUserId() => jwtSubject(SessionController.accessToken);

class TarotReadingRepository implements TarotReadingContract {
  TarotReadingRepository(
    this._remote,
    this._ads,
    this._session, {
    bool? trustClient,
    this._userId = sessionUserId,
    this._pollInterval = const Duration(seconds: 1),
    this._pollTimeout = const Duration(seconds: 12),
    Random? random,
  }) : _trustClient = trustClient ?? Configs.adsTrustClient,
       _random = random ?? Random.secure();

  final TarotReadingRemoteDataSource _remote;
  final RewardedAdDataSource _ads;
  final SessionContract _session;
  final bool _trustClient;
  final UserIdReader _userId;
  final Duration _pollInterval;
  final Duration _pollTimeout;
  final Random _random;

  Future<void> _ensureSession() async {
    if (!await _session.ensureSession()) throw const TarotReadingUnavailable();
  }

  @override
  Future<TarotReadingModel> create(
    SpreadReading reading,
    String language,
  ) async {
    await _ensureSession();
    final question = reading.question.trim();
    return _remote.create(
      spread: reading.type.query,
      cards: [
        for (final c in reading.cards)
          {'id': c.card.id, 'reversed': c.reversed},
      ],
      question: question.isEmpty
          ? null
          : question.length > 300
          ? question.substring(0, 300)
          : question,
      language: language,
    );
  }

  @override
  Future<TarotReadingModel> get(String id) async {
    await _ensureSession();
    return _remote.get(id);
  }

  @override
  Future<DeepReadingResult> deep(String id) async {
    await _ensureSession();
    try {
      return DeepReady(await _remote.deep(id));
    } on DioException catch (e) {
      final res = e.response;
      final data = res?.data;
      if (res?.statusCode == 403 && data is Map && data['code'] == 'locked') {
        return DeepLocked(
          adsWatched: (data['adsWatched'] as num?)?.toInt() ?? 0,
          adsRequired: (data['adsRequired'] as num?)?.toInt() ?? 3,
        );
      }
      if (res?.statusCode == 503 || e.type == DioExceptionType.receiveTimeout) {
        return const DeepBusy();
      }
      rethrow;
    }
  }

  @override
  Future<AdRewardOutcome> watchAd(TarotReadingModel reading) async {
    await _ensureSession();
    final userId = _userId();
    if (userId == null) {
      log.warning('Rewarded ad: no user id in the session');
      return const AdUnavailable();
    }
    final result = await _ads.show(userId: userId, customData: reading.id);
    switch (result) {
      case RewardedAdResult.failedToLoad:
        return const AdUnavailable();
      case RewardedAdResult.dismissed:
        return const AdDismissed();
      case RewardedAdResult.earned:
        final updated = await recordReward(
          reading.id,
          before: reading.adsWatched,
        );
        return updated == null ? const AdNotVerified() : AdRewarded(updated);
    }
  }

  @override
  Future<TarotReadingModel?> recordReward(
    String readingId, {
    required int before,
  }) async {
    if (_trustClient) {
      return _remote.reportAdReward(readingId, _transactionId());
    }
    // AdMob calls the backend itself; wait until it has counted the video.
    final deadline = DateTime.now().add(_pollTimeout);
    while (true) {
      try {
        final reading = await _remote.get(readingId);
        if (reading.adsWatched > before || reading.unlocked) return reading;
      } catch (e) {
        log.warning('Polling reading $readingId failed: $e');
      }
      if (!DateTime.now().add(_pollInterval).isBefore(deadline)) return null;
      await Future<void>.delayed(_pollInterval);
    }
  }

  String _transactionId() =>
      'dev-${List.generate(16, (_) => _random.nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
}
