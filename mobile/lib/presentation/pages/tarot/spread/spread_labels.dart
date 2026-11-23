import '../../../../core/constants/locale_keys.dart';
import '../../../../cubits/tarot/spread/spread_models.dart';

/// Locale keys for spread titles and positions.
class SpreadLabels {
  const SpreadLabels._();

  static String title(SpreadType type) => switch (type) {
    SpreadType.ppf => LocaleKeys.tarotSpreadPpf,
    SpreadType.mindBodySpirit => LocaleKeys.tarotSpreadMbs,
    SpreadType.love => LocaleKeys.tarotSpreadLove,
    SpreadType.career => LocaleKeys.tarotSpreadCareer,
  };

  /// `tarot_pos_<id>` (past, present, future, mind …).
  static String position(String id) => 'tarot_pos_$id';
}
