import '../../../core/astro/moon_calculator.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../data/models/content/tarot_card_model.dart';

/// "Bugünkü mesajın" synthesized on device from localized templates:
/// moon phase sentence + today's card sentence + personal-day advice.
///
/// Holds only keys and arguments; the page resolves them with `context.tr`.
// TODO(backend): replace with the personal daily synthesis endpoint.
class TodayMessage {
  const TodayMessage({
    required this.templateKey,
    required this.phaseKey,
    required this.dayKey,
    this.cardKey,
    this.cardName,
  });

  /// Builds the message for [day]. Card sentence rotates through 3 variants
  /// by day so the same card reads differently on different days.
  factory TodayMessage.compose({
    required DateTime day,
    required MoonPhase phase,
    DrawnCard? card,
    int? personalDay,
  }) {
    final variants = [
      LocaleKeys.todayMsgCard1,
      LocaleKeys.todayMsgCard2,
      LocaleKeys.todayMsgCard3,
    ];
    return TodayMessage(
      templateKey: card == null
          ? LocaleKeys.todayMsgTemplateNoCard
          : LocaleKeys.todayMsgTemplate,
      phaseKey: phaseSentenceKey(phase),
      cardKey: card == null
          ? null
          : card.reversed
          ? LocaleKeys.todayMsgCardReversed
          : variants[dayOfYear(day) % variants.length],
      cardName: card?.card.name,
      dayKey: personalDay == null || personalDay < 1 || personalDay > 9
          ? LocaleKeys.todayMsgDayNone
          : 'today_msg_day_$personalDay',
    );
  }

  final String templateKey;
  final String phaseKey;
  final String? cardKey;
  final String? cardName;
  final String dayKey;

  static String phaseSentenceKey(MoonPhase phase) =>
      'today_msg_phase_${phase.name}';

  static String phaseNameKey(MoonPhase phase) => 'today_phase_${phase.name}';

  /// Builds the final text with a translator (`context.tr`).
  String resolve(String Function(String key) tr) {
    String fill(String text, Map<String, String> values) => values.entries.fold(
      text,
      (acc, e) => acc.replaceAll('{${e.key}}', e.value),
    );
    final cardSentence = cardKey == null
        ? ''
        : fill(tr(cardKey!), {'card': cardName ?? ''});
    return fill(tr(templateKey), {
      'phase': tr(phaseKey),
      'card': cardSentence,
      'day': tr(dayKey),
    });
  }
}

/// 1-based day of the year (local calendar).
int dayOfYear(DateTime d) =>
    DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(d.year)).inDays +
    1;

/// Picks one of [count] rotating items (affirmations, questions) for [day].
int rotatingIndex(DateTime day, int count) => dayOfYear(day) % count;
