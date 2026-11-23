import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../cubits/insight/insight_args.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';

/// Opens the generic AI insight screen.
Future<void> openInsight(BuildContext context, InsightArgs args) =>
    context.push(AppRoutes.insight, extra: args);

/// "AI reading of …" entry card (sparkle, title, subtitle, chevron), used
/// on the natal, compatibility and numerology screens.
class InsightEntryCard extends StatelessWidget {
  const InsightEntryCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.lg);
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: AppDecorations.heroCard.copyWith(borderRadius: radius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                      boxShadow: AppShadows.goldGlow,
                      gradient: AppGradients.heroCard,
                    ),
                    child: const AppIcon(
                      AppIcons.sparkle,
                      size: 20,
                      color: AppColors.gold,
                      filled: true,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.titleSmall.copyWith(
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppIcon(
                    AppIcons.chevron,
                    size: 18,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
