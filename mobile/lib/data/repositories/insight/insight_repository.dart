import 'dart:math';

import 'package:dio/dio.dart';

import '../../../core/helpers/configs.dart';
import '../../../core/helpers/logger.dart';
import '../../../core/utils/session_user_id.dart';
import '../../contracts/insight/insight_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/local/ai_cache/ai_cache_data_source.dart';
import '../../data_sources/remote/ads/rewarded_ad_data_source.dart';
import '../../data_sources/remote/insight/insight_remote_data_source.dart';
import '../../models/insight/insight_model.dart';
import '../../models/insight/insight_request.dart';

class InsightRepository implements InsightContract {
  InsightRepository(
    this._remote,
    this._ads,
    this._session, {
    bool? trustClient,
    this._userId = sessionUserId,
    this._pollInterval = const Duration(seconds: 1),
    this._pollTimeout = const Duration(seconds: 12),
    Random? random,
    AiCacheDataSource? cache,
    DateTime Function()? clock,
  }) : _disk = cache,
       _now = clock ?? DateTime.now,
       _trustClient = trustClient ?? Configs.adsTrustClient,
       _random = random ?? Random.secure();

  final InsightRemoteDataSource _remote;
  final RewardedAdDataSource _ads;
  final SessionContract _session;
  final bool _trustClient;
  final UserIdReader _userId;
  final Duration _pollInterval;
  final Duration _pollTimeout;
  final Random _random;
  final AiCacheDataSource? _disk;
  final DateTime Function() _now;

  /// How long an unlocked analysis stays on the device. Its text never
  /// changes (a new birth date, partner or year is a new insight id).
  static const _keepFor = Duration(days: 30);

  /// AdMob server-side verification `custom_data` for an insight.
  static String adCustomData(String insightId) => 'i:$insightId';

  Future<void> _ensureSession() async {
    if (!await _session.ensureSession()) throw const InsightUnavailable();
  }

  @override
  Future<InsightModel> create(InsightRequest request, String language) async {
    await _ensureSession();
    try {
      return await _remote.create(
        kind: request.kind.name,
        language: language,
        fields: request.fields,
      );
    } on DioException catch (e) {
      if (request is NatalInsightRequest && e.response?.statusCode == 404) {
        throw const InsightNoBirthProfile();
      }
      rethrow;
    }
  }

  @override
  Future<InsightModel> get(String id) async {
    await _ensureSession();
    return _remote.get(id);
  }

  @override
  Future<InsightResultOutcome> result(String id, {String? dreamText}) async {
    // Dreams are never kept here: their text lives only in the journal.
    final key = dreamText == null ? 'insight|$id' : null;
    if (key != null) {
      final stored = await _disk?.read(key);
      if (stored is Map<String, dynamic>) {
        try {
          return InsightReady(InsightResultModel.fromJson(stored));
        } catch (e) {
          log.warning('Stored insight unreadable, fetching again: $e');
        }
      }
    }
    await _ensureSession();
    try {
      final result = await _remote.result(id, dreamText: dreamText);
      if (key != null) {
        await _disk?.write(key, result.toJson(), _now().add(_keepFor));
      }
      return InsightReady(result);
    } on DioException catch (e) {
      final res = e.response;
      final data = res?.data;
      if (res?.statusCode == 403 && data is Map && data['code'] == 'locked') {
        return InsightLocked(
          adsWatched: (data['adsWatched'] as num?)?.toInt() ?? 0,
          adsRequired: (data['adsRequired'] as num?)?.toInt() ?? 3,
        );
      }
      if (res?.statusCode == 503 || e.type == DioExceptionType.receiveTimeout) {
        return const InsightBusy();
      }
      rethrow;
    }
  }

  @override
  Future<InsightAdOutcome> watchAd(InsightModel insight) async {
    await _ensureSession();
    final userId = _userId();
    if (userId == null) {
      log.warning('Rewarded ad: no user id in the session');
      return const InsightAdUnavailable();
    }
    final shown = await _ads.show(
      userId: userId,
      customData: adCustomData(insight.id),
    );
    switch (shown) {
      case RewardedAdResult.failedToLoad:
        return const InsightAdUnavailable();
      case RewardedAdResult.dismissed:
        return const InsightAdDismissed();
      case RewardedAdResult.earned:
        final updated = await _recordReward(
          insight.id,
          before: insight.adsWatched,
        );
        return updated == null
            ? const InsightAdNotVerified()
            : InsightAdRewarded(updated);
    }
  }

  /// Makes the server count a reward the user just earned: the DEV client
  /// report while test ad units are in use, otherwise polling until AdMob's
  /// server callback has landed. Null when not counted in time.
  Future<InsightModel?> _recordReward(String id, {required int before}) async {
    if (_trustClient) return _remote.reportAdReward(id, _transactionId());
    final deadline = DateTime.now().add(_pollTimeout);
    while (true) {
      try {
        final insight = await _remote.get(id);
        if (insight.adsWatched > before || insight.unlocked) return insight;
      } catch (e) {
        log.warning('Polling insight $id failed: $e');
      }
      if (!DateTime.now().add(_pollInterval).isBefore(deadline)) return null;
      await Future<void>.delayed(_pollInterval);
    }
  }

  String _transactionId() =>
      'dev-${List.generate(16, (_) => _random.nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
}
