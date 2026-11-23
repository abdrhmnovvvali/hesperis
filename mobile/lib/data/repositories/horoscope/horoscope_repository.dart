import 'dart:async';

import '../../../core/astro/zodiac.dart';
import '../../../core/helpers/logger.dart';
import '../../contracts/horoscope/horoscope_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/remote/horoscope/horoscope_remote_data_source.dart';
import '../../models/content/horoscope_model.dart';

/// Readings come only from the server, where they are written from the
/// real sky and checked against it. Nothing is made up on the device: when
/// the server can't answer, the error reaches the screen (retry / offline).
class HoroscopeRepository implements HoroscopeContract {
  HoroscopeRepository(this._remote, this._session);

  final HoroscopeRemoteDataSource _remote;
  final SessionContract _session;
  final Map<String, HoroscopeModel> _cache = {};

  /// The first request of the day waits for the AI to write the reading.
  static const _timeout = Duration(seconds: 60);

  @override
  Future<HoroscopeModel> horoscope(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String languageCode,
  ) async {
    final key =
        '${sign.name}|${period.name}|${date.year}-${date.month}-${date.day}|$languageCode';
    final cached = _cache[key];
    if (cached != null) return cached;

    if (!await _session.ensureSession()) {
      throw const HoroscopeUnavailable();
    }
    try {
      final model = await _remote
          .fetch(sign, period, date, languageCode)
          .timeout(_timeout);
      return _cache[key] = model;
    } catch (e) {
      log.warning('Horoscope from server failed: $e');
      rethrow;
    }
  }
}
