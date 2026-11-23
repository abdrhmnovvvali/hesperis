import 'dart:math';

import '../../../../core/astro/moon_calculator.dart';

enum MoonEventType { newMoon, fullMoon }

/// A new or full moon at an exact UTC instant.
class MoonEvent {
  const MoonEvent(this.type, this.utc);

  final MoonEventType type;
  final DateTime utc;

  bool get isFull => type == MoonEventType.fullMoon;

  @override
  String toString() => '${type.name} $utc';
}

/// Finds exact new / full moons. Starts from the mean lunation
/// (`MoonCalculator.age`) and refines on the Sun–Moon elongation, so dates
/// are good to roughly an hour.
class MoonCycle {
  const MoonCycle._();

  static const _synodic = MoonCalculator.synodicMonth;
  static final _j2000 = DateTime.utc(2000, 1, 1, 12);

  static double _rad(double deg) => deg * pi / 180;

  /// Apparent ecliptic longitude of the Sun (low precision, ±0.01°).
  static double sunLongitude(DateTime utc) {
    final d = utc.difference(_j2000).inSeconds / 86400;
    final l0 = 280.460 + 0.9856474 * d;
    final g = _rad(357.528 + 0.9856003 * d);
    return (l0 + 1.915 * sin(g) + 0.020 * sin(2 * g)) % 360;
  }

  /// Moon − Sun longitude, 0…360 (0 = new, 180 = full).
  static double elongation(DateTime utc) =>
      (MoonCalculator.longitude(utc) - sunLongitude(utc)) % 360;

  static double _target(MoonEventType t) =>
      t == MoonEventType.newMoon ? 0 : 180;

  static DateTime _refine(DateTime guess, MoonEventType type) {
    var t = guess;
    for (var i = 0; i < 8; i++) {
      var diff = (elongation(t) - _target(type)) % 360;
      if (diff > 180) diff -= 360;
      // Mean relative motion ≈ 12.19°/day.
      final days = diff / 12.190749;
      t = t.subtract(Duration(seconds: (days * 86400).round()));
      if (days.abs() < 1 / 1440) break;
    }
    return t;
  }

  static DateTime _meanAfter(DateTime from, MoonEventType type) {
    final targetAge = type == MoonEventType.newMoon ? 0.0 : _synodic / 2;
    var delta = (targetAge - MoonCalculator.age(from)) % _synodic;
    if (delta < 0) delta += _synodic;
    return from.add(Duration(seconds: (delta * 86400).round()));
  }

  static const _lunation = Duration(seconds: 2551443); // 29.530589 d

  /// First [type] strictly after [from].
  static DateTime next(DateTime from, MoonEventType type) {
    final utc = from.toUtc();
    var e = _refine(_meanAfter(utc, type), type);
    // Refinement stops within ~1 min, so treat anything that close as the
    // same instant.
    while (e.difference(utc).inSeconds <= 120) {
      e = _refine(e.add(_lunation), type);
    }
    var prev = _refine(e.subtract(_lunation), type);
    while (prev.isAfter(utc)) {
      e = prev;
      prev = _refine(e.subtract(_lunation), type);
    }
    return e;
  }

  /// Last [type] at or before [from].
  static DateTime previous(DateTime from, MoonEventType type) {
    final utc = from.toUtc();
    final n = next(utc, type);
    return _refine(n.subtract(_lunation), type);
  }

  static DateTime nextNewMoon(DateTime from) =>
      next(from, MoonEventType.newMoon);
  static DateTime nextFullMoon(DateTime from) =>
      next(from, MoonEventType.fullMoon);
  static DateTime previousNewMoon(DateTime from) =>
      previous(from, MoonEventType.newMoon);
  static DateTime previousFullMoon(DateTime from) =>
      previous(from, MoonEventType.fullMoon);

  /// The Full Moon a ritual refers to: the last one if it was at most
  /// [graceDays] calendar days ago, otherwise the next one.
  static DateTime ritualFullMoon(DateTime now, {int graceDays = 3}) {
    final prev = previousFullMoon(now);
    return daysBetween(prev, now) <= graceDays ? prev : nextFullMoon(now);
  }

  /// New and full moons whose **local** date falls in [year]-[month],
  /// in chronological order.
  static List<MoonEvent> eventsInMonth(int year, int month) {
    final start = DateTime(year, month);
    final end = DateTime(year, month + 1);
    final events = <MoonEvent>[];
    for (final type in MoonEventType.values) {
      var t = next(start.subtract(const Duration(seconds: 1)), type);
      while (t.toLocal().isBefore(end)) {
        events.add(MoonEvent(type, t));
        t = next(t.add(const Duration(days: 1)), type);
      }
    }
    events.sort((a, b) => a.utc.compareTo(b.utc));
    return events;
  }

  /// Whole calendar days from [from] to [to] (local dates).
  static int daysBetween(DateTime from, DateTime to) {
    final a = from.toLocal();
    final b = to.toLocal();
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }
}
