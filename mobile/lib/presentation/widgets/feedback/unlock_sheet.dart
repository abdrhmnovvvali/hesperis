import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../app_icon.dart';
import '../buttons/hesperis_button.dart';
import '../../../core/helpers/premium_access.dart';

/// Opens a "watch videos or go Premium" sheet with the shared look.
Future<T?> showUnlockModal<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface1,
      barrierColor: AppColors.bgDeep.withValues(alpha: 0.7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
        side: BorderSide(color: AppColors.line),
      ),
      showDragHandle: true,
      builder: builder,
    );

/// Content of an unlock sheet: lock emblem, title, body, video progress,
/// "watch video" and "Premium" buttons and a footnote. Pure UI: the caller's
/// cubit supplies the state and callbacks.
class UnlockSheetBody extends StatelessWidget {
  const UnlockSheetBody({
    required this.title,
    required this.body,
    required this.note,
    required this.watchLabel,
    required this.premiumLabel,
    required this.progressLabel,
    required this.watched,
    required this.total,
    required this.watching,
    required this.unlocked,
    required this.onWatch,
    required this.onPremium,
    this.error,
    super.key,
  });

  final String title;
  final String body;
  final String note;
  final String watchLabel;
  final String premiumLabel;

  /// Screen-reader text of the progress dots ("1 of 3 videos watched").
  final String progressLabel;
  final int watched;
  final int total;
  final bool watching;
  final bool unlocked;
  final VoidCallback onWatch;
  final VoidCallback onPremium;

  /// Already localized error line, if any.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const UnlockEmblem(),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.h2,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          UnlockProgressDots(
            watched: watched,
            total: total,
            semanticLabel: progressLabel,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          HesperisButton(
            label: watchLabel,
            loading: watching,
            onPressed: unlocked ? null : onWatch,
          ),
          if (PremiumAccess.purchasable) ...[
            const SizedBox(height: AppSpacing.sm),
            HesperisButton.secondary(
              label: premiumLabel,
              icon: AppIcons.sparkle,
              onPressed: watching ? null : onPremium,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            note,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textTertiary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// 0/3 … 3/3 videos as gold dots.
class UnlockProgressDots extends StatelessWidget {
  const UnlockProgressDots({
    required this.watched,
    required this.total,
    required this.semanticLabel,
    super.key,
  });

  final int watched;
  final int total;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < watched ? AppColors.gold : AppColors.transparent,
                border: Border.all(
                  color: i < watched ? AppColors.gold : AppColors.line,
                  width: 1.5,
                ),
                boxShadow: i < watched ? AppShadows.goldGlow : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// Lock in a softly glowing disc (same mark style as the sign-in sheet).
class UnlockEmblem extends StatelessWidget {
  const UnlockEmblem({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.heroCard,
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.goldGlow,
      ),
      child: const Center(
        child: AppIcon(AppIcons.lock, size: 26, color: AppColors.gold),
      ),
    );
  }
}
