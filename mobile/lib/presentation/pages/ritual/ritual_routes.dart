import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/controllers/settings_controller.dart';
import '../../../core/di/locator.dart';
import '../../../core/helpers/app_global_keys.dart';
import '../../../cubits/ritual/affirmations/affirmations_cubit.dart';
import '../../../cubits/ritual/full_moon/full_moon_cubit.dart';
import '../../../cubits/ritual/manifest/manifest_cubit.dart';
import '../../../cubits/ritual/moon_calendar/moon_calendar_cubit.dart';
import '../../../cubits/ritual/ritual_home/ritual_home_cubit.dart';
import '../../../cubits/ritual/vision_board/vision_board_cubit.dart';
import '../../../data/models/local/ritual/manifest_state_model.dart';
import 'affirmations/affirmations_page.dart';
import 'full_moon/full_moon_page.dart';
import 'manifest/manifest_page.dart';
import 'moon_calendar/moon_calendar_page.dart';
import 'ritual_page.dart';
import 'vision_board/vision_board_page.dart';

/// Root screen of the Ritual tab (inside the tab shell, tab bar visible).
Widget ritualRoot() => BlocProvider<RitualHomeCubit>(
  create: (_) => locator<RitualHomeCubit>()..load(),
  child: const RitualPage(),
);

GoRoute _detail(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(
      path: path,
      parentNavigatorKey: AppGlobalKeys().navigatorKey,
      builder: (_, state) => build(state),
    );

/// Detail routes under /ritual. Paths are relative to the branch root and
/// use the root navigator so they cover the tab bar. Full paths live in
/// `AppRoutes`.
final List<RouteBase> ritualRoutes = [
  _detail(
    'moon-calendar',
    (_) => BlocProvider<MoonCalendarCubit>(
      create: (_) => locator<MoonCalendarCubit>()..load(),
      child: const MoonCalendarPage(),
    ),
  ),
  // `?method=369|555&intention=<prefill>`
  _detail('manifest', (state) {
    final query = state.uri.queryParameters;
    return BlocProvider<ManifestCubit>(
      create: (_) => ManifestCubit(
        ManifestMethod.fromId(query['method']),
        locator(),
        locator(),
        locator(),
      )..load(),
      child: ManifestPage(prefill: query['intention']),
    );
  }),
  _detail(
    'affirmations',
    (_) => BlocProvider<AffirmationsCubit>(
      create: (_) =>
          AffirmationsCubit(locator(), SettingsController.language)
            ..loadFavorites(),
      child: const AffirmationsPage(),
    ),
  ),
  _detail(
    'vision-board',
    (_) => BlocProvider<VisionBoardCubit>(
      create: (_) => locator<VisionBoardCubit>()..load(),
      child: const VisionBoardPage(),
    ),
  ),
  _detail(
    'full-moon',
    (_) => BlocProvider<FullMoonCubit>(
      create: (_) => locator(),
      child: const FullMoonPage(),
    ),
  ),
];
