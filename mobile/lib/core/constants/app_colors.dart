import 'package:flutter/material.dart';

/// Hesperis palette — mirrors docs/design/Foundations.dc.html.
/// Dark only. Never use raw hex values outside this file.
class AppColors {
  const AppColors._();

  // Surfaces
  static const bgBase = Color(0xFF0B0A1A);
  static const bgDeep = Color(0xFF08070F);
  static const surface1 = Color(0xFF120F24);
  static const surface2 = Color(0xFF16122B);
  static const surface3 = Color(0xFF1F1A3A);
  static const line = Color(0xFF2A2347);
  static const lineSubtle = Color(0xFF221C3D);
  static const lineStrong = Color(0xFF4A4070);

  // Accents
  static const gold = Color(0xFFE6C98A);
  static const goldSoft = Color(0xFFF3DDAE);
  static const goldDeep = Color(0xFFB8995A);
  static const goldLight = Color(0xFFFBEFD2);
  static const lavender = Color(0xFFC9B8F0);
  static const violet = Color(0xFF6B53B8);
  static const violetDeep = Color(0xFF3B2A6B);

  // Text
  static const textPrimary = Color(0xFFF4F0FF);
  static const textBody = Color(0xFFE9E4F7);
  static const textSecondary = Color(0xFFA79FC2);
  static const textTertiary = Color(0xFF8F87AD);

  // Status
  static const success = Color(0xFF8FD9B6);
  static const warning = Color(0xFFF2C46D);
  static const error = Color(0xFFFF8A95);

  static const transparent = Colors.transparent;

  // Third-party sign-in buttons (brand guidelines, not our palette).
  // Apple HIG: white style on dark backgrounds.
  static const appleButton = Color(0xFFFFFFFF);
  static const appleButtonText = Color(0xFF000000);
}
