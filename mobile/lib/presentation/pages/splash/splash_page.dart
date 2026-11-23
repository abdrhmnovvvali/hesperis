import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/helpers/configs.dart';
import '../../../core/helpers/push_navigation.dart';
import '../../../cubits/app/splash/splash_cubit.dart';
import '../../../router/app_router.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/background/star_background.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) => switch (state) {
        SplashState.onboard => context.go(AppRoutes.onboarding),
        // A tapped push that launched the app opens its screen.
        SplashState.main => context.go(
          PushNavigation.takeLaunchRoute() ?? AppRoutes.today,
        ),
        SplashState.splash => null,
      },
      child: HesperisScaffold(
        glow: StarGlow.center,
        density: 70,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.ritual,
                size: 40,
                color: AppColors.gold,
                filled: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                Configs.appName.toUpperCase(),
                style: AppTextStyles.h2.copyWith(
                  color: AppColors.gold,
                  letterSpacing: 8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
