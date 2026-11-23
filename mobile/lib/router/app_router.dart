import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/helpers/app_global_keys.dart';
import '../core/helpers/pager.dart';
import '../cubits/insight/insight_args.dart';
import '../presentation/pages/cosmos/cosmos_routes.dart';
import '../presentation/pages/insight/insight_pager.dart';
import '../presentation/pages/main_shell/main_shell_page.dart';
import '../presentation/pages/me/me_routes.dart';
import '../presentation/pages/onboarding/paywall/paywall_page.dart';
import '../presentation/pages/ritual/ritual_routes.dart';
import '../presentation/pages/tarot/tarot_routes.dart';
import '../presentation/pages/today/today_routes.dart';

class AppRoutes {
  const AppRoutes._();

  static const splash = '/';

  // Onboarding
  static const onboarding = '/onboarding';
  static const onboardingBirth = '/onboarding/birth';
  static const onboardingInterests = '/onboarding/interests';
  static const onboardingReveal = '/onboarding/reveal';
  static const onboardingPaywall = '/onboarding/paywall';
  static const onboardingNotify = '/onboarding/notify';

  /// Paywall opened from anywhere in the app (pops when done).
  static const premium = '/premium';

  /// Generic AI insight screen; its `InsightArgs` travel in `extra`.
  static const insight = '/insight';

  // ── Today ──────────────────────────────────────────────────────────────
  static const today = '/today';
  static const todayMood = '/today/mood';
  static const todayEvening = '/today/evening';
  static const todayAchievements = '/today/achievements';

  // ── Cosmos ─────────────────────────────────────────────────────────────
  static const cosmos = '/cosmos';
  static const cosmosHoroscope = '/cosmos/horoscope';
  static const cosmosNatal = '/cosmos/natal';
  static const cosmosCompatibility = '/cosmos/compatibility';
  static const cosmosNumerology = '/cosmos/numerology';

  // ── Tarot ──────────────────────────────────────────────────────────────
  static const tarot = '/tarot';
  static const tarotDaily = '/tarot/daily';
  static const tarotSpread = '/tarot/spread';
  static const tarotSpreadResult = '/tarot/spread/result';

  /// Deep (AI) reading; needs `extra: DeepReadingArgs`.
  static const tarotSpreadDeep = '/tarot/spread/deep';
  static const tarotYesNo = '/tarot/yes-no';
  static const tarotLibrary = '/tarot/library';

  /// `/tarot/card/major_17`
  static String tarotCard(String id) => '/tarot/card/$id';

  // ── Ritual ─────────────────────────────────────────────────────────────
  static const ritual = '/ritual';
  static const ritualMoonCalendar = '/ritual/moon-calendar';

  /// `?method=369` (default) or `?method=555`.
  static const ritualManifest = '/ritual/manifest';
  static const ritualAffirmations = '/ritual/affirmations';
  static const ritualVisionBoard = '/ritual/vision-board';
  static const ritualFullMoon = '/ritual/full-moon';

  // ── Me ─────────────────────────────────────────────────────────────────
  static const me = '/me';

  /// New entry: `?type=dream` (JournalType name). Edit: `/me/journal/<id>`.
  static const meJournalNew = '/me/journal/new';
  static String meJournalEntry(String id) => '/me/journal/$id';
  static const meShadow = '/me/shadow';
  static const meTest = '/me/test';
  static const meSettings = '/me/settings';
}

final GoRouter appRouter = GoRouter(
  navigatorKey: AppGlobalKeys().navigatorKey,
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(path: AppRoutes.splash, builder: (_, _) => Pager.splash),
    ShellRoute(
      builder: (_, _, child) => Pager.onboardingShell(child),
      routes: [
        _fade(AppRoutes.onboarding, () => Pager.welcome),
        _fade(AppRoutes.onboardingBirth, () => Pager.birth),
        _fade(AppRoutes.onboardingInterests, () => Pager.interests),
        _fade(AppRoutes.onboardingReveal, () => Pager.reveal),
        _fade(AppRoutes.onboardingPaywall, () => Pager.paywall),
        _fade(AppRoutes.onboardingNotify, () => Pager.notify),
      ],
    ),
    StatefulShellRoute.indexedStack(
      pageBuilder: (_, state, shell) =>
          _fadePage(state, MainShellPage(shell: shell)),
      branches: [
        _branch(AppRoutes.today, todayRoot, todayRoutes),
        _branch(AppRoutes.cosmos, cosmosRoot, cosmosRoutes),
        _branch(AppRoutes.tarot, tarotRoot, tarotRoutes),
        _branch(AppRoutes.ritual, ritualRoot, ritualRoutes),
        _branch(AppRoutes.me, meRoot, meRoutes),
      ],
    ),
    GoRoute(
      path: AppRoutes.insight,
      // The request only travels in `extra`; without it there is nothing
      // to show.
      redirect: (_, state) =>
          state.extra is InsightArgs ? null : AppRoutes.today,
      pageBuilder: (_, state) =>
          _fadePage(state, InsightPager.insight(state.extra! as InsightArgs)),
    ),
    GoRoute(
      path: AppRoutes.premium,
      pageBuilder: (_, state) => CustomTransitionPage(
        key: state.pageKey,
        fullscreenDialog: true,
        child: const PaywallPage(standalone: true),
        transitionsBuilder: (_, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      ),
    ),
  ],
);

/// Design motion: 300 ms fade + 12 px rise, easeOutCubic.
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

GoRoute _fade(String path, Widget Function() page) =>
    GoRoute(path: path, pageBuilder: (_, state) => _fadePage(state, page()));

StatefulShellBranch _branch(
  String path,
  Widget Function() root,
  List<RouteBase> children,
) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => root(), routes: children)],
);
