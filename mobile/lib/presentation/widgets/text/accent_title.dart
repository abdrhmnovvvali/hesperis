import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Renders a localized title where `*word*` becomes gold italic, matching
/// the design's display headings ("Özünü kəşf et, *kainatını* anla").
class AccentTitle extends StatelessWidget {
  const AccentTitle(
    this.text, {
    required this.style,
    super.key,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final parts = text.split('*');
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++)
            TextSpan(
              text: parts[i],
              style: i.isOdd
                  ? style.copyWith(
                      fontStyle: FontStyle.italic,
                      color: AppColors.gold,
                    )
                  : style,
            ),
        ],
      ),
      textAlign: textAlign,
    );
  }
}
