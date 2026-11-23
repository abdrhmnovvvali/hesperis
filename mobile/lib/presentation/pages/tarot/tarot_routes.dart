import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/helpers/app_global_keys.dart';
import '../../../cubits/tarot/deep/deep_reading_cubit.dart';
import '../../../cubits/tarot/spread/spread_models.dart';
import '../../../router/app_router.dart';
import 'tarot_pager.dart';

/// Root screen of the Tarot tab (inside the tab shell, tab bar visible).
Widget tarotRoot() => TarotPager.home;

/// Detail routes under /tarot. Use paths relative to the branch root and
/// `parentNavigatorKey: AppGlobalKeys().navigatorKey` so they cover the
/// tab bar. Full paths live in `AppRoutes`.
final List<RouteBase> tarotRoutes = [
  _route('daily', (_) => TarotPager.daily),
  _route(
    'spread',
    (state) => TarotPager.spread(
      SpreadType.fromQuery(state.uri.queryParameters['type']),
    ),
    routes: [
      GoRoute(
        path: 'result',
        parentNavigatorKey: AppGlobalKeys().navigatorKey,
        // The reading only travels in `extra`; without it start over.
        redirect: (_, state) =>
            state.extra is SpreadReading ? null : AppRoutes.tarotSpread,
        pageBuilder: (_, state) => _page(
          state,
          TarotPager.spreadResult(state.extra! as SpreadReading),
        ),
      ),
      GoRoute(
        path: 'deep',
        parentNavigatorKey: AppGlobalKeys().navigatorKey,
        // Opened from the result screen once the reading is unlocked.
        redirect: (_, state) =>
            state.extra is DeepReadingArgs ? null : AppRoutes.tarotSpread,
        pageBuilder: (_, state) => _page(
          state,
          TarotPager.deepReading(state.extra! as DeepReadingArgs),
        ),
      ),
    ],
  ),
  _route('yes-no', (_) => TarotPager.yesNo),
  _route('library', (_) => TarotPager.library),
  _route('card/:id', (state) => TarotPager.card(state.pathParameters['id']!)),
];

GoRoute _route(
  String path,
  Widget Function(GoRouterState state) page, {
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  parentNavigatorKey: AppGlobalKeys().navigatorKey,
  pageBuilder: (_, state) => _page(state, page(state)),
  routes: routes,
);

/// Design motion: 300 ms fade + slight rise, easeOutCubic.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) =>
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
