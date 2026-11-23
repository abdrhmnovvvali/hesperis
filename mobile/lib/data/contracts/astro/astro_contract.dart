import '../../../core/astro/cosmos/natal_chart.dart';
import '../../models/astro/astro_event_model.dart';
import '../../models/astro/sky_model.dart';
import '../../models/local/user_profile_local_model.dart';

/// Ephemeris data from the backend with on-device / cached fallbacks.
abstract interface class AstroContract {
  /// Natal chart for [profile]: the server chart (memory → Hive → network),
  /// or the on-device approximation when it can't be fetched. Never throws
  /// for network reasons.
  Future<NatalChart> natalChart(UserProfileLocalModel profile);

  /// The server chart if it was fetched before (no network). Null otherwise.
  Future<NatalChart?> cachedNatalChart(UserProfileLocalModel profile);

  /// The sky at [at]; null when offline.
  Future<SkyModel?> sky(DateTime at);

  /// Events of the UTC calendar month [year]-[month] (lunations, eclipses,
  /// ingresses, stations), sorted by time. Null when offline and not cached.
  /// With [cachedOnly] the network is not touched.
  Future<List<AstroEventModel>?> calendar(
    int year,
    int month, {
    bool cachedOnly = false,
  });
}
