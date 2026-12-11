import '../../constants/hive_keys.dart';

import 'package:hive_ce/hive.dart';
import 'package:get_it/get_it.dart';

import '../../../cubits/me/account_links/account_links_cubit.dart';
import '../../../cubits/me/journal_editor/journal_editor_cubit.dart';
import '../../../cubits/me/love_test/love_test_cubit.dart';
import '../../../cubits/me/overview/me_overview_cubit.dart';
import '../../../cubits/me/settings/me_settings_cubit.dart';
import '../../../cubits/me/shadow_work/shadow_work_cubit.dart';
import '../../../data/contracts/account/account_contract.dart';
import '../../../data/contracts/auth/auth_contract.dart';
import '../../../data/contracts/me/me_contract.dart';
import '../../../data/contracts/notifications/notifications_contract.dart';
import '../../../data/data_sources/local/me/me_local_data_source.dart';
import '../../../data/models/local/daily_progress_model.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../../../data/models/local/user_profile_local_model.dart';
import '../../../data/repositories/me/me_repository.dart';
import '../../base/hive/base_hive.dart';
import '../../base/hive/keyed_hive.dart';
import '../../controllers/settings_controller.dart';
import '../../services/token_storage_service.dart';

/// Me feature registrations (data sources, repositories, cubits).
/// Called from setupLocator after the shared registrations.
void registerMeModule(GetIt locator) {
  locator
    ..registerLazySingleton(MeLocalDataSource.new)
    ..registerLazySingleton<MeContract>(
      () => MeRepository(
        locator(),
        // "Hesabı sil" / "Hesabdan çıx": everything this install stores
        // about the user.
        [
          // Before the tokens go: stop pushes to this install.
          () => locator<NotificationsContract>().unregister(),
          for (final box in const [
            HiveKeys.manifestBox,
            HiveKeys.visionBoardBox,
            HiveKeys.favoritesBox,
            HiveKeys.astroBox,
            HiveKeys.aiCacheBox,
          ])
            () => _wipeBox(box),
          () => locator<KeyedHive<JournalEntryModel>>().clear(),
          () => locator<KeyedHive<DailyProgressModel>>().clear(),
          () => locator<BaseHive<UserProfileLocalModel>>().clearData(),
          () => locator<TokenStorageService>().clear(),
          // Best effort: forget the Google account on this device too.
          () => locator<AuthContract>().signOutProviders(),
          () => SettingsController.save(
            SettingsController.settings.copyWith(
              onboardCompleted: false,
              profileSyncPending: false,
              notificationsSyncPending: false,
            ),
          ),
        ],
        () => locator<AccountContract>().deleteRemote(),
        () => locator<AuthContract>().signOutRemote(),
      ),
    )
    ..registerFactory(
      () => MeOverviewCubit(
        locator(),
        locator(),
        locator(),
        locator(),
        locator(),
      ),
    )
    ..registerFactory(JournalFilterCubit.new)
    ..registerFactoryParam<JournalEditorCubit, JournalEditorArgs, void>(
      (args, _) =>
          JournalEditorCubit(locator(), locator(), locator(), args: args),
    )
    ..registerFactory(() => ShadowWorkCubit(locator(), locator()))
    ..registerFactory(() => LoveTestCubit(locator()))
    ..registerFactory(() => MeSettingsCubit(locator(), locator(), locator()))
    ..registerFactory(() => AccountLinksCubit(locator()));
}

/// Clears a feature box whether or not it is currently open.
Future<void> _wipeBox(String name) async {
  if (Hive.isBoxOpen(name)) {
    await Hive.box<String>(name).clear();
  } else {
    await Hive.deleteBoxFromDisk(name);
  }
}
