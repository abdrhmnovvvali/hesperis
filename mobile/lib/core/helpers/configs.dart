import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// App-wide configuration.
///
/// Environment-specific values come from `--dart-define`, never hardcoded:
/// ```
/// flutter run --dart-define=ENV=dev --dart-define=API_BASE_URL=http://localhost:3000/api/v1
/// ```
class Configs {
  const Configs._();

  static const appName = 'Hesperis';

  static const env = String.fromEnvironment('ENV', defaultValue: 'dev');
  static const _apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

  /// The hosted API. For a local backend pass
  /// `--dart-define=API_BASE_URL=http://localhost:3000/api/v1`
  /// (the Android emulator reaches the host machine at 10.0.2.2).
  static const _hostedApi = 'https://api.easiergoods.store/api/v1';
  static String get apiBaseUrl =>
      _apiBaseUrlOverride.isNotEmpty ? _apiBaseUrlOverride : _hostedApi;
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');

  /// Google Sign-In. Empty → the Google button is hidden on that platform.
  /// iOS OAuth client id (iOS needs it to show the Google sheet). Client ids
  /// are public identifiers, not secrets; a dart-define overrides it.
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '884752023506-ujhtehbgfjdt3pfv4cdmgrdnssinlnii.apps.googleusercontent.com',
  );

  /// *Web* OAuth client id. On Android this is the ID token audience and is
  /// required; on iOS it is optional. The server accepts both client ids
  /// (`GOOGLE_CLIENT_IDS`).
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '884752023506-14330tt8o8pf91ig9sagcmvpo8i65l1a.apps.googleusercontent.com',
  );

  /// AdMob rewarded ad units (the real Hesperis units). A dart-define
  /// (`ADMOB_REWARDED_IOS` / `ADMOB_REWARDED_ANDROID`) overrides either.
  /// Simulators get test ads automatically; register real phones as test
  /// devices in AdMob before tapping ads on them.
  static const _testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';
  static const _testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const _hesperisRewardedIos = 'ca-app-pub-4623812609641282/4552680919';
  static const _hesperisRewardedAndroid =
      'ca-app-pub-4623812609641282/1226186136';
  static const admobRewardedIos = String.fromEnvironment(
    'ADMOB_REWARDED_IOS',
    defaultValue: _hesperisRewardedIos,
  );
  static const admobRewardedAndroid = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
    defaultValue: _hesperisRewardedAndroid,
  );

  static String get admobRewardedUnit =>
      defaultTargetPlatform == TargetPlatform.android
      ? admobRewardedAndroid
      : admobRewardedIos;

  /// Google's test units never trigger AdMob's server-side verification
  /// callback, so while this platform uses one the app reports the reward
  /// itself through the DEV-only `POST .../ad-reward`. A real unit → false:
  /// the server callback is the only source of truth. `ADS_TRUST_CLIENT`
  /// overrides.
  static const _adsTrustClientOverride = String.fromEnvironment(
    'ADS_TRUST_CLIENT',
  );
  static bool get adsTrustClient => _adsTrustClientOverride.isNotEmpty
      ? _adsTrustClientOverride == 'true'
      : admobRewardedUnit == _testRewardedIos ||
            admobRewardedUnit == _testRewardedAndroid;

  /// Premium purchases. Off until in-app purchases exist: every Premium
  /// entry point (paywall, PRO badges, "Open with Premium") is hidden and
  /// what Premium would open is free. Rewarded videos still unlock the AI
  /// readings. `--dart-define=PREMIUM=true` turns it back on.
  static const premiumEnabled = bool.fromEnvironment('PREMIUM');

  static bool get isProd => env == 'prod';
  static const enableLogging = kDebugMode;

  /// Figma frame size used by flutter_screenutil. Update once designs exist.
  static const designSize = Size(390, 844);

  static const defaultLanguage = 'az';
  static const langs = ['az', 'en', 'ru', 'tr'];
}
