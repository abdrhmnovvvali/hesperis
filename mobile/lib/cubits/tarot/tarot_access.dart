import '../../core/controllers/settings_controller.dart';
import '../../core/helpers/premium_access.dart';
import '../../data/models/content/tarot_card_model.dart';

/// What the free tier can open in the Tarot section. While Premium can't be
/// bought, everything is open (see [PremiumAccess]).
class TarotAccess {
  const TarotAccess._();

  static bool get isPremium => PremiumAccess.unlocked;

  /// Ace, 2 and 3 of every suit are free; majors are always free.
  static const freeMinorRanks = 3;

  static bool isLocked(TarotCardModel card) =>
      !isPremium && !card.isMajor && card.number > freeMinorRanks;
}

/// Injectable "now" and language so cubits stay testable.
typedef Clock = DateTime Function();
typedef LanguageReader = String Function();

DateTime systemClock() => DateTime.now();
String settingsLanguage() => SettingsController.language;
