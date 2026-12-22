import 'package:material_ui/material_ui.dart';

/// Brand palette of the application. Every screen pulls colours from here.
abstract final class AppColors {
  static const Color white = Color(0xFFFFFFFF);
  static const Color paper = Color(0xFFF7F9FF);
  static const Color mist = Color(0xFFEEF4FF);

  /// Primary text colour (deep navy).
  static const Color ink = Color(0xFF182442);

  /// Secondary text colour (muted slate).
  static const Color slate = Color(0xFF74819B);

  /// Primary accent (elegant sky blue).
  static const Color accent = Color(0xFF3978DB);
  static const Color accentDeep = Color(0xFF2A5DB5);

  /// Soft cyan highlight.
  static const Color accentSoft = Color(0xFFB9DCFF);

  /// Hairline borders.
  static const Color line = Color(0xFFE9EFF9);

  /// Dark ink used for primary buttons.
  static const Color navy = Color(0xFF1A2440);

  static const Color positive = Color(0xFF3EA36A);
  static const Color warning = Color(0xFFE2A03F);
  static const Color danger = Color(0xFFD66A57);
  static const Color sun = Color(0xFFF6B84B);
  static const Color moon = Color(0xFF9DB3EE);
}
