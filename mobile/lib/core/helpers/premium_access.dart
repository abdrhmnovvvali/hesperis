import 'configs.dart';

/// Who gets Premium content, app-wide.
///
/// While purchases are off ([Configs.premiumEnabled] false) nothing can be
/// bought, so everything Premium would open is free and no Premium UI is
/// shown. Once purchases land, [entitled] comes from the store.
class PremiumAccess {
  const PremiumAccess._();

  /// Premium can be bought in this build. Tests flip it to cover the gates.
  static bool purchasable = Configs.premiumEnabled;

  /// The user owns Premium. No entitlement source yet.
  static bool entitled = false;

  /// Premium content is open: bought, or nothing to buy.
  static bool get unlocked => !purchasable || entitled;
}
