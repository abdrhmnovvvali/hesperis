import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Mood 0 heavy … 4 bright, drawn as a filled moon dot.
class MoodDot extends StatelessWidget {
  const MoodDot({required this.mood, super.key, this.size = 20});

  static const colors = [
    AppColors.lineStrong,
    AppColors.violet,
    AppColors.lavender,
    AppColors.gold,
    AppColors.goldSoft,
  ];

  final int mood;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: colors[mood.clamp(0, 4)],
    ),
  );
}
