import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/zodiac.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/data_sources/local/ritual/moon_cycle.dart';
import '../../../data/models/astro/astro_event_model.dart';
import '../lunations.dart';

class MoonCalendarState extends Equatable {
  const MoonCalendarState({
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    this.extras = const [],
    this.moonIngresses = const [],
    this.exact = false,
  });

  /// First day of the shown month (local).
  final DateTime month;
  final DateTime selected;
  final DateTime today;

  /// New / full moons of [month].
  final List<MoonEvent> events;

  /// Eclipses and Mercury / Venus / Mars stations of [month] (server only).
  final List<AstroEventModel> extras;

  /// Moon sign changes around [month], sorted (server only).
  final List<AstroEventModel> moonIngresses;

  /// [events] come from the server calendar (exact times).
  final bool exact;

  /// Moon sign at local noon of [day] from the server ingresses; null when
  /// they don't cover it (the page then falls back to on-device math).
  ZodiacSign? moonSignOn(DateTime day) {
    final noon = DateTime(day.year, day.month, day.day, 12).toUtc();
    ZodiacSign? sign;
    for (final e in moonIngresses) {
      if (e.at.isAfter(noon)) break;
      sign = e.sign;
    }
    return sign;
  }

  static bool _sameDay(DateTime utc, DateTime day) {
    final l = utc.toLocal();
    return l.year == day.year && l.month == day.month && l.day == day.day;
  }

  /// Event on [day] (local date), if any.
  MoonEvent? eventOn(DateTime day) {
    for (final e in events) {
      if (_sameDay(e.utc, day)) return e;
    }
    return null;
  }

  /// Eclipses / stations on [day] (local date).
  List<AstroEventModel> extrasOn(DateTime day) =>
      extras.where((e) => _sameDay(e.at, day)).toList();

  MoonCalendarState copyWith({
    DateTime? selected,
    List<MoonEvent>? events,
    List<AstroEventModel>? extras,
    List<AstroEventModel>? moonIngresses,
    bool? exact,
  }) => MoonCalendarState(
    month: month,
    selected: selected ?? this.selected,
    today: today,
    events: events ?? this.events,
    extras: extras ?? this.extras,
    moonIngresses: moonIngresses ?? this.moonIngresses,
    exact: exact ?? this.exact,
  );

  @override
  List<Object?> get props => [
    month,
    selected,
    today,
    events,
    extras,
    moonIngresses,
    exact,
  ];
}

/// Month paging + selected day. On-device New / Full Moons show at once;
/// [load] (and every month change) upgrades them to the server calendar
/// with exact times, eclipses and retrograde stations when available.
class MoonCalendarCubit extends Cubit<MoonCalendarState> {
  MoonCalendarCubit(this._astro, {DateTime Function()? clock})
    : super(_initial((clock ?? DateTime.now)()));

  final AstroContract _astro;

  static const _stationPlanets = {Planet.mercury, Planet.venus, Planet.mars};

  static DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

  static MoonCalendarState _initial(DateTime now) {
    final today = _date(now);
    return MoonCalendarState(
      month: DateTime(today.year, today.month),
      selected: today,
      today: today,
      events: MoonCycle.eventsInMonth(today.year, today.month),
    );
  }

  Future<void> load() => _enrich(state.month);

  void select(DateTime day) => emit(state.copyWith(selected: _date(day)));

  void previousMonth() => _goTo(state.month.year, state.month.month - 1);

  void nextMonth() => _goTo(state.month.year, state.month.month + 1);

  void _goTo(int year, int month) {
    final first = DateTime(year, month);
    final isCurrent =
        first.year == state.today.year && first.month == state.today.month;
    emit(
      MoonCalendarState(
        month: first,
        selected: isCurrent ? state.today : first,
        today: state.today,
        events: MoonCycle.eventsInMonth(first.year, first.month),
      ),
    );
    _enrich(first);
  }

  /// Local month [month] spans parts of the neighbouring UTC months, so
  /// those are fetched too (all cached after the first time).
  Future<void> _enrich(DateTime month) async {
    final mid = DateTime.utc(month.year, month.month, 15);
    final lunations = await Lunations.around(_astro, mid);
    if (lunations == null || isClosed || state.month != month) return;
    bool inMonth(AstroEventModel e) {
      final l = e.at.toLocal();
      return l.year == month.year && l.month == month.month;
    }

    final shown = lunations.events.where(inMonth);
    emit(
      state.copyWith(
        exact: true,
        events: [
          for (final e in shown)
            if (e.type == AstroEventType.newMoon)
              MoonEvent(MoonEventType.newMoon, e.at)
            else if (e.type == AstroEventType.fullMoon)
              MoonEvent(MoonEventType.fullMoon, e.at),
        ],
        extras: [
          for (final e in shown)
            if (e.type.isEclipse ||
                (e.type.isStation && _stationPlanets.contains(e.planet)))
              e,
        ],
        moonIngresses: [
          for (final e in lunations.events)
            if (e.type == AstroEventType.ingress &&
                e.planet == Planet.moon &&
                e.sign != null)
              e,
        ],
      ),
    );
  }
}
