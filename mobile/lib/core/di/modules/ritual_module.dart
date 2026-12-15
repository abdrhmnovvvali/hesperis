import 'package:get_it/get_it.dart';

import '../../../cubits/ritual/full_moon/full_moon_cubit.dart';
import '../../../cubits/ritual/moon_calendar/moon_calendar_cubit.dart';
import '../../../cubits/ritual/ritual_home/ritual_home_cubit.dart';
import '../../../cubits/ritual/vision_board/vision_board_cubit.dart';
import '../../../data/contracts/ritual/affirmation_contract.dart';
import '../../../data/contracts/ritual/manifest_contract.dart';
import '../../../data/contracts/ritual/vision_board_contract.dart';
import '../../../data/data_sources/local/ritual/affirmation_favorites_data_source.dart';
import '../../../data/data_sources/local/ritual/manifest_local_data_source.dart';
import '../../../data/data_sources/local/ritual/vision_board_local_data_source.dart';
import '../../../data/data_sources/local/ritual/vision_photo_store.dart';
import '../../../data/repositories/ritual/affirmation_repository.dart';
import '../../../data/repositories/ritual/manifest_repository.dart';
import '../../../data/repositories/ritual/vision_board_repository.dart';

/// Ritual feature registrations (data sources, repositories, cubits).
/// Called from setupLocator after the shared registrations.
///
/// Cubits that take runtime arguments (ManifestCubit, AffirmationsCubit)
/// are built in `ritual_routes.dart` from the registered contracts.
void registerRitualModule(GetIt locator) {
  // Data sources — feature boxes open lazily on first use.
  locator
    ..registerLazySingleton(ManifestLocalDataSource.new)
    ..registerLazySingleton(VisionBoardLocalDataSource.new)
    ..registerLazySingleton(VisionPhotoStore.new)
    ..registerLazySingleton(AffirmationFavoritesDataSource.new);

  // Repositories.
  locator
    ..registerLazySingleton<ManifestContract>(
      () => ManifestRepository(locator()),
    )
    ..registerLazySingleton<VisionBoardContract>(
      () => VisionBoardRepository(locator(), locator()),
    )
    ..registerLazySingleton<AffirmationContract>(
      () => AffirmationRepository(locator()),
    );

  // Cubits.
  locator
    ..registerFactory(
      () => RitualHomeCubit(locator(), locator(), locator(), locator()),
    )
    ..registerFactory(() => MoonCalendarCubit(locator()))
    ..registerFactory(
      () => VisionBoardCubit(locator(), profile: locator(), astro: locator()),
    )
    ..registerFactory(() => FullMoonCubit(locator()));
}
