import 'package:get_it/get_it.dart';

import '../../../cubits/places/place_search_cubit.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/contracts/places/places_contract.dart';
import '../../../data/data_sources/local/ai_cache/ai_cache_data_source.dart';
import '../../../data/data_sources/local/astro/astro_cache_data_source.dart';
import '../../../data/data_sources/remote/astro/astro_remote_data_source.dart';
import '../../../data/data_sources/remote/places/places_remote_data_source.dart';
import '../../../data/repositories/astro/astro_repository.dart';
import '../../../data/repositories/places/places_repository.dart';
import '../../controllers/settings_controller.dart';

/// Shared astro registrations: server ephemeris (natal chart, sky, calendar)
/// and birth place search. Used by onboarding, Cosmos, Ritual and Me, so it
/// is registered before the feature modules.
void registerAstroModule(GetIt locator) {
  locator
    ..registerLazySingleton(() => PlacesRemoteDataSource(locator()))
    ..registerLazySingleton(() => AstroRemoteDataSource(locator()))
    ..registerLazySingleton(AstroCacheDataSource.new)
    ..registerLazySingleton(AiCacheDataSource.new)
    ..registerLazySingleton<PlacesContract>(
      () => PlacesRepository(locator(), locator()),
    )
    ..registerLazySingleton<AstroContract>(
      () => AstroRepository(locator(), locator(), locator()),
    )
    ..registerFactory(
      () => PlaceSearchCubit(locator(), SettingsController.language),
    );
}
