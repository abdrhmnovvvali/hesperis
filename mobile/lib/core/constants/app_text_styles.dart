import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Type scale — mirrors AppTextStyles in docs/design/Foundations.dc.html.
/// Serif (Cormorant Garamond) for display and quotes, Inter for UI text.
class AppTextStyles {
  const AppTextStyles._();

  static TextStyle _serif(double size, double height, {FontStyle? style}) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        height: height / size,
        fontWeight: FontWeight.w500,
        fontStyle: style,
        color: AppColors.textPrimary,
      );

  static TextStyle _sans(
    double size,
    double height, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.textPrimary,
    double? letterSpacing,
  }) => GoogleFonts.inter(
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );

  /// Zodiac / planet glyphs. Noto Sans Symbols has text (non-emoji)
  /// versions, so iOS doesn't swap them for purple emoji tiles.
  static TextStyle glyph(double size, {Color color = AppColors.gold}) =>
      GoogleFonts.notoSansSymbols(fontSize: size, color: color, height: 1);

  static final display = _serif(44, 48);
  static final h1 = _serif(32, 38);
  static final h2 = _serif(26, 32);
  static final h3 = _serif(22, 28);
  static final quote = _serif(20, 27, style: FontStyle.italic);

  static final title = _sans(17, 22, weight: FontWeight.w600);
  static final titleSmall = _sans(15, 20, weight: FontWeight.w600);
  static final body = _sans(15, 23, color: AppColors.textBody);
  static final bodySmall = _sans(13, 19, color: AppColors.textSecondary);
  static final caption = _sans(
    12,
    16,
    weight: FontWeight.w500,
    color: AppColors.textSecondary,
  );
  static final overline = _sans(
    11,
    14,
    weight: FontWeight.w600,
    color: AppColors.gold,
    letterSpacing: 2.5,
  );
  static final button = _sans(16, 20, weight: FontWeight.w600);
  static final label = _sans(13, 18, color: AppColors.textSecondary);
}
