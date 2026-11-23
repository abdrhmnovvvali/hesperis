import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/progress/step_indicator.dart';

/// Back button + 4-step progress used on onboarding data screens.
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    required this.step,
    super.key,
    this.total = 4,
    this.showBack = true,
    this.trailing,
  });

  final int step;
  final int total;
  final bool showBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBack)
          CircleIconButton(
            icon: AppIcons.back,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            color: AppColors.textPrimary,
            onPressed: () => context.pop(),
          )
        else
          const SizedBox(width: AppSizes.iconButton),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: StepIndicator(total: total, current: step),
        ),
        const SizedBox(width: AppSpacing.md),
        trailing ??
            Text(
              '$step/$total',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
              ),
            ),
      ],
    );
  }
}
