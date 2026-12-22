import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';

import '../core/design/app_colors.dart';
import '../core/utils/wmo.dart';

/// Complete visual description of a weather scene: sky gradient, light,
/// clouds, particles and the tone needed for readable foreground content.
///
/// The scene is derived from a [WeatherCondition] and a [DayPeriod] by
/// `AtmosphereResolver`. `Atmosphere.lerp` lets scenes crossfade smoothly.
@immutable
class Atmosphere {
  const Atmosphere({
    required this.condition,
    required this.isNight,
    required this.skyColors,
    required this.skyStops,
    required this.horizonGlow,
    required this.celestial,
    required this.celestialGlow,
    required this.cloudLight,
    required this.cloudShade,
    required this.cloudDeep,
    required this.mistColor,
    required this.rainColor,
    required this.snowColor,
    required this.fogColor,
    required this.accent,
    required this.cloudAmount,
    required this.cloudDarkness,
    required this.sunOpacity,
    required this.moonOpacity,
    required this.rayStrength,
    required this.starOpacity,
    required this.rainIntensity,
    required this.snowIntensity,
    required this.fogIntensity,
    required this.mistOpacity,
    required this.lightning,
    required this.celestialAnchor,
  });

  final WeatherCondition condition;
  final bool isNight;

  /// Three gradient colours: zenith → middle → horizon.
  final List<Color> skyColors;
  final List<double> skyStops;

  final Color horizonGlow;
  final Color celestial;
  final Color celestialGlow;

  final Color cloudLight;
  final Color cloudShade;
  final Color cloudDeep;

  final Color mistColor;
  final Color rainColor;
  final Color snowColor;
  final Color fogColor;

  /// Accent tint for the scene (sun core, snow sparkle, rain highlights).
  final Color accent;

  /// 0–1 amount of cloud cover.
  final double cloudAmount;

  /// 0–1 how dark the cloud body is.
  final double cloudDarkness;

  final double sunOpacity;
  final double moonOpacity;
  final double rayStrength;
  final double starOpacity;

  /// 0–1 particle strengths.
  final double rainIntensity;
  final double snowIntensity;
  final double fogIntensity;
  final double mistOpacity;
  final double lightning;

  /// Where the sun / moon sits, in scene-relative alignment (-1..1).
  final Alignment celestialAnchor;

  /// True when the scene is deep enough to need light foreground text.
  bool get isDark => skyColors[1].computeLuminance() < 0.30;

  /// Primary text colour on top of the scene.
  Color get heroForeground => isDark ? AppColors.white : AppColors.ink;

  /// Secondary text colour on top of the scene.
  Color get heroForegroundSoft => isDark
      ? AppColors.white.withValues(alpha: 0.84)
      : AppColors.ink.withValues(alpha: 0.70);

  /// Frosted surface colour for cards placed over the scene.
  Color get surface => isDark
      ? AppColors.white.withValues(alpha: 0.14)
      : AppColors.white.withValues(alpha: 0.80);

  /// Stronger frosted surface (buttons, selected states).
  Color get surfaceStrong => isDark
      ? AppColors.white.withValues(alpha: 0.22)
      : AppColors.white.withValues(alpha: 0.94);

  Color get hairline => isDark
      ? AppColors.white.withValues(alpha: 0.20)
      : AppColors.white.withValues(alpha: 0.90);

  /// Darker line used inside light frosted cards.
  Color get divider => AppColors.ink.withValues(alpha: isDark ? 0.0 : 0.06);

  /// Primary text colour inside cards.
  Color get cardForeground => isDark ? AppColors.white : AppColors.ink;

  /// Secondary text colour inside cards.
  Color get cardForegroundSoft =>
      isDark ? AppColors.white.withValues(alpha: 0.76) : AppColors.slate;

  /// Accent that stays readable on the scene.
  Color get sceneAccent => isDark ? AppColors.accentSoft : AppColors.accent;

  Atmosphere copyWith({
    List<Color>? skyColors,
    Color? horizonGlow,
    Color? cloudLight,
    Color? cloudShade,
    Color? cloudDeep,
    double? cloudAmount,
    double? cloudDarkness,
    double? sunOpacity,
    double? moonOpacity,
    double? rayStrength,
    double? starOpacity,
    double? rainIntensity,
    double? snowIntensity,
    double? fogIntensity,
    double? mistOpacity,
    double? lightning,
  }) {
    final nextSky = skyColors ?? this.skyColors;
    return Atmosphere(
      condition: condition,
      isNight: isNight,
      skyColors: nextSky,
      skyStops: skyStops,
      horizonGlow: horizonGlow ?? this.horizonGlow,
      celestial: celestial,
      celestialGlow: celestialGlow,
      cloudLight: cloudLight ?? this.cloudLight,
      cloudShade: cloudShade ?? this.cloudShade,
      cloudDeep: cloudDeep ?? this.cloudDeep,
      mistColor: mistColor,
      rainColor: rainColor,
      snowColor: snowColor,
      fogColor: fogColor,
      accent: accent,
      cloudAmount: cloudAmount ?? this.cloudAmount,
      cloudDarkness: cloudDarkness ?? this.cloudDarkness,
      sunOpacity: sunOpacity ?? this.sunOpacity,
      moonOpacity: moonOpacity ?? this.moonOpacity,
      rayStrength: rayStrength ?? this.rayStrength,
      starOpacity: starOpacity ?? this.starOpacity,
      rainIntensity: rainIntensity ?? this.rainIntensity,
      snowIntensity: snowIntensity ?? this.snowIntensity,
      fogIntensity: fogIntensity ?? this.fogIntensity,
      mistOpacity: mistOpacity ?? this.mistOpacity,
      lightning: lightning ?? this.lightning,
      celestialAnchor: celestialAnchor,
    );
  }

  static double _mix(double a, double b, double t) => lerpDouble(a, b, t) ?? b;

  /// Interpolates two atmospheres. Particles and light fade continuously.
  static Atmosphere lerp(Atmosphere a, Atmosphere b, double t) {
    final clamped = t.clamp(0.0, 1.0);
    if (clamped <= 0) return a;
    if (clamped >= 1) return b;
    Color mixColor(Color x, Color y) => Color.lerp(x, y, clamped)!;
    final switchAt = clamped < 0.5;
    return Atmosphere(
      condition: switchAt ? a.condition : b.condition,
      isNight: switchAt ? a.isNight : b.isNight,
      skyColors: [
        for (var i = 0; i < 3; i++) mixColor(a.skyColors[i], b.skyColors[i]),
      ],
      skyStops: a.skyStops,
      horizonGlow: mixColor(a.horizonGlow, b.horizonGlow),
      celestial: mixColor(a.celestial, b.celestial),
      celestialGlow: mixColor(a.celestialGlow, b.celestialGlow),
      cloudLight: mixColor(a.cloudLight, b.cloudLight),
      cloudShade: mixColor(a.cloudShade, b.cloudShade),
      cloudDeep: mixColor(a.cloudDeep, b.cloudDeep),
      mistColor: mixColor(a.mistColor, b.mistColor),
      rainColor: mixColor(a.rainColor, b.rainColor),
      snowColor: mixColor(a.snowColor, b.snowColor),
      fogColor: mixColor(a.fogColor, b.fogColor),
      accent: mixColor(a.accent, b.accent),
      cloudAmount: _mix(a.cloudAmount, b.cloudAmount, clamped),
      cloudDarkness: _mix(a.cloudDarkness, b.cloudDarkness, clamped),
      sunOpacity: _mix(a.sunOpacity, b.sunOpacity, clamped),
      moonOpacity: _mix(a.moonOpacity, b.moonOpacity, clamped),
      rayStrength: _mix(a.rayStrength, b.rayStrength, clamped),
      starOpacity: _mix(a.starOpacity, b.starOpacity, clamped),
      rainIntensity: _mix(a.rainIntensity, b.rainIntensity, clamped),
      snowIntensity: _mix(a.snowIntensity, b.snowIntensity, clamped),
      fogIntensity: _mix(a.fogIntensity, b.fogIntensity, clamped),
      mistOpacity: _mix(a.mistOpacity, b.mistOpacity, clamped),
      lightning: _mix(a.lightning, b.lightning, clamped),
      celestialAnchor:
          Alignment.lerp(a.celestialAnchor, b.celestialAnchor, clamped) ??
          b.celestialAnchor,
    );
  }
}
