import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../inputs/info_pill.dart';

/// Grid tile with a serif mark (Natal xəritə, 444, …).
class ToolTile extends StatelessWidget {
  const ToolTile({
    required this.mark,
    required this.title,
    required this.subtitle,
    super.key,
    this.onTap,
    this.premium = false,
  });

  final String mark;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xEB120F24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.lineSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      mark,
                      style: AppTextStyles.h2.copyWith(
                        color: AppColors.gold,
                        height: 1,
                      ),
                    ),
                  ),
                  if (premium) const PremiumBadge(),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(title, style: AppTextStyles.titleSmall),
              const SizedBox(height: 2),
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
      ),
    );
  }
}
