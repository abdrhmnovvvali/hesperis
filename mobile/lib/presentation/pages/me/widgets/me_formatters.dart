import 'package:flutter/widgets.dart';

import '../../../../core/astro/moon_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../data/models/local/journal_entry_model.dart';
import '../../../../data/models/local/me/love_test_result_model.dart';

/// Localized labels and colors used across the Me section.
extension JournalTypeUi on JournalType {
  String label(BuildContext context) => context.tr(switch (this) {
    JournalType.daily => LocaleKeys.meTypeDaily,
    JournalType.gratitude => LocaleKeys.meTypeGratitude,
    JournalType.dream => LocaleKeys.meTypeDream,
    JournalType.shadow => LocaleKeys.meTypeShadow,
    JournalType.intention => LocaleKeys.meTypeIntention,
    JournalType.tarot => LocaleKeys.meTypeTarot,
  });

  Color get color => switch (this) {
    JournalType.daily => AppColors.textBody,
    JournalType.gratitude => AppColors.gold,
    JournalType.dream => AppColors.lavender,
    JournalType.shadow => AppColors.textTertiary,
    JournalType.intention => AppColors.warning,
    JournalType.tarot => AppColors.success,
  };

  String promptLabel(BuildContext context) => context.tr(switch (this) {
    JournalType.daily => LocaleKeys.mePromptDaily,
    JournalType.gratitude => LocaleKeys.mePromptGratitude,
    JournalType.dream => LocaleKeys.mePromptDream,
    JournalType.shadow => LocaleKeys.mePromptShadow,
    JournalType.intention => LocaleKeys.mePromptIntention,
    JournalType.tarot => LocaleKeys.mePromptTarot,
  });

  String placeholder(BuildContext context) => context.tr(switch (this) {
    JournalType.daily => LocaleKeys.mePlaceholderDaily,
    JournalType.gratitude => LocaleKeys.mePlaceholderGratitude,
    JournalType.dream => LocaleKeys.mePlaceholderDream,
    JournalType.shadow => LocaleKeys.mePlaceholderShadow,
    JournalType.intention => LocaleKeys.mePlaceholderIntention,
    JournalType.tarot => LocaleKeys.mePlaceholderTarot,
  });
}

extension MoonPhaseUi on MoonPhase {
  String label(BuildContext context) => context.tr(switch (this) {
    MoonPhase.newMoon => LocaleKeys.mePhaseNewMoon,
    MoonPhase.waxingCrescent => LocaleKeys.mePhaseWaxingCrescent,
    MoonPhase.firstQuarter => LocaleKeys.mePhaseFirstQuarter,
    MoonPhase.waxingGibbous => LocaleKeys.mePhaseWaxingGibbous,
    MoonPhase.fullMoon => LocaleKeys.mePhaseFullMoon,
    MoonPhase.waningGibbous => LocaleKeys.mePhaseWaningGibbous,
    MoonPhase.lastQuarter => LocaleKeys.mePhaseLastQuarter,
    MoonPhase.waningCrescent => LocaleKeys.mePhaseWaningCrescent,
  });
}

extension LoveLanguageUi on LoveLanguage {
  String label(BuildContext context) => context.tr(switch (this) {
    LoveLanguage.words => LocaleKeys.meLoveWords,
    LoveLanguage.time => LocaleKeys.meLoveTime,
    LoveLanguage.gifts => LocaleKeys.meLoveGifts,
    LoveLanguage.service => LocaleKeys.meLoveService,
    LoveLanguage.touch => LocaleKeys.meLoveTouch,
  });
}

class MeFormat {
  const MeFormat._();

  static const _months = [
    LocaleKeys.meMonth1,
    LocaleKeys.meMonth2,
    LocaleKeys.meMonth3,
    LocaleKeys.meMonth4,
    LocaleKeys.meMonth5,
    LocaleKeys.meMonth6,
    LocaleKeys.meMonth7,
    LocaleKeys.meMonth8,
    LocaleKeys.meMonth9,
    LocaleKeys.meMonth10,
    LocaleKeys.meMonth11,
    LocaleKeys.meMonth12,
  ];

  static const _weekdays = [
    LocaleKeys.meWd1,
    LocaleKeys.meWd2,
    LocaleKeys.meWd3,
    LocaleKeys.meWd4,
    LocaleKeys.meWd5,
    LocaleKeys.meWd6,
    LocaleKeys.meWd7,
  ];

  static String two(int v) => v.toString().padLeft(2, '0');

  /// `21 noy`
  static String dayMonth(BuildContext context, DateTime d) =>
      '${d.day} ${context.tr(_months[d.month - 1])}';

  /// `21 noy · 21:48`
  static String dayMonthTime(BuildContext context, DateTime d) =>
      '${dayMonth(context, d)} · ${two(d.hour)}:${two(d.minute)}';

  /// Short weekday (Mon = 1).
  static String weekday(BuildContext context, DateTime d) =>
      context.tr(_weekdays[d.weekday - 1]);

  /// `Bu gün`, `Dünən`, else `18 noy` (with year if not this year).
  static String relative(BuildContext context, DateTime d, DateTime now) {
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return context.tr(LocaleKeys.meToday);
    if (diff == 1) return context.tr(LocaleKeys.meYesterday);
    final base = dayMonth(context, d);
    return d.year == now.year ? base : '$base ${d.year}';
  }

  /// `14.11.1997`
  static String date(DateTime d) => '${two(d.day)}.${two(d.month)}.${d.year}';
}
