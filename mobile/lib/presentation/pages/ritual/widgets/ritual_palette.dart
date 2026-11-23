import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Ritual-only colours from the Ritual / VisionBoard / Affirmations boards
/// that have no shared token yet. Candidates for `AppGradients`.
class RitualPalette {
  const RitualPalette._();

  /// rgba(18,15,36,0.92) — standard translucent card.
  static const card = Color(0xEB120F24);

  /// rgba(18,15,36,0.7) — written-line rows.
  static const cardSoft = Color(0xB3120F24);

  /// rgba(22,18,43,0.95) — text areas.
  static const input = Color(0xF216122B);

  /// rgba(11,10,26,0.5) — round buttons on the affirmation card.
  static const glassButton = Color(0x800B0A1A);

  /// rgba(11,10,26,0.6) — caption chip on mood tiles.
  static const captionChip = Color(0x990B0A1A);

  static const heroBorder = Color(0xFF2E2650);
  static const stackMid = Color(0xFF1A1533);

  static const affirmationCard = LinearGradient(
    begin: Alignment(-0.35, -1),
    end: Alignment(0.35, 1),
    colors: [Color(0xFF2A2150), AppColors.surface2],
    stops: [0, 0.7],
  );

  static const quoteTile = LinearGradient(
    begin: Alignment(-0.35, -1),
    end: Alignment(0.35, 1),
    colors: [Color(0xFF241C47), AppColors.surface2],
  );

  /// Mood-tile gradients (sea, dusk, sand, rose, forest).
  static const moods = [
    LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0xFF3B4E7A), Color(0xFF1E2A4A), AppColors.surface2],
      stops: [0, 0.55, 1],
    ),
    LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0xFF5A3B6B), Color(0xFF2A1E44), AppColors.surface2],
      stops: [0, 0.6, 1],
    ),
    LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0xFF6B5A3B), Color(0xFF3A2E1E), AppColors.surface2],
      stops: [0, 0.55, 1],
    ),
    LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0xFF7A3B52), Color(0xFF44203A), AppColors.surface2],
      stops: [0, 0.55, 1],
    ),
    LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0xFF2F6359), Color(0xFF1C3A3A), AppColors.surface2],
      stops: [0, 0.55, 1],
    ),
  ];

  static LinearGradient mood(int i) => moods[i % moods.length];
}
