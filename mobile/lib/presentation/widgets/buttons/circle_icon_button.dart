import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../app_icon.dart';

/// 44px round icon button (back, share, close…).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
    this.color = AppColors.lavender,
    this.size = AppSizes.iconButton,
  });

  final String icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: const Color(0xCC1F1A3A),
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Center(child: AppIcon(icon, size: 20, color: color)),
          ),
        ),
      ),
    );
  }
}
