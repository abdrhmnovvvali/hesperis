import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/astro/cosmos/planets.dart';
import '../../../../core/astro/moon_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../cubits/onboarding/onboarding_cubit.dart';
import '../../../../cubits/onboarding/reveal_chart_cubit.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/big_three_chart.dart';
import '../widgets/onboarding_header.dart';

class RevealPage extends StatelessWidget {
  const RevealPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OnboardingCubit>().state;
    final profile = state.toProfile();
    final sun = profile.sunSign;
    // On-device estimate first; the server chart (exact Moon, rising sign)
    // replaces it when it arrives. Offline the estimate simply stays.
    final chart = context.watch<RevealChartCubit>().data;
    final moon =
        chart?.of(Planet.moon).sign ??
        MoonCalculator.sign(profile.birthMoment.toUtc());
    final rising = chart?.ascendant?.sign;

    return HesperisScaffold(
      density: 60,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              children: [
                OnboardingHeader(
                  step: 3,
                  trailing: CircleIconButton(
                    icon: AppIcons.share,
                    semanticLabel: 'Share',
                    onPressed: () {},
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: BigThreeChart(
                    caption:
                        '${state.birthDate.day.toString().padLeft(2, '0')}.'
                        '${state.birthDate.month.toString().padLeft(2, '0')}.${state.birthDate.year}',
                    subCaption: [
                      if (profile.birthPlace != null) profile.birthPlace!,
                      if (profile.knowsBirthTime)
                        '${state.birthHour.toString().padLeft(2, '0')}:${state.birthMinute.toString().padLeft(2, '0')}',
                    ].join(' · '),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  context.tr(LocaleKeys.revealKicker).fill({
                    'name': profile.name,
                  }).toUpperCase(),
                  style: AppTextStyles.overline.copyWith(letterSpacing: 3),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                AccentTitle(
                  context.tr('reveal_title_${sun.element.name}'),
                  style: AppTextStyles.h1.copyWith(fontSize: 30, height: 1.12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                _Big3Row(
                  glyph: sun.glyph,
                  badge: AppColors.gold,
                  role: context.tr(LocaleKeys.roleSun),
                  element: sun.element.label(context),
                  sign: sun.label(context),
                  line: sun.trait(context),
                ),
                const SizedBox(height: AppSpacing.xs),
                _Big3Row(
                  glyph: moon.glyph,
                  badge: AppColors.lavender,
                  role: context.tr(LocaleKeys.roleMoon),
                  element: moon.element.label(context),
                  sign: moon.label(context),
                  line: moon.trait(context),
                ),
                const SizedBox(height: AppSpacing.xs),
                _Big3Row(
                  glyph: rising?.glyph ?? '↑',
                  badge: AppColors.textPrimary,
                  role: context.tr(LocaleKeys.roleRising),
                  element: rising?.element.label(context) ?? '',
                  sign: rising?.label(context) ?? '—',
                  line:
                      rising?.trait(context) ??
                      context.tr(
                        profile.knowsBirthTime
                            ? LocaleKeys.risingPending
                            : LocaleKeys.risingNeedTime,
                      ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: HesperisButton(
              label: context.tr(LocaleKeys.openFullChart),
              onPressed: () => context.push(AppRoutes.onboardingPaywall),
            ),
          ),
        ],
      ),
    );
  }
}

class _Big3Row extends StatelessWidget {
  const _Big3Row({
    required this.glyph,
    required this.badge,
    required this.role,
    required this.element,
    required this.sign,
    required this.line,
  });

  final String glyph;
  final Color badge;
  final String role;
  final String element;
  final String sign;
  final String line;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xE616122B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              glyph,
              style: AppTextStyles.glyph(20, color: AppColors.bgBase),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        role,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      element,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.lavender,
                      ),
                    ),
                  ],
                ),
                Text(
                  sign,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(line, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
