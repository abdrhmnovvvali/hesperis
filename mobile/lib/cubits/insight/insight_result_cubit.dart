import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/base/cubit/base_cubit.dart';
import '../../core/constants/locale_keys.dart';
import '../../core/network/global_failure.dart';
import '../../data/contracts/insight/insight_contract.dart';
import '../../data/models/insight/insight_model.dart';
import 'insight_args.dart';

class _Locked implements Exception {
  const _Locked();
}

class _StillWriting implements Exception {
  const _StillWriting();
}

/// Fetches the AI text of an unlocked insight. While the server is still
/// writing it (503) it asks again every few seconds (3 s), for up to
/// about 150 s (the server keeps trying that long); then it gives up with a friendly "taking longer".
class InsightResultCubit extends BaseCubit<InsightResultModel> {
  InsightResultCubit(
    this._insights,
    this.args, {
    this._retryInterval = const Duration(seconds: 3),
    this._retryTimeout = const Duration(seconds: 150),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final InsightContract _insights;
  final InsightArgs args;
  final Duration _retryInterval;
  final Duration _retryTimeout;
  final DateTime Function() _clock;

  static GlobalFailure? _failureOf(Object error) => switch (error) {
    _StillWriting() || TimeoutException() => const GlobalFailure(
      messageKey: LocaleKeys.insightsTakingLonger,
    ),
    _Locked() => const GlobalFailure(messageKey: LocaleKeys.insightsErrLocked),
    InsightUnavailable() ||
    DioException(type: DioExceptionType.connectionError) ||
    DioException(
      type: DioExceptionType.connectionTimeout,
    ) => const GlobalFailure.network(),
    _ => null,
  };

  /// Shows the saved interpretation, if the route got one. True when shown.
  bool showCached() {
    final cached = args.cached;
    if (cached == null) return false;
    emit(Success(cached));
    return true;
  }

  Future<void> load(String insightId) => run(
    () => _fetch(insightId),
    onSuccess: (result) async => args.onResult?.call(result),
    failureOf: _failureOf,
  );

  Future<InsightResultModel> _fetch(String id) async {
    final deadline = _clock().add(_retryTimeout);
    while (true) {
      final outcome = await _insights.result(id, dreamText: args.dreamText);
      switch (outcome) {
        case InsightReady(:final result):
          return result;
        case InsightLocked():
          throw const _Locked();
        case InsightBusy():
          if (isClosed || !_clock().add(_retryInterval).isBefore(deadline)) {
            throw const _StillWriting();
          }
          await Future<void>.delayed(_retryInterval);
      }
    }
  }
}
