import 'package:flutter/widgets.dart';

import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/today/today/today_cubit.dart';

/// Localized date / greeting helpers for the Today screens.
extension TodayFormat on BuildContext {
  /// "Şənbə, 21 noyabr".
  String todayDate(DateTime d) => tr(LocaleKeys.todayDate).fill({
    'weekday': tr('today_weekday_${d.weekday}'),
    'day': '${d.day}',
    'month': tr('today_month_${d.month}'),
  });

  /// Monday = 1 … Sunday = 7 → "B.e", "Ç.a" …
  String weekdayShort(int weekday) => tr('today_weekday_short_$weekday');

  String greeting(DayPart part) => tr(switch (part) {
    DayPart.morning => LocaleKeys.todayGreetingMorning,
    DayPart.afternoon => LocaleKeys.todayGreetingAfternoon,
    DayPart.evening => LocaleKeys.todayGreetingEvening,
    DayPart.night => LocaleKeys.todayGreetingNight,
  });
}

/// `#RRGGBB` for inline SVG strings built from `AppColors`.
String svgHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
