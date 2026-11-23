import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../app_icon.dart';

/// Loading placeholder for a text card.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, double h) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: h,
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(h / 2),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          bar(0.4, 12),
          for (var i = 0; i < lines; i++) bar(0.92 - i * 0.14, 16),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({required this.title, required this.message, super.key});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        const AppIcon(
          AppIcons.ritual,
          size: 48,
          color: AppColors.gold,
          strokeWidth: 1.2,
        ),
        Text(
          title,
          style: AppTextStyles.titleSmall,
          textAlign: TextAlign.center,
        ),
        Text(
          message,
          style: AppTextStyles.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.warning.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
    ),
    child: Row(
      spacing: 10,
      children: [
        const AppIcon(AppIcons.wifiOff, size: 18, color: AppColors.warning),
        Expanded(
          child: Text(
            context.tr(LocaleKeys.errorNetwork),
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ),
      ],
    ),
  );
}

class ErrorView extends StatelessWidget {
  const ErrorView({required this.onRetry, super.key, this.message});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          message ?? context.tr(LocaleKeys.errorGeneric),
          style: AppTextStyles.bodySmall,
        ),
      ),
      TextButton(
        onPressed: onRetry,
        child: Text(
          context.tr(LocaleKeys.retry),
          style: const TextStyle(color: AppColors.gold),
        ),
      ),
    ],
  );
}
