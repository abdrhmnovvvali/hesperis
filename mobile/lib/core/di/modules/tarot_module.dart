import 'package:get_it/get_it.dart';

import '../../../cubits/tarot/deep/deep_reading_cubit.dart';
import '../../../cubits/tarot/deep/deep_unlock_cubit.dart';
import '../../../cubits/tarot/deep/tarot_reading_cubit.dart';
import '../../../cubits/tarot/home/tarot_home_cubit.dart';
import '../../../cubits/tarot/library/tarot_library_cubit.dart';
import '../../../cubits/tarot/reveal/card_reveal_cubit.dart';
import '../../../cubits/tarot/spread/spread_draw_cubit.dart';
import '../../../cubits/tarot/spread/spread_models.dart';
import '../../../cubits/tarot/spread/spread_result_cubit.dart';
import '../../../cubits/tarot/yes_no/yes_no_cubit.dart';
import '../../../data/contracts/tarot_feature/tarot_feature_contract.dart';
import '../../../data/contracts/tarot_reading/tarot_reading_contract.dart';
import '../../../data/data_sources/local/tarot_feature/tarot_feature_local_data_source.dart';
import '../../../data/data_sources/remote/ads/rewarded_ad_data_source.dart';
import '../../../data/data_sources/remote/tarot_reading/tarot_reading_remote_data_source.dart';
import '../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../../../data/repositories/tarot_feature/tarot_feature_repository.dart';
import '../../../data/repositories/tarot_reading/tarot_reading_repository.dart';

/// Tarot feature registrations (data sources, repositories, cubits).
/// Called from setupLocator after the shared registrations.
void registerTarotModule(GetIt locator) {
  locator
    ..registerLazySingleton(TarotFeatureLocalDataSource.new)
    ..registerLazySingleton<TarotFeatureContract>(
      () => TarotFeatureRepository(locator()),
    )
    ..registerLazySingleton<RewardedAdDataSource>(AdMobRewardedAdDataSource.new)
    ..registerLazySingleton(() => TarotReadingRemoteDataSource(locator()))
    ..registerLazySingleton<TarotReadingContract>(
      () => TarotReadingRepository(locator(), locator(), locator()),
    )
    ..registerFactory(() => TarotHomeCubit(locator(), locator(), locator()))
    ..registerFactory(
      () => CardRevealCubit(locator(), locator(), locator(), locator()),
    )
    ..registerFactoryParam<SpreadDrawCubit, SpreadType, void>(
      (type, _) => SpreadDrawCubit(locator(), locator(), type: type),
    )
    ..registerFactoryParam<SpreadResultCubit, SpreadReading, void>(
      (reading, _) => SpreadResultCubit(locator(), reading),
    )
    ..registerFactoryParam<TarotReadingCubit, SpreadReading, void>(
      (reading, _) => TarotReadingCubit(locator(), reading),
    )
    ..registerFactoryParam<DeepUnlockCubit, TarotReadingModel, void>(
      (reading, _) => DeepUnlockCubit(locator(), reading),
    )
    ..registerFactoryParam<DeepReadingCubit, DeepReadingArgs, void>(
      (args, _) => DeepReadingCubit(locator(), args),
    )
    ..registerFactory(() => YesNoCubit(locator()))
    ..registerFactory(() => TarotLibraryCubit(locator(), locator()))
    ..registerFactory(LibraryFilterCubit.new);
}
