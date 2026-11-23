import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/onboarding/onboarding_cubit.dart';
import '../../../../data/models/local/user_profile_local_model.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/onboarding_header.dart';

class InterestsPage extends StatelessWidget {
  const InterestsPage({super.key});

  static const _icons = {
    Interest.love: AppIcons.heart,
    Interest.career: 'M4 8h16v11H4zM9 8V5h6v3M4 13h16',
    Interest.money: 'M12 3v18M16 7H10a3 3 0 0 0 0 6h4a3 3 0 0 1 0 6H8',
    Interest.growth: 'M12 21V10M12 10c0-4 3-6 7-6 0 4-3 6-7 6zM12 14c0-3-2.5-5-6-5 0 3 2.5 5 6 5z',
    Interest.spirit: AppIcons.sparkle,
    Interest.calm: 'M3 12c3-3 6-3 9 0s6 3 9 0M3 17c3-3 6-3 9 0s6 3 9 0',
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    return HesperisScaffold(
      density: 40,
      body: BlocBuilder<OnboardingCubit, OnboardingState>(
        builder: (context, state) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                children: [
                  const OnboardingHeader(step: 2),
                  const SizedBox(height: AppSpacing.lg),
                  AccentTitle(
                    context.tr(LocaleKeys.interestsTitle),
                    style: AppTextStyles.h1.copyWith(fontSize: 34, height: 1.1),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.tr(LocaleKeys.interestsSubtitle),
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.7,
                    children: [
                      for (final interest in Interest.values)
                        _InterestTile(
                          label: context.tr('interest_${interest.name}'),
                          icon: _icons[interest]!,
                          selected: state.interests.contains(interest),
                          onTap: () => cubit.toggleInterest(interest),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    '${context.tr(LocaleKeys.relationshipLabel)} (${context.tr(LocaleKeys.optional)})',
                    style: AppTextStyles.label,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final status in RelationshipStatus.values)
                        SelectChip(
                          label: context.tr('rel_${status.name}'),
                          selected: state.relationship == status,
                          height: 40,
                          onTap: () => cubit.setRelationship(status),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: HesperisButton(
                label: context.tr(LocaleKeys.calculateChart),
                icon: AppIcons.sparkle,
                onPressed: state.canContinueInterests
                    ? () => context.push(AppRoutes.onboardingReveal)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InterestTile extends StatelessWidget {
  const _InterestTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(14),
          decoration: AppDecorations.card(selected: selected)
              .copyWith(borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? AppColors.gold : AppColors.surface3,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Center(
                  child: AppIcon(
                    icon,
                    size: 20,
                    color: selected ? AppColors.bgBase : AppColors.lavender,
                  ),
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
