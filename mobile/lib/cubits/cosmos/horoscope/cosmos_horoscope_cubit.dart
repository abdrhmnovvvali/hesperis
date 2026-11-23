import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/astro/zodiac.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/network/global_failure.dart';
import '../../../data/contracts/horoscope/horoscope_contract.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/models/content/horoscope_model.dart';
import '../../../data/models/local/user_profile_local_model.dart';

/// Loads the user's sun-sign horoscope for a period (Cosmos tab and the
/// horoscope detail screen).
class CosmosHoroscopeCubit extends BaseCubit<HoroscopeModel> {
  CosmosHoroscopeCubit(
    this._horoscopes,
    this._profiles, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final HoroscopeContract _horoscopes;
  final ProfileContract _profiles;
  final DateTime Function() _now;

  UserProfileLocalModel? get profile => _profiles.current;

  /// Null until the user has entered a birth date.
  ZodiacSign? get sign => profile?.sunSign;

  DateTime get today => _now();

  HoroscopePeriod? _requested;

  /// 503 / slow answer: the AI is still writing today's reading.
  static GlobalFailure? _failureOf(Object error) => switch (error) {
    DioException(response: Response(statusCode: 503)) ||
    DioException(type: DioExceptionType.receiveTimeout) ||
    TimeoutException() => const GlobalFailure(
      messageKey: LocaleKeys.horoscopePreparing,
    ),
    DioException(type: DioExceptionType.connectionError) ||
    HoroscopeUnavailable() => const GlobalFailure(
      messageKey: LocaleKeys.horoscopeOffline,
    ),
    _ => null,
  };

  Future<void> load(HoroscopePeriod period, String languageCode) async {
    final s = sign;
    if (s == null) return;
    _requested = period;
    // Readings come from the server only (written from the real sky); an
    // offline device surfaces through [_failureOf] instead of a pre-check.
    await run(
      () => _horoscopes.horoscope(s, period, _now(), languageCode),
      requiresNetwork: false,
      failureOf: _failureOf,
    );
    // A tab switch during a load is dropped by `run`; catch up with it.
    final shown = data?.period;
    if (shown != null && shown != _requested && !isBusy) {
      await load(_requested!, languageCode);
    }
  }
}
