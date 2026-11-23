import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/astro/zodiac.dart';
import '../../../core/di/locator.dart';
import '../../../core/helpers/app_global_keys.dart';
import '../../../cubits/cosmos/compatibility/compatibility_cubit.dart';
import '../../../cubits/cosmos/horoscope/cosmos_horoscope_cubit.dart';
import '../../../cubits/cosmos/natal/natal_chart_cubit.dart';
import '../../../cubits/cosmos/numerology/numerology_cubit.dart';
import '../../../cubits/cosmos/selection_cubit.dart';
import '../../../cubits/cosmos/transit/transit_alert_cubit.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/models/content/horoscope_model.dart';
import 'compatibility/compatibility_page.dart';
import 'cosmos_page.dart';
import 'horoscope/horoscope_detail_page.dart';
import 'natal/natal_chart_page.dart';
import 'numerology/numerology_page.dart';
import 'widgets/cosmos_links.dart';

/// Root screen of the Cosmos tab (inside the tab shell, tab bar visible).
Widget cosmosRoot() => MultiBlocProvider(
  providers: [
    BlocProvider<CosmosHoroscopeCubit>(create: (_) => locator()),
    BlocProvider<TransitAlertCubit>(
      create: (_) => locator<TransitAlertCubit>()..load(),
    ),
    BlocProvider(
      create: (_) => SelectionCubit<HoroscopePeriod>(HoroscopePeriod.day),
    ),
  ],
  child: const CosmosPage(),
);

/// Detail routes under /cosmos. Paths are relative to the branch root and
/// use the root navigator so they cover the tab bar. Full paths live in
/// `AppRoutes`; query-param links in `CosmosLinks`.
final List<RouteBase> cosmosRoutes = [
  GoRoute(
    path: 'horoscope',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    builder: (_, state) {
      final period = CosmosLinks.parsePeriod(
        state.uri.queryParameters[CosmosLinks.periodParam],
      );
      return MultiBlocProvider(
        providers: [
          BlocProvider<CosmosHoroscopeCubit>(create: (_) => locator()),
          BlocProvider(
            create: (_) =>
                SelectionCubit<HoroscopeCategory>(HoroscopeCategory.general),
          ),
        ],
        child: HoroscopeDetailPage(period: period),
      );
    },
  ),
  GoRoute(
    path: 'natal',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    builder: (_, _) => MultiBlocProvider(
      providers: [
        BlocProvider<NatalChartCubit>(
          create: (_) => locator<NatalChartCubit>()..load(),
        ),
        BlocProvider(create: (_) => SelectionCubit<NatalTab>(NatalTab.planets)),
      ],
      child: const NatalChartPage(),
    ),
  ),
  GoRoute(
    path: 'compatibility',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    builder: (_, _) {
      final ZodiacSign? sign = locator<ProfileContract>().current?.sunSign;
      if (sign == null) return const CompatibilityPage.empty();
      return BlocProvider<CompatibilityCubit>(
        create: (_) => locator(param1: sign),
        child: const CompatibilityPage(),
      );
    },
  ),
  GoRoute(
    path: 'numerology',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    builder: (_, state) => MultiBlocProvider(
      providers: [
        BlocProvider<NumerologyCubit>(create: (_) => locator()),
        BlocProvider(create: (_) => SelectionCubit<int>(444)),
      ],
      child: NumerologyPage(
        scrollToAngels:
            state.uri.queryParameters[CosmosLinks.sectionParam] ==
            CosmosLinks.angelsSection,
      ),
    ),
  ),
];
