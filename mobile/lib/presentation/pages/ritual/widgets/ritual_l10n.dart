import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../core/astro/moon_calculator.dart';
import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../data/models/astro/astro_event_model.dart';
import '../../../../data/models/local/ritual/manifest_state_model.dart';

String _snake(String camel) =>
    camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

extension MoonPhaseRitualL10n on MoonPhase {
  String label(BuildContext context) =>
      context.tr('ritual_phase_${_snake(name)}');
  String meaning(BuildContext context) =>
      context.tr('ritual_meaning_${_snake(name)}');
  String hint(BuildContext context) =>
      context.tr('ritual_hint_${_snake(name)}');
}

extension AstroEventRitualL10n on AstroEventModel {
  /// "Ay tutulması · tam", "Merkuri retroqrad başlayır".
  String label(BuildContext context) {
    final planetName = planet == null
        ? ''
        : context.tr('ritual_planet_${planet!.name}');
    return switch (type) {
      AstroEventType.solarEclipse || AstroEventType.lunarEclipse => [
        context.tr('ritual_event_${_snake(type.name)}'),
        if (eclipseKind != null)
          context.tr('ritual_eclipse_${eclipseKind!.name}'),
      ].join(' · '),
      AstroEventType.stationRetrograde || AstroEventType.stationDirect =>
        context.tr('ritual_event_${_snake(type.name)}').fill({
          'planet': planetName,
        }),
      _ => '',
    };
  }
}

extension ZodiacRitualL10n on ZodiacSign {
  /// Locative form: "Buğada", "in Taurus".
  String inSign(BuildContext context) => context.tr('ritual_in_sign_$name');
}

/// Formatting helpers for the Ritual screens.
class RitualFormat {
  const RitualFormat._();

  /// Azerbaijani ordinal with vowel harmony: 1-ci, 3-cü, 6-cı, 9-cu…
  static String azOrdinal(int n) {
    const units = ['', 'ci', 'ci', 'cü', 'cü', 'ci', 'cı', 'ci', 'ci', 'cu'];
    const tens = ['', 'cu', 'ci', 'cu', 'cı', 'ci', 'cı', 'ci', 'ci', 'cı'];
    final String suffix;
    if (n == 0) {
      suffix = 'cı';
    } else if (n % 10 != 0) {
      suffix = units[n % 10];
    } else if (n % 100 != 0) {
      suffix = tens[(n ~/ 10) % 10];
    } else if (n % 1000 != 0) {
      suffix = 'cü';
    } else {
      suffix = 'ci';
    }
    return '$n-$suffix';
  }

  static Map<String, String> ordinal(int n) => {'n': '$n', 'ord': azOrdinal(n)};

  /// "5-ci gün" / "Day 5".
  static String dayN(BuildContext context, int n) =>
      context.tr(LocaleKeys.ritualDayN).fill(ordinal(n));

  static String _locale(BuildContext context) =>
      Localizations.localeOf(context).languageCode;

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// "24 noyabr".
  static String dayMonth(BuildContext context, DateTime d) =>
      DateFormat('d MMMM', _locale(context)).format(d.toLocal());

  /// "24 noy".
  static String dayMonthShort(BuildContext context, DateTime d) =>
      DateFormat('d MMM', _locale(context)).format(d.toLocal());

  /// "18:54" (local).
  static String time(DateTime d) => DateFormat('HH:mm').format(d.toLocal());

  /// "Noyabr 2026".
  static String monthYear(BuildContext context, DateTime d) =>
      _cap(DateFormat('LLLL y', _locale(context)).format(d));

  static String sessionName(
    BuildContext context,
    ManifestMethod method,
    int index,
  ) {
    if (method == ManifestMethod.m555) {
      return context.tr(LocaleKeys.ritualSessionDaily);
    }
    return context.tr(switch (index) {
      0 => LocaleKeys.ritualSessionMorning,
      1 => LocaleKeys.ritualSessionDay,
      _ => LocaleKeys.ritualSessionEvening,
    });
  }

  /// "Axşam sessiyası".
  static String sessionTitle(
    BuildContext context,
    ManifestMethod method,
    int index,
  ) => context.tr(LocaleKeys.ritualSessionTitle).fill({
    'name': sessionName(context, method, index),
  });

  /// "Tam Aya 3 gün qalıb" / "Tam Ay sabahdır" / "Bu gün Tam Aydır".
  static String countdown(
    BuildContext context, {
    required bool toFull,
    required int days,
  }) {
    if (days <= 0) {
      return context.tr(
        toFull ? LocaleKeys.ritualFullToday : LocaleKeys.ritualNewToday,
      );
    }
    if (days == 1) {
      return context.tr(
        toFull ? LocaleKeys.ritualFullTomorrow : LocaleKeys.ritualNewTomorrow,
      );
    }
    return context
        .tr(toFull ? LocaleKeys.ritualDaysToFull : LocaleKeys.ritualDaysToNew)
        .fill({'n': '$days'});
  }

  /// "3 gün sonra" / "Sabah" / "Bu gün".
  static String inDays(BuildContext context, int days) {
    if (days <= 0) return context.tr(LocaleKeys.ritualStatusToday);
    if (days == 1) return context.tr(LocaleKeys.ritualStatusTomorrow);
    return context.tr(LocaleKeys.ritualStatusInDays).fill({'n': '$days'});
  }
}
