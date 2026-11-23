import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/app/splash/splash_cubit.dart';
import '../../cubits/auth/social_sign_in_cubit.dart';
import '../../cubits/onboarding/onboarding_cubit.dart';
import '../../cubits/onboarding/reveal_chart_cubit.dart';
import '../../cubits/places/place_search_cubit.dart';
import '../../presentation/pages/onboarding/birth/birth_page.dart';
import '../../presentation/pages/onboarding/interests/interests_page.dart';
import '../../presentation/pages/onboarding/notify/notify_page.dart';
import '../../presentation/pages/onboarding/paywall/paywall_page.dart';
import '../../presentation/pages/onboarding/reveal/reveal_page.dart';
import '../../presentation/pages/onboarding/welcome/welcome_page.dart';
import '../../presentation/pages/splash/splash_page.dart';
import '../../presentation/widgets/inputs/place_search_sheet.dart';
import '../di/locator.dart';

/// Builds every page together with the cubits it needs, so the router and
/// pages never create cubits themselves.
class Pager {
  const Pager._();

  static Widget get splash => BlocProvider<SplashCubit>(
    create: (_) => locator<SplashCubit>()..waitSplash(),
    child: const SplashPage(),
  );

  // Onboarding — one OnboardingCubit shared by the whole flow.
  static Widget onboardingShell(Widget child) =>
      BlocProvider<OnboardingCubit>(create: (_) => locator(), child: child);
  static Widget get welcome => BlocProvider<SocialSignInCubit>(
    create: (_) => locator(),
    child: const WelcomePage(),
  );
  static Widget get birth => const BirthPage();
  static Widget get interests => const InterestsPage();
  static Widget get reveal => BlocProvider<RevealChartCubit>(
    create: (context) =>
        locator<RevealChartCubit>()
          ..load(context.read<OnboardingCubit>().state.toProfile()),
    child: const RevealPage(),
  );
  static Widget get paywall => const PaywallPage();
  static Widget get notify => const NotifyPage();

  /// Birth place search sheet (onboarding and Me → birth details).
  static Widget placeSearch(String initial) => BlocProvider<PlaceSearchCubit>(
    create: (_) => locator(),
    child: PlaceSearchSheet(initial: initial),
  );
}
