import '../helpers/configs.dart';

/// Backend (NestJS) endpoints. Paths are relative to [Configs.apiBaseUrl].
class Endpoints {
  const Endpoints._();

  static String get baseUrl => Configs.apiBaseUrl;

  // Auth
  static const authAnonymous = '/auth/anonymous';
  static const authRefresh = '/auth/refresh';
  static const authLogout = '/auth/logout';
  static const authSocial = '/auth/social';

  // Account
  static const me = '/me';
  static const meProfile = '/me/profile';
  static const meIdentities = '/me/identities';
  static String meIdentity(String provider) => '/me/identities/$provider';

  // Push notifications
  static const meDevices = '/me/devices';
  static const meNotifications = '/me/notifications';

  // Content
  static String horoscope(String sign) => '/horoscopes/$sign';

  // Tarot readings (deep reading unlock)
  static const tarotReadings = '/tarot/readings';
  static String tarotReading(String id) => '/tarot/readings/$id';
  static String tarotReadingDeep(String id) => '/tarot/readings/$id/deep';

  /// DEV only: reports a rewarded ad from the client (test ad units).
  static String tarotReadingAdReward(String id) =>
      '/tarot/readings/$id/ad-reward';

  // Places (birth place search)
  static const placesSearch = '/places/search';

  // Astro (ephemeris)
  static const astroNatal = '/astro/natal';
  static const astroSky = '/astro/sky';
  static const astroCalendar = '/astro/calendar';
}
