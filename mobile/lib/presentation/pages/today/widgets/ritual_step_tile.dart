import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../widgets/app_icon.dart';

/// One of the 4 daily-ritual rows: check dot, title (struck through when
/// done), subtitle and chevron.
class RitualStepTile extends StatelessWidget {
  const RitualStepTile({
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: done ? '$title, ${context.tr(LocaleKeys.todayStepDone)}' : title,
      hint: subtitle,
      excludeSemantics: true,
      child: Material(
        color: done
            ? AppColors.surface1.withValues(alpha: 0.7)
            : AppColors.surface2.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(color: done ? AppColors.surface3 : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.listRow),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                _Dot(done: done),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: done
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          decoration: done ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.lineStrong,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const AppIcon(
                  AppIcons.chevron,
                  size: 18,
                  color: AppColors.textTertiary,
                  strokeWidth: 1.8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? AppColors.gold : null,
      border: done ? null : Border.all(color: AppColors.lineStrong, width: 1.5),
    ),
    child: done
        ? const Center(
            child: AppIcon(
              AppIcons.check,
              size: 14,
              color: AppColors.bgBase,
              strokeWidth: 3,
            ),
          )
        : null,
  );
}
