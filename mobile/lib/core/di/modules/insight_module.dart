import 'package:get_it/get_it.dart';

import '../../../cubits/insight/insight_args.dart';
import '../../../cubits/insight/insight_cubit.dart';
import '../../../cubits/insight/insight_result_cubit.dart';
import '../../../cubits/insight/insight_unlock_cubit.dart';
import '../../../data/contracts/insight/insight_contract.dart';
import '../../../data/data_sources/remote/insight/insight_remote_data_source.dart';
import '../../../data/models/insight/insight_model.dart';
import '../../../data/repositories/insight/insight_repository.dart';

/// AI insight registrations (dream, natal, compatibility, numerology).
/// Uses the shared `RewardedAdDataSource` registered by the tarot module.
void registerInsightModule(GetIt locator) {
  locator
    ..registerLazySingleton(() => InsightRemoteDataSource(locator()))
    ..registerLazySingleton<InsightContract>(
      () =>
          InsightRepository(locator(), locator(), locator(), cache: locator()),
    )
    ..registerFactoryParam<InsightCubit, InsightArgs, void>(
      (args, _) => InsightCubit(locator(), args),
    )
    ..registerFactoryParam<InsightResultCubit, InsightArgs, void>(
      (args, _) => InsightResultCubit(locator(), args),
    )
    ..registerFactoryParam<InsightUnlockCubit, InsightModel, void>(
      (insight, _) => InsightUnlockCubit(locator(), insight),
    );
}
