import 'package:flutter/material.dart';

/// PawMigos brand color tokens.
///
/// Tokens are the only authorized source of color values. Any hex literal
/// used directly in a widget is a design-system violation — use these.
class AppColors {
  AppColors._();

  // Brand
  static const Color brandOrange = Color(0xFFF36C2D);
  static const Color appBg = Color(0xFFF3EFDF);

  // Neutral / text
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color surface = Colors.white;

  // Semantic (expand as needed)
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);
}
