import 'package:get_it/get_it.dart';

import '../../../cubits/today/achievements/achievements_cubit.dart';
import '../../../cubits/today/evening/evening_cubit.dart';
import '../../../cubits/today/mood/mood_cubit.dart';
import '../../../cubits/today/today/today_cubit.dart';
import '../../controllers/settings_controller.dart';

/// Today feature registrations (data sources, repositories, cubits).
/// Called from setupLocator after the shared registrations.
void registerTodayModule(GetIt locator) {
  locator
    ..registerFactory(
      () => TodayCubit(
        locator(),
        locator(),
        locator(),
        () => SettingsController.language,
      ),
    )
    ..registerFactory(() => MoodCubit(locator()))
    ..registerFactory(() => EveningCubit(locator(), locator()))
    ..registerFactory(() => AchievementsCubit(locator(), locator()));
}
