import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../app_icon.dart';

enum HesperisButtonVariant { primary, secondary, tonal, ghost }

/// The app's button (HesperisButton in the design system).
class HesperisButton extends StatelessWidget {
  const HesperisButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = HesperisButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  });

  const HesperisButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  }) : variant = HesperisButtonVariant.secondary;

  const HesperisButton.tonal({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  }) : variant = HesperisButtonVariant.tonal;

  const HesperisButton.ghost({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  }) : variant = HesperisButtonVariant.ghost;

  final String label;
  final VoidCallback? onPressed;
  final HesperisButtonVariant variant;
  final String? icon;
  final String? trailingIcon;
  final bool loading;
  final bool expand;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    final isPrimary = variant == HesperisButtonVariant.primary;
    final height = isPrimary
        ? AppSizes.buttonPrimary
        : AppSizes.buttonSecondary;

    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      HesperisButtonVariant.primary =>
        _enabled
            ? (AppColors.gold, AppColors.bgBase, BorderSide.none)
            : (AppColors.line, AppColors.textTertiary, BorderSide.none),
      HesperisButtonVariant.secondary => (
        AppColors.transparent,
        AppColors.gold,
        const BorderSide(color: AppColors.gold),
      ),
      HesperisButtonVariant.tonal => (
        const Color(0xE616122B),
        AppColors.lavender,
        const BorderSide(color: AppColors.line),
      ),
      HesperisButtonVariant.ghost => (
        AppColors.transparent,
        AppColors.lavender,
        BorderSide.none,
      ),
    };

    final textStyle =
        (isPrimary
                ? AppTextStyles.button
                : AppTextStyles.button.copyWith(fontSize: 15))
            .copyWith(color: fg);

    final child = loading
        ? _LoadingDots(color: fg)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon!, size: 18, color: fg, filled: true),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  style: textStyle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: AppSpacing.xs),
                AppIcon(trailingIcon!, size: 18, color: fg, strokeWidth: 2),
              ],
            ],
          );

    return Semantics(
      button: true,
      enabled: _enabled,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: expand ? double.infinity : null,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: isPrimary && _enabled ? AppShadows.primaryButton : null,
        ),
        child: Material(
          color: bg,
          shape: StadiumBorder(side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _enabled ? onPressed : null,
            splashColor: AppColors.goldDeep.withValues(alpha: 0.4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Center(widthFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final opacity in [0.9, 0.6, 0.3])
        Container(
          width: 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: opacity),
          ),
        ),
    ],
  );
}
