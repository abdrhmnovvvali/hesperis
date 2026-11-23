import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

class AppGradients {
  const AppGradients._();

  /// Hero / featured cards.
  static const heroCard = LinearGradient(
    begin: Alignment(-0.3, -1),
    end: Alignment(0.3, 1),
    colors: [Color(0xFF241C47), AppColors.surface2],
    stops: [0, 0.65],
  );

  /// Tarot card faces and backs.
  static const tarotCard = LinearGradient(
    begin: Alignment(-0.2, -1),
    end: Alignment(0.2, 1),
    colors: [Color(0xFF2A2150), AppColors.surface1],
  );

  static const goldBar = LinearGradient(
    colors: [AppColors.goldDeep, AppColors.gold],
  );

  static const premium = LinearGradient(
    colors: [AppColors.gold, AppColors.goldSoft],
  );

  static const moon = RadialGradient(
    center: Alignment(-0.2, -0.3),
    radius: 0.7,
    colors: [AppColors.goldLight, AppColors.gold, AppColors.goldDeep],
    stops: [0, 0.7, 1],
  );
}

class AppShadows {
  const AppShadows._();

  static const goldGlow = [BoxShadow(color: Color(0x2EE6C98A), blurRadius: 32)];

  static const primaryButton = [
    BoxShadow(color: Color(0x47E6C98A), blurRadius: 30, offset: Offset(0, 10)),
  ];

  static const card = [
    BoxShadow(color: Color(0x99000000), blurRadius: 40, offset: Offset(0, 12)),
  ];
}

class AppDecorations {
  const AppDecorations._();

  static BoxDecoration card({bool selected = false}) => BoxDecoration(
    color: selected ? AppColors.surface3 : AppColors.surface1,
    borderRadius: BorderRadius.circular(AppRadii.lg),
    border: Border.all(
      color: selected ? AppColors.gold : AppColors.lineSubtle,
      width: selected ? 1.5 : 1,
    ),
    boxShadow: selected ? AppShadows.goldGlow : null,
  );

  static final heroCard = BoxDecoration(
    gradient: AppGradients.heroCard,
    borderRadius: BorderRadius.circular(AppRadii.xl),
    border: Border.all(color: const Color(0xFF2E2650)),
  );
}
