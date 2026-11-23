import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_icons.dart';
import '../app_icon.dart';

/// Small read-only pill: zodiac, moon phase, personal day…
class InfoPill extends StatelessWidget {
  const InfoPill({required this.label, super.key, this.leading, this.onTap});

  final String label;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xD91F1A3A),
      shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 6)],
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.textBody),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gold "PRO" / "Premium" badge.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key, this.label = 'PRO'});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 20,
    padding: const EdgeInsets.symmetric(horizontal: 7),
    decoration: BoxDecoration(
      gradient: AppGradients.premium,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppIcon(
          AppIcons.sparkle,
          size: 10,
          color: AppColors.bgBase,
          filled: true,
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.bgBase,
          ),
        ),
      ],
    ),
  );
}
