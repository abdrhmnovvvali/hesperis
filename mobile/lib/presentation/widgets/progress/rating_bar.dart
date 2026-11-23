import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';

/// Labeled 0–[max] bar (Sevgi 4/5).
class RatingBar extends StatelessWidget {
  const RatingBar({
    required this.label,
    required this.value,
    super.key,
    this.max = 5,
    this.suffix,
  });

  final String label;
  final num value;
  final num max;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Text(
              suffix ?? '$value/$max',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 5,
            child: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: AppColors.line)),
                FractionallySizedBox(
                  widthFactor: (value / max).clamp(0, 1).toDouble(),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(gradient: AppGradients.goldBar),
                    child: SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
