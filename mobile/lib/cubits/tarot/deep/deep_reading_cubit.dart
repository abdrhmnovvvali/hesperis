import 'dart:async';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/network/global_failure.dart';
import '../../../data/contracts/tarot_reading/tarot_reading_contract.dart';
import '../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../spread/spread_models.dart';

/// What the deep reading route needs (passed via `extra`).
class DeepReadingArgs extends Equatable {
  const DeepReadingArgs({required this.spread, required this.reading});

  /// The drawn cards (shown next to their interpretation).
  final SpreadReading spread;

  /// The unlocked server reading.
  final TarotReadingModel reading;

  @override
  List<Object?> get props => [spread, reading];
}

class _Locked implements Exception {
  const _Locked();
}

class _Busy implements Exception {
  const _Busy();
}

/// Loads (and the first time, lets the AI write) the deep reading.
class DeepReadingCubit extends BaseCubit<DeepReadingModel> {
  DeepReadingCubit(this._readings, this.args);

  final TarotReadingContract _readings;
  final DeepReadingArgs args;

  static GlobalFailure? _failureOf(Object error) => switch (error) {
    _Busy() || TimeoutException() => const GlobalFailure(
      messageKey: LocaleKeys.tarotDeepPreparing,
    ),
    _Locked() => const GlobalFailure(messageKey: LocaleKeys.tarotDeepLocked),
    TarotReadingUnavailable() ||
    DioException(type: DioExceptionType.connectionError) ||
    DioException(
      type: DioExceptionType.connectionTimeout,
    ) => const GlobalFailure.network(),
    _ => null,
  };

  Future<void> load() {
    final cached = args.reading.deep;
    if (cached != null && data == null) {
      emit(Success(cached));
      return Future.value();
    }
    return run(() async {
      return switch (await _readings.deep(args.reading.id)) {
        DeepReady(:final reading) => reading,
        DeepLocked() => throw const _Locked(),
        DeepBusy() => throw const _Busy(),
      };
    }, failureOf: _failureOf);
  }
}
