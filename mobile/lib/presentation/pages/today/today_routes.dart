import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/di/locator.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/helpers/app_global_keys.dart';
import '../../../cubits/today/achievements/achievements_cubit.dart';
import '../../../cubits/today/evening/evening_cubit.dart';
import '../../../cubits/today/mood/mood_cubit.dart';
import '../../../cubits/today/today/today_cubit.dart';
import 'achievements/achievements_page.dart';
import 'evening/evening_close_page.dart';
import 'mood/mood_checkin_page.dart';
import 'today_page.dart';

/// Root screen of the Today tab (inside the tab shell, tab bar visible).
Widget todayRoot() => BlocProvider<TodayCubit>(
  create: (_) => locator<TodayCubit>()..load(),
  child: const TodayPage(),
);

/// Detail routes under /today. Use paths relative to the branch root and
/// `parentNavigatorKey: AppGlobalKeys().navigatorKey` so they cover the
/// tab bar. Full paths live in `AppRoutes`.
final List<RouteBase> todayRoutes = [
  GoRoute(
    path: 'mood',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    pageBuilder: (context, state) => CustomTransitionPage<void>(
      key: state.pageKey,
      opaque: false,
      barrierDismissible: true,
      barrierColor: AppColors.bgDeep.withValues(alpha: 0.55),
      barrierLabel: context.tr(LocaleKeys.todayClose),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      transitionsBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      ),
      child: BlocProvider<MoodCubit>(
        create: (_) => locator<MoodCubit>(),
        child: const MoodCheckinPage(),
      ),
    ),
  ),
  GoRoute(
    path: 'evening',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    pageBuilder: (_, state) => _fadePage(
      state,
      BlocProvider<EveningCubit>(
        create: (_) => locator<EveningCubit>(),
        child: const EveningClosePage(),
      ),
    ),
  ),
  GoRoute(
    path: 'achievements',
    parentNavigatorKey: AppGlobalKeys().navigatorKey,
    pageBuilder: (_, state) => _fadePage(
      state,
      BlocProvider<AchievementsCubit>(
        create: (_) => locator<AchievementsCubit>()..load(),
        child: AchievementsPage(
          celebrate: state.uri.queryParameters['celebrate'] == '1',
        ),
      ),
    ),
  ),
];

/// Design motion: 300 ms fade + slight rise, easeOutCubic.
CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
