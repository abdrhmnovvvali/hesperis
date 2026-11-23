import 'dart:async';

import '../../../core/astro/cosmos/natal_chart.dart';
import '../../../core/helpers/logger.dart';
import '../../contracts/astro/astro_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/local/astro/astro_cache_data_source.dart';
import '../../data_sources/remote/astro/astro_remote_data_source.dart';
import '../../models/astro/astro_event_model.dart';
import '../../models/astro/natal_chart_response.dart';
import '../../models/astro/sky_model.dart';
import '../../models/local/user_profile_local_model.dart';

/// Server ephemeris first; results are cached in memory and in Hive so
/// they keep working offline. Without either, callers fall back to the
/// on-device math in `core/astro`.
class AstroRepository implements AstroContract {
  AstroRepository(this._remote, this._cache, this._session);

  final AstroRemoteDataSource _remote;
  final AstroCacheDataSource _cache;
  final SessionContract _session;

  final Map<String, NatalChart> _charts = {};
  final Map<String, List<AstroEventModel>> _months = {};
  final Map<String, SkyModel> _skies = {};

  static const _timeout = Duration(seconds: 8);

  /// Bump when the cached JSON shape or the server math changes.
  static const _version = 'v1';

  static String natalKey(UserProfileLocalModel p) {
    final body = AstroRemoteDataSource.natalBody(p);
    String coord(Object? v) =>
        v == null ? '-' : (v as double).toStringAsFixed(4);
    return [
      'natal',
      _version,
      body['birthDate'],
      body['birthTime'] ?? '-',
      coord(body['latitude']),
      coord(body['longitude']),
      body['timezone'] ?? body['utcOffsetMinutes'] ?? '-',
    ].join('|');
  }

  static String monthKey(int year, int month) {
    final d = DateTime.utc(year, month);
    return 'calendar|$_version|${d.year}-${d.month.toString().padLeft(2, '0')}';
  }

  Future<bool> _online() async {
    try {
      return await _session.ensureSession().timeout(_timeout);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<NatalChart?> cachedNatalChart(UserProfileLocalModel profile) async {
    final key = natalKey(profile);
    final mem = _charts[key];
    if (mem != null) return mem;
    final raw = await _cache.read(key);
    if (raw is! Map<String, dynamic>) return null;
    try {
      return _charts[key] = NatalChartResponse.parse(raw, profile.birthMoment);
    } catch (e) {
      log.warning('Cached natal chart unreadable: $e');
      return null;
    }
  }

  @override
  Future<NatalChart> natalChart(UserProfileLocalModel profile) async {
    final cached = await cachedNatalChart(profile);
    if (cached != null) return cached;
    try {
      if (await _online()) {
        final raw = await _remote.natal(profile).timeout(_timeout);
        final chart = NatalChartResponse.parse(raw, profile.birthMoment);
        final key = natalKey(profile);
        _charts[key] = chart;
        await _cache.write(key, raw);
        return chart;
      }
    } catch (e) {
      log.warning('Natal chart from server failed, using on-device: $e');
    }
    return NatalChart.compute(
      profile.birthMoment,
      timeKnown: profile.knowsBirthTime,
    );
  }

  @override
  Future<SkyModel?> sky(DateTime at) async {
    final utc = at.toUtc();
    // One snapshot per hour is plenty for banners.
    final key = '${utc.year}-${utc.month}-${utc.day}T${utc.hour}';
    final cached = _skies[key];
    if (cached != null) return cached;
    try {
      if (await _online()) {
        return _skies[key] = await _remote.sky(utc).timeout(_timeout);
      }
    } catch (e) {
      log.warning('Sky from server failed: $e');
    }
    return null;
  }

  @override
  Future<List<AstroEventModel>?> calendar(
    int year,
    int month, {
    bool cachedOnly = false,
  }) async {
    final d = DateTime.utc(year, month);
    final key = monthKey(d.year, d.month);
    final mem = _months[key];
    if (mem != null) return mem;
    final raw = await _cache.read(key);
    if (raw is List) {
      try {
        return _months[key] = [
          for (final e in raw)
            ?AstroEventModel.tryParse(e as Map<String, dynamic>),
        ];
      } catch (e) {
        log.warning('Cached calendar unreadable: $e');
      }
    }
    if (cachedOnly) return null;
    try {
      if (await _online()) {
        final events = await _remote
            .calendar(d.year, d.month)
            .timeout(_timeout);
        _months[key] = events;
        await _cache.write(key, [for (final e in events) e.toJson()]);
        return events;
      }
    } catch (e) {
      log.warning('Calendar from server failed: $e');
    }
    return null;
  }
}
