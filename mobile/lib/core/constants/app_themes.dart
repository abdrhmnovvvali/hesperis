import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// Hesperis is dark-only.
class AppThemes {
  const AppThemes._();

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bgBase,
    fontFamily: GoogleFonts.inter().fontFamily,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.bgBase,
      secondary: AppColors.lavender,
      onSecondary: AppColors.bgBase,
      surface: AppColors.surface2,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
    ),
    dividerColor: AppColors.line,
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.gold,
      selectionColor: Color(0x55E6C98A),
      selectionHandleColor: AppColors.gold,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surface3,
      contentTextStyle: AppTextStyles.bodySmall.copyWith(
        color: AppColors.textPrimary,
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
