import 'package:material_ui/material_ui.dart';

/// Corner radii. Cards stay in the 20–26 px range.
abstract final class AppRadius {
  static const double xs = 12;
  static const double sm = 16;
  static const double card = 24;
  static const double lg = 28;
  static const double pill = 999;

  static const BorderRadius cardRadius = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius chipRadius = BorderRadius.all(
    Radius.circular(xs + 2),
  );
  static const BorderRadius pillRadius = BorderRadius.all(
    Radius.circular(pill),
  );
}
