import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_colors.dart';
import 'today_format.dart';

/// Moon-phase glyph for each mood (0 heavy … 4 bright), from the design.
class MoodMoon extends StatelessWidget {
  const MoodMoon({required this.mood, super.key, this.size = 28});

  final int mood;
  final double size;

  static final _looks = <(Color, String)>[
    (AppColors.lineStrong, 'M12 2a10 10 0 0 0 0 20 10 10 0 0 0 0-20z'),
    (AppColors.lavender, 'M12 2a10 10 0 0 0 0 20c4-2.4 5-6 5-10s-1-7.6-5-10z'),
    (AppColors.lavender, 'M12 2a10 10 0 0 0 0 20z'),
    (
      AppColors.gold,
      'M12 2a10 10 0 0 0 0 20c-2.2-2.4-3.4-6-3.4-10S9.8 4.4 12 2z',
    ),
    (AppColors.gold, ''),
  ];

  @override
  Widget build(BuildContext context) {
    final (fill, shadow) = _looks[mood.clamp(0, _looks.length - 1)];
    final shadowPath = shadow.isEmpty
        ? ''
        : '<path d="$shadow" fill="${svgHex(AppColors.surface2)}"/>';
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
      '<circle cx="12" cy="12" r="10" fill="${svgHex(fill)}"/>'
      '$shadowPath</svg>',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}
