import 'package:material_ui/material_ui.dart';

/// 8-point spacing scale shared by every screen.
abstract final class AppSpacing {
  static const double x2s = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double x2l = 32;
  static const double x3l = 40;

  /// Horizontal page padding: 22 on phones, tighter on small phones, wider on tablets.
  static double page(double width) {
    if (width < 360) return 16;
    if (width >= 720) return 32;
    return 22;
  }

  /// Vertical gap between major sections.
  static const double sectionGap = 20;

  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
}
