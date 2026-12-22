import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme_engine/atmosphere.dart';

/// Keeps status bar and navigation bar icons readable over the active scene.
SystemUiOverlayStyle systemOverlayFor(Atmosphere atmosphere) {
  final base = atmosphere.isDark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;
  return base.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: atmosphere.isDark
        ? Brightness.light
        : Brightness.dark,
    systemNavigationBarContrastEnforced: false,
    statusBarBrightness: atmosphere.isDark ? Brightness.dark : Brightness.light,
  );
}

/// System overlay for paper (white) screens.
SystemUiOverlayStyle get paperOverlay => SystemUiOverlayStyle.dark.copyWith(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);
