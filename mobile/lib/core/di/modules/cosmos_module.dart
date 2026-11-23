import 'package:get_it/get_it.dart';

import '../../../cubits/cosmos/compatibility/compatibility_cubit.dart';
import '../../../cubits/cosmos/horoscope/cosmos_horoscope_cubit.dart';
import '../../../cubits/cosmos/natal/natal_chart_cubit.dart';
import '../../../cubits/cosmos/numerology/numerology_cubit.dart';
import '../../../cubits/cosmos/transit/transit_alert_cubit.dart';
import '../../../data/contracts/cosmos/cosmos_contract.dart';
import '../../../data/data_sources/local/cosmos/numerology_content_data_source.dart';
import '../../../data/repositories/cosmos/cosmos_repository.dart';
import '../../astro/zodiac.dart';

/// Cosmos feature registrations (data sources, repositories, cubits).
/// Called from setupLocator after the shared registrations.
void registerCosmosModule(GetIt locator) {
  locator
    ..registerLazySingleton(NumerologyContentDataSource.new)
    ..registerLazySingleton<CosmosContract>(() => CosmosRepository(locator()))
    ..registerFactory(() => CosmosHoroscopeCubit(locator(), locator()))
    ..registerFactory(() => NatalChartCubit(locator(), locator()))
    ..registerFactory(() => TransitAlertCubit(locator()))
    ..registerFactory(() => NumerologyCubit(locator(), locator()))
    ..registerFactoryParam<CompatibilityCubit, ZodiacSign, void>(
      (sign, _) => CompatibilityCubit(sign),
    );
}
