class HiveKeys {
  const HiveKeys._();

  // Boxes
  static const settingsBox = 'settingsBox';
  static const profileBox = 'profileBox';
  static const progressBox = 'progressBox';

  /// AES-encrypted; key lives in secure storage.
  static const journalBox = 'journalBox';

  /// Feature boxes (one per feature that needs local state).
  static const manifestBox = 'manifestBox';
  static const visionBoardBox = 'visionBoardBox';
  static const favoritesBox = 'favoritesBox';

  /// Server astro results (natal chart per birth data, calendar months) so
  /// they keep working offline after the first fetch.
  static const astroBox = 'astroBox';

  /// Server AI texts (horoscopes, unlocked analyses) with an expiry time.
  static const aiCacheBox = 'aiCacheBox';

  // Keys
  /// Present once the app has launched on this install. The iOS Keychain
  /// survives uninstall, Hive doesn't — so a missing marker means a fresh
  /// install and any Keychain tokens left over are stale.
  static const installMarker = 'installMarker';
}
