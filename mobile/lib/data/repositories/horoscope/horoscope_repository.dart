import 'dart:async';

import '../../../core/astro/zodiac.dart';
import '../../../core/helpers/logger.dart';
import '../../contracts/horoscope/horoscope_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/local/ai_cache/ai_cache_data_source.dart';
import '../../data_sources/remote/horoscope/horoscope_remote_data_source.dart';
import '../../models/content/horoscope_model.dart';
import '../../models/remote/response/horoscope_response.dart';

/// Readings come only from the server, where they are written from the
/// real sky and checked against it. Nothing is made up on the device: when
/// the server can't answer, the error reaches the screen (retry / offline).
///
/// A reading fetched once is kept on the device (the `cache`) until the
/// midnight after the day it was asked for, so opening the app again
/// shows it at once; the next day downloads the next one.
class HoroscopeRepository implements HoroscopeContract {
  HoroscopeRepository(this._remote, this._session, {AiCacheDataSource? cache})
    : _disk = cache;

  final HoroscopeRemoteDataSource _remote;
  final SessionContract _session;
  final AiCacheDataSource? _disk;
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
        'horoscope|${sign.name}|${period.name}|${date.year}-${date.month}-${date.day}|$languageCode';
    final cached = _cache[key];
    if (cached != null) return cached;

    final stored = await _disk?.read(key);
    if (stored is Map<String, dynamic>) {
      try {
        return _cache[key] = HoroscopeResponse.parse(stored);
      } catch (e) {
        log.warning('Stored horoscope unreadable, fetching again: $e');
      }
    }

    if (!await _session.ensureSession()) {
      throw const HoroscopeUnavailable();
    }
    try {
      final raw = await _remote
          .fetchJson(sign, period, date, languageCode)
          .timeout(_timeout);
      final model = HoroscopeResponse.parse(raw);
      await _disk?.write(
        key,
        raw,
        DateTime(date.year, date.month, date.day + 1),
      );
      return _cache[key] = model;
    } catch (e) {
      log.warning('Horoscope from server failed: $e');
      rethrow;
    }
  }
}
