import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Segmented progress bar for multi-step flows.
class StepIndicator extends StatelessWidget {
  const StepIndicator({required this.total, required this.current, super.key});

  final int total;

  /// 1-based number of completed/active steps.
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$current / $total',
    child: Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 3,
              decoration: BoxDecoration(
                color: i < current ? AppColors.gold : AppColors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
