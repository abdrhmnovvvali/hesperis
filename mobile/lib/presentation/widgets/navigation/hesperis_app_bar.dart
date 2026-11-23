import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../buttons/circle_icon_button.dart';

/// Detail-screen top bar: back button, centered title with optional
/// eyebrow, and one optional action (AppBar in the design).
class HesperisAppBar extends StatelessWidget {
  const HesperisAppBar({
    required this.title,
    super.key,
    this.eyebrow,
    this.onBack,
    this.action,
  });

  final String title;
  final String? eyebrow;
  final VoidCallback? onBack;

  /// Usually a [CircleIconButton].
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.appBar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: [
            CircleIconButton(
              icon: AppIcons.back,
              semanticLabel: MaterialLocalizations.of(context)
                  .backButtonTooltip,
              color: AppColors.textPrimary,
              onPressed: onBack ?? () => context.pop(),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (eyebrow != null)
                    Text(
                      eyebrow!.toUpperCase(),
                      style: AppTextStyles.overline.copyWith(
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                      maxLines: 1,
                    ),
                  Text(
                    title,
                    style: AppTextStyles.titleSmall.copyWith(fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            action ?? const SizedBox(width: AppSizes.iconButton),
          ],
        ),
      ),
    );
  }
}
