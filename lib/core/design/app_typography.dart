import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography scale. Manrope carries the interface, Playfair Display the wordmark.
/// Both fonts are variable fonts, so weights are applied through `wght`.
abstract final class AppTypography {
  static const String sans = 'Manrope';
  static const String serif = 'PlayfairDisplay';

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static TextStyle _sans(
    double size,
    double weight, {
    double? height,
    double? letterSpacing,
    bool tabular = false,
    FontStyle? fontStyle,
  }) {
    return TextStyle(
      fontFamily: sans,
      fontSize: size,
      fontWeight: FontWeight.values[(weight / 100).round() - 1],
      fontVariations: [FontVariation('wght', weight)],
      height: height,
      letterSpacing: letterSpacing,
      leadingDistribution: TextLeadingDistribution.even,
      fontFeatures: tabular ? _tabular : null,
      fontStyle: fontStyle,
    );
  }

  static TextStyle _serif(
    double size,
    double weight, {
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: serif,
      fontSize: size,
      fontWeight: FontWeight.values[(weight / 100).round() - 1],
      fontVariations: [FontVariation('wght', weight)],
      height: height,
      letterSpacing: letterSpacing,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  /// Hero temperature (56–68 px range, responsive).
  static final TextStyle temperature = _sans(
    66,
    400,
    height: 1.0,
    letterSpacing: -2.8,
    tabular: true,
  );
  static final TextStyle temperatureUnit = _sans(
    30,
    500,
    height: 1.0,
    letterSpacing: -0.6,
    tabular: true,
  );

  /// Slightly smaller temperature for sub-screens.
  static final TextStyle temperatureMedium = _sans(
    54,
    400,
    height: 1.0,
    letterSpacing: -2.2,
    tabular: true,
  );
  static final TextStyle temperatureUnitMedium = _sans(
    24,
    500,
    height: 1.0,
    letterSpacing: -0.4,
    tabular: true,
  );

  /// Condition label under the hero temperature.
  static final TextStyle conditionTitle = _sans(
    19,
    600,
    height: 1.2,
    letterSpacing: -0.2,
  );

  static final TextStyle screenTitle = _sans(
    19,
    700,
    height: 1.2,
    letterSpacing: -0.2,
  );
  static final TextStyle sectionTitle = _sans(
    18,
    700,
    height: 1.2,
    letterSpacing: -0.25,
  );

  static final TextStyle cardValue = _sans(
    16,
    700,
    height: 1.25,
    letterSpacing: -0.2,
    tabular: true,
  );
  static final TextStyle cardLabel = _sans(
    13,
    600,
    height: 1.3,
    letterSpacing: -0.05,
  );

  static final TextStyle body = _sans(
    14,
    500,
    height: 1.45,
    letterSpacing: -0.05,
  );
  static final TextStyle bodyStrong = _sans(
    14,
    700,
    height: 1.4,
    letterSpacing: -0.1,
  );
  static final TextStyle detail = _sans(
    13,
    500,
    height: 1.4,
    letterSpacing: -0.05,
  );
  static final TextStyle caption = _sans(
    12,
    500,
    height: 1.35,
    letterSpacing: 0.0,
  );
  static final TextStyle micro = _sans(
    11,
    600,
    height: 1.3,
    letterSpacing: 0.2,
  );

  static final TextStyle label = _sans(
    14,
    600,
    height: 1.3,
    letterSpacing: -0.05,
  );
  static final TextStyle button = _sans(
    14,
    700,
    height: 1.2,
    letterSpacing: 0.1,
  );
  static final TextStyle nav = _sans(12, 600, height: 1.2, letterSpacing: -0.1);

  static final TextStyle brand = _serif(
    44,
    500,
    height: 1.1,
    letterSpacing: -0.6,
  );
  static final TextStyle brandSmall = _serif(
    28,
    500,
    height: 1.15,
    letterSpacing: -0.3,
  );

  static TextTheme get textTheme {
    final base = TextTheme(
      displayLarge: temperature,
      displayMedium: temperatureMedium,
      headlineMedium: sectionTitle,
      titleLarge: screenTitle,
      titleMedium: cardValue,
      titleSmall: cardLabel,
      bodyLarge: body,
      bodyMedium: detail,
      bodySmall: caption,
      labelLarge: button,
      labelMedium: label,
      labelSmall: micro,
    );
    return base.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);
  }
}
