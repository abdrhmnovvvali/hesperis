import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Single- or multi-line input styled like the design's inline fields
/// (no floating label; the visible label sits above or beside it).
class TodayInput extends StatelessWidget {
  const TodayInput({
    required this.controller,
    required this.semanticLabel,
    required this.onChanged,
    super.key,
    this.hint,
    this.fill = AppColors.surface2,
    this.radius = 14,
    this.height = 48,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.done,
  });

  final TextEditingController controller;
  final String semanticLabel;
  final ValueChanged<String> onChanged;
  final String? hint;
  final Color fill;
  final double radius;
  final double height;
  final int maxLines;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: c, width: w),
    );
    final multi = maxLines > 1;
    return Semantics(
      label: semanticLabel,
      textField: true,
      child: SizedBox(
        height: multi ? null : height,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          maxLines: maxLines,
          minLines: multi ? 2 : 1,
          textInputAction: multi ? TextInputAction.newline : textInputAction,
          textCapitalization: TextCapitalization.sentences,
          style: AppTextStyles.body.copyWith(
            fontSize: 15,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
          cursorColor: AppColors.gold,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.body.copyWith(
              fontSize: 15,
              color: AppColors.textTertiary,
            ),
            filled: true,
            fillColor: fill,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: multi ? 14 : AppSpacing.md,
              vertical: multi ? AppSpacing.sm : (height - 21) / 2,
            ),
            enabledBorder: border(AppColors.line),
            focusedBorder: border(AppColors.gold, 1.5),
          ),
        ),
      ),
    );
  }
}
