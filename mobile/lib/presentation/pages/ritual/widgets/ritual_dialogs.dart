import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Dark confirm dialog. Returns true when the user confirms.
Future<bool> showRitualConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      backgroundColor: AppColors.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.line),
      ),
      title: Text(title, style: AppTextStyles.title),
      content: Text(body, style: AppTextStyles.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
          ),
          child: Text(
            context.tr(LocaleKeys.ritualCancel),
            style: const TextStyle(color: AppColors.lavender),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
          ),
          child: Text(
            confirm,
            style: TextStyle(
              color: destructive ? AppColors.error : AppColors.gold,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showRitualSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.surface3,
        behavior: SnackBarBehavior.floating,
      ),
    );
}
