import '../../data/contracts/astro/astro_contract.dart';
import '../../data/models/astro/astro_event_model.dart';

/// Server calendar events around a moment, for the Ritual screens. Exact
/// lunation times (the on-device `MoonCycle` is good to ~1 hour).
class Lunations {
  const Lunations(this.events);

  /// Sorted by time (UTC).
  final List<AstroEventModel> events;

  /// UTC months [utc]-[before] … [utc]+[after]. Null when any month is
  /// missing (offline and not cached), so callers fall back to `MoonCycle`.
  static Future<Lunations?> around(
    AstroContract astro,
    DateTime utc, {
    int before = 1,
    int after = 1,
    bool cachedOnly = false,
  }) async {
    final months = await Future.wait([
      for (var i = -before; i <= after; i++)
        astro.calendar(utc.year, utc.month + i, cachedOnly: cachedOnly),
    ]);
    if (months.any((m) => m == null)) return null;
    return Lunations(
      [for (final m in months) ...m!]..sort((a, b) => a.at.compareTo(b.at)),
    );
  }

  /// Last [type] at or before [utc].
  DateTime? previous(AstroEventType type, DateTime utc) =>
      events.where((e) => e.type == type && !e.at.isAfter(utc)).lastOrNull?.at;

  /// First [type] strictly after [utc].
  DateTime? next(AstroEventType type, DateTime utc) =>
      events.where((e) => e.type == type && e.at.isAfter(utc)).firstOrNull?.at;
}
