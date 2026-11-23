import '../../core/controllers/settings_controller.dart';
import '../../data/models/content/tarot_card_model.dart';

/// What the free tier can open in the Tarot section.
///
/// Placeholder until purchases land: there is no entitlement source yet, so
/// [isPremium] is always false and every PRO item routes to the paywall.
class TarotAccess {
  const TarotAccess._();

  static bool isPremium = false;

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
