import 'package:material_ui/material_ui.dart';

/// Motion tokens: durations and curves used across the app.
abstract final class AppMotion {
  /// Micro interactions (taps, toggles, chip selection).
  static const Duration micro = Duration(milliseconds: 180);
  static const Duration short = Duration(milliseconds: 240);

  /// Screen transitions.
  static const Duration page = Duration(milliseconds: 360);
  static const Duration pageReverse = Duration(milliseconds: 280);

  /// Atmospheric crossfades between weather / time states.
  static const Duration atmosphere = Duration(milliseconds: 1100);

  /// Splash exit.
  static const Duration splashExit = Duration(milliseconds: 620);

  static const Duration stagger = Duration(milliseconds: 55);

  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve emphasized = Cubic(0.16, 1.0, 0.3, 1.0);
  static const Curve gentle = Curves.easeInOutCubic;
  static const Curve exit = Cubic(0.4, 0.0, 1.0, 1.0);
}
