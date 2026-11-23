import 'package:flutter/widgets.dart';

import '../../../../core/astro/cosmos/natal_chart.dart';
import '../../../../core/astro/cosmos/planets.dart';
import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../data/models/content/horoscope_model.dart';

extension PlanetL10n on Planet {
  String label(BuildContext context) => context.tr('cosmos_planet_$name');
  String theme(BuildContext context) => context.tr('cosmos_planet_theme_$name');
}

extension AspectL10n on AspectType {
  String label(BuildContext context) => context.tr('cosmos_aspect_$name');
  String theme(BuildContext context) => context.tr('cosmos_aspect_theme_$name');
}

extension HoroscopePeriodL10n on HoroscopePeriod {
  String label(BuildContext context) => context.tr('cosmos_period_$name');
  String title(BuildContext context) =>
      context.tr('cosmos_horoscope_title_$name');
  String dos(BuildContext context) => context.tr('cosmos_dos_$name');
  String transit(BuildContext context) => context.tr('cosmos_transit_$name');
}

extension HoroscopeCategoryL10n on HoroscopeCategory {
  String label(BuildContext context) => context.tr('cosmos_cat_$name');
}

/// Localized dates without relying on intl locale data (az month names in
/// intl differ from the design copy).
class CosmosDates {
  const CosmosDates._();

  static List<String> _months(BuildContext context, String key) =>
      context.tr(key).split(',');

  /// "21 noyabr" / "November 21".
  static String long(BuildContext context, DateTime date) =>
      _format(context, date, LocaleKeys.cosmosMonthsLong);

  /// "24 okt" / "Oct 24".
  static String short(BuildContext context, DateTime date) =>
      _format(context, date, LocaleKeys.cosmosMonthsShort);

  static String _format(BuildContext context, DateTime date, String key) {
    final months = _months(context, key);
    final month = months.length == 12 ? months[date.month - 1] : '';
    return context.tr(LocaleKeys.cosmosDateFormat).fill({
      'day': '${date.day}',
      'month': month,
    });
  }

  /// "24 okt – 22 noy" for a sun sign.
  static String signRange(BuildContext context, ZodiacSign sign) {
    final next = ZodiacSign.values[(sign.index + 1) % 12];
    // Any non-leap year works for the boundary days.
    final start = DateTime(2001, sign.startMonth, sign.startDay);
    final end = DateTime(
      2001,
      next.startMonth,
      next.startDay,
    ).subtract(const Duration(days: 1));
    return '${short(context, start)} – ${short(context, end)}';
  }

  static String range(BuildContext context, DateTime from, DateTime to) =>
      '${short(context, from)} – ${short(context, to)}';
}
