import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/helpers/configs.dart';
import '../../../../cubits/auth/social_sign_in_cubit.dart';
import '../../../../data/contracts/auth/auth_contract.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/zodiac_wheel.dart';
import 'widgets/sign_in_sheet.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  Future<void> _signIn(BuildContext context) async {
    final outcome = await showSignInSheet(context);
    if (outcome == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    void snack(String key) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.surface3,
          content: Text(
            context.tr(key),
            style: const TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    switch (outcome) {
      case SignInOutcome.restored:
        snack(LocaleKeys.authRestored);
        context.go(AppRoutes.today);
      case SignInOutcome.newAccount:
        snack(LocaleKeys.authNoProfile);
        context.push(AppRoutes.onboardingBirth);
      case SignInOutcome.cancelled || SignInOutcome.failure:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSignIn = context.read<SocialSignInCubit>().providers.isNotEmpty;
    return HesperisScaffold(
      glow: StarGlow.center,
      density: 70,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const AppIcon(
                          AppIcons.ritual,
                          size: 18,
                          color: AppColors.gold,
                          filled: true,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          Configs.appName.toUpperCase(),
                          style: AppTextStyles.h3.copyWith(
                            color: AppColors.gold,
                            letterSpacing: 6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const ZodiacWheel(),
                    const SizedBox(height: AppSpacing.lg),
                    AccentTitle(
                      context.tr(LocaleKeys.welcomeTitle),
                      style: AppTextStyles.display.copyWith(height: 1.05),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Text(
                        context.tr(LocaleKeys.welcomeSubtitle),
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: AppSpacing.xl),
                    HesperisButton(
                      label: context.tr(LocaleKeys.welcomeCta),
                      trailingIcon: AppIcons.arrowRight,
                      onPressed: () => context.push(AppRoutes.onboardingBirth),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (canSignIn)
                      TextButton(
                        onPressed: () => _signIn(context),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text.rich(
                          TextSpan(
                            text:
                                '${context.tr(LocaleKeys.welcomeHaveAccount)} ',
                            style: const TextStyle(
                              color: AppColors.lavender,
                              fontSize: 14,
                            ),
                            children: [
                              TextSpan(
                                text: context.tr(LocaleKeys.welcomeSignIn),
                                style: const TextStyle(color: AppColors.gold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      context.tr(LocaleKeys.disclaimer),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
