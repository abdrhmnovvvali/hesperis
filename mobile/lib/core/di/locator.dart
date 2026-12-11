import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';

import '../../cubits/app/connectivity/connectivity_cubit.dart';
import '../../cubits/app/language/language_cubit.dart';
import '../../cubits/app/splash/splash_cubit.dart';
import '../../cubits/onboarding/onboarding_cubit.dart';
import '../../cubits/onboarding/reveal_chart_cubit.dart';
import '../../cubits/auth/social_sign_in_cubit.dart';
import '../../data/contracts/account/account_contract.dart';
import '../../data/contracts/auth/auth_contract.dart';
import '../../data/contracts/session/session_contract.dart';
import '../../data/data_sources/remote/account/account_remote_data_source.dart';
import '../../data/data_sources/remote/account/identities_remote_data_source.dart';
import '../../data/data_sources/remote/auth/auth_remote_data_source.dart';
import '../../data/data_sources/remote/auth/social_auth_data_source.dart';
import '../../data/data_sources/remote/horoscope/horoscope_remote_data_source.dart';
import '../../data/repositories/account/account_repository.dart';
import '../../data/repositories/auth/auth_repository.dart';
import '../../data/repositories/session/session_repository.dart';
import '../../data/contracts/horoscope/horoscope_contract.dart';
import '../../data/contracts/journal/journal_contract.dart';
import '../../data/contracts/profile/profile_contract.dart';
import '../../data/contracts/progress/progress_contract.dart';
import '../../data/contracts/tarot/tarot_contract.dart';
import '../../data/data_sources/local/horoscope/sample_horoscope_data_source.dart';
import '../../data/data_sources/local/journal/journal_local_data_source.dart';
import '../../data/data_sources/local/profile/profile_local_data_source.dart';
import '../../data/data_sources/local/progress/progress_local_data_source.dart';
import '../../data/data_sources/local/tarot/tarot_content_data_source.dart';
import '../../data/models/local/daily_progress_model.dart';
import '../../data/models/local/journal_entry_model.dart';
import '../../data/models/local/settings_local_model.dart';
import '../../data/models/local/user_profile_local_model.dart';
import '../../data/repositories/horoscope/horoscope_repository.dart';
import '../../data/repositories/journal/journal_repository.dart';
import '../../data/repositories/profile/profile_repository.dart';
import '../../data/repositories/progress/progress_repository.dart';
import '../../data/repositories/tarot/tarot_repository.dart';
import '../base/hive/base_hive.dart';
import '../base/hive/keyed_hive.dart';
import '../constants/hive_keys.dart';
import '../network/dio/dio_client.dart';
import '../services/encryption_key_service.dart';
import '../services/internet_checker_service.dart';
import '../services/token_storage_service.dart';
import 'modules/astro_module.dart';
import 'modules/cosmos_module.dart';
import 'modules/insight_module.dart';
import 'modules/me_module.dart';
import 'modules/notifications_module.dart';
import 'modules/ritual_module.dart';
import 'modules/tarot_module.dart';
import 'modules/today_module.dart';

final locator = GetIt.instance;

/// Registration order: local storage → services → network →
/// data sources → repositories (as contracts) → cubits → feature modules.
Future<void> setupLocator() async {
  // ── Local storage ──────────────────────────────────────────────────────
  final settingsBox = await Hive.openBox<String>(HiveKeys.settingsBox);
  locator.registerSingleton(
    BaseHive<SettingsLocalModel>(settingsBox, SettingsLocalModel.fromJson),
  );
  locator.registerSingleton(
    BaseHive<UserProfileLocalModel>(
      await Hive.openBox<String>(HiveKeys.profileBox),
      UserProfileLocalModel.fromJson,
    ),
  );
  locator.registerSingleton(
    KeyedHive<DailyProgressModel>(
      await Hive.openBox<String>(HiveKeys.progressBox),
      DailyProgressModel.fromJson,
    ),
  );

  final tokenStorage = TokenStorageService();
  if (settingsBox.containsKey(HiveKeys.installMarker)) {
    await tokenStorage.load();
  } else {
    await tokenStorage.clear();
    await settingsBox.put(HiveKeys.installMarker, '1');
  }
  locator.registerSingleton(tokenStorage);

  final keys = EncryptionKeyService();
  locator.registerSingleton(keys);
  locator.registerSingleton(
    KeyedHive<JournalEntryModel>(
      await Hive.openBox<String>(
        HiveKeys.journalBox,
        encryptionCipher: await keys.journalCipher(),
      ),
      JournalEntryModel.fromJson,
    ),
  );

  // ── Services ───────────────────────────────────────────────────────────
  locator.registerLazySingleton(InternetCheckerService.new);

  // ── Network ────────────────────────────────────────────────────────────
  locator.registerLazySingleton<Dio>(DioClient.create);

  // ── Data sources ───────────────────────────────────────────────────────
  locator
    ..registerLazySingleton(() => ProfileLocalDataSource(locator()))
    ..registerLazySingleton(() => ProgressLocalDataSource(locator()))
    ..registerLazySingleton(() => JournalLocalDataSource(locator()))
    ..registerLazySingleton(TarotContentDataSource.new)
    ..registerLazySingleton(SampleHoroscopeDataSource.new)
    ..registerLazySingleton(() => AuthRemoteDataSource(locator()))
    ..registerLazySingleton(() => AccountRemoteDataSource(locator()))
    ..registerLazySingleton(() => IdentitiesRemoteDataSource(locator()))
    ..registerLazySingleton<SocialAuthDataSource>(
      PluginSocialAuthDataSource.new,
    )
    ..registerLazySingleton(() => HoroscopeRemoteDataSource(locator()));

  // ── Repositories (registered by contract) ──────────────────────────────
  locator
    ..registerLazySingleton<SessionContract>(() => SessionRepository(locator()))
    ..registerLazySingleton<AccountContract>(() => AccountRepository(locator()))
    ..registerLazySingleton<AuthContract>(
      () => AuthRepository(
        locator(),
        locator(),
        locator(),
        locator(),
        locator(),
        locator(),
        locator(),
      ),
    )
    ..registerLazySingleton<ProfileContract>(
      () => ProfileRepository(locator(), locator(), locator()),
    )
    ..registerLazySingleton<ProgressContract>(
      () => ProgressRepository(locator()),
    )
    ..registerLazySingleton<JournalContract>(() => JournalRepository(locator()))
    ..registerLazySingleton<TarotContract>(() => TarotRepository(locator()))
    ..registerLazySingleton<HoroscopeContract>(
      () => HoroscopeRepository(locator(), locator(), cache: locator()),
    );

  // ── Cubits ─────────────────────────────────────────────────────────────
  locator
    ..registerFactory(SplashCubit.new)
    ..registerFactory(() => LanguageCubit(locator()))
    ..registerFactory(() => OnboardingCubit(locator(), locator(), locator()))
    ..registerFactory(() => RevealChartCubit(locator()))
    ..registerFactory(() => ConnectivityCubit(locator()))
    ..registerFactory(() => SocialSignInCubit(locator()));

  // ── Feature modules ────────────────────────────────────────────────────
  registerAstroModule(locator);
  registerTodayModule(locator);
  registerCosmosModule(locator);
  registerTarotModule(locator);
  registerInsightModule(locator);
  registerRitualModule(locator);
  registerMeModule(locator);
  registerNotificationsModule(locator);
}
