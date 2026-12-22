import 'package:flutter/painting.dart';
import 'package:material_ui/material_ui.dart' show Colors;

import '../core/design/app_colors.dart';
import '../core/utils/day_period.dart';
import '../core/utils/wmo.dart';
import 'atmosphere.dart';

/// Pure, testable rules that turn weather data into an [Atmosphere].
///
/// Two inputs are combined:
/// * the weather condition (from the API's WMO code),
/// * the part of the day (from local time and sunrise / sunset).
///
/// The same condition therefore looks different in the morning, at sunset
/// and at night.
abstract final class AtmosphereResolver {
  /// Resolves the atmosphere for [condition] at [period].
  ///
  /// [precipitationIntensity] scales rain (0–1) and snow (0–1) density.
  /// [isDay] is the API `is_day` flag and reconciles the period when present.
  static Atmosphere resolve({
    required WeatherCondition condition,
    required DayPeriod period,
    double precipitationIntensity = 0.6,
    bool? isDay,
  }) {
    final effectivePeriod = reconcileDayPeriod(period, isDay);
    final effectiveCondition = atmosphereCondition(condition, effectivePeriod);
    final group = _groupOf(effectiveCondition);
    final style = _styleFor(group, effectivePeriod);
    final intensity = precipitationIntensity.clamp(0.0, 1.0);
    final night = effectivePeriod.isDark;

    final deepTone = night ? const Color(0xFF0A1122) : const Color(0xFF3C4B63);
    final dark = style.dark;

    final cloudLight = Color.lerp(
      Color.lerp(Colors.white, style.sky[2], 0.16)!,
      deepTone,
      dark * 0.42,
    )!;
    final cloudShade = Color.lerp(
      Color.lerp(style.sky[1], style.sky[0], 0.38)!,
      deepTone,
      dark * 0.58,
    )!;
    final cloudDeep = Color.lerp(
      Color.lerp(style.sky[0], deepTone, 0.35)!,
      deepTone,
      dark * 0.62,
    )!;

    final rainIntensity = switch (group) {
      _Group.rain => 0.35 + 0.65 * intensity,
      _Group.storm => 0.85 + 0.15 * intensity,
      _Group.fog => 0.0,
      _ => 0.0,
    };
    final snowIntensity = group == _Group.snow ? 0.35 + 0.65 * intensity : 0.0;
    final fogIntensity = switch (group) {
      _Group.fog => 1.0,
      _Group.rain => 0.22 * intensity,
      _Group.storm => 0.18,
      _Group.snow => 0.14,
      _ => 0.0,
    };
    final mistOpacity = switch (group) {
      _Group.clear => style.mist,
      _Group.partly => style.mist,
      _Group.cloudy => style.mist,
      _Group.rain => 0.55 + style.mist * 0.4,
      _Group.snow => style.mist + 0.15,
      _Group.fog => 0.9,
      _Group.storm => style.mist,
    }.clamp(0.0, 1.0);

    return Atmosphere(
      condition: effectiveCondition,
      isNight: night,
      skyColors: style.sky,
      skyStops: const [0.0, 0.56, 1.0],
      horizonGlow: style.glow,
      celestial: style.celestial,
      celestialGlow: Color.lerp(style.glow, style.celestial, 0.45)!,
      cloudLight: cloudLight,
      cloudShade: cloudShade,
      cloudDeep: cloudDeep,
      mistColor: night
          ? const Color(0xFF8FA2C8)
          : Color.lerp(style.sky[2], Colors.white, 0.4)!,
      rainColor: night ? const Color(0xFFC3D6F4) : const Color(0xFFE9F0FA),
      snowColor: const Color(0xFFFDFEFF),
      fogColor: night ? const Color(0xFF97A3B5) : const Color(0xFFF1F4F8),
      accent: style.accent,
      cloudAmount: switch (group) {
        _Group.clear => style.clouds,
        _Group.partly => style.clouds,
        _Group.cloudy => style.clouds,
        _Group.rain => style.clouds,
        _Group.snow => style.clouds,
        _Group.fog => style.clouds,
        _Group.storm => 1.0,
      },
      cloudDarkness: dark,
      sunOpacity: style.sun,
      moonOpacity: style.moon,
      rayStrength: style.rays,
      starOpacity: style.stars,
      rainIntensity: rainIntensity,
      snowIntensity: snowIntensity,
      fogIntensity: fogIntensity,
      mistOpacity: mistOpacity,
      lightning: group == _Group.storm ? 1.0 : 0.0,
      celestialAnchor: style.anchor,
    );
  }

  /// "Always light" preference: lifts every colour toward white so the app
  /// keeps its calm, airy identity while the weather stays recognisable.
  static Atmosphere soften(Atmosphere a) {
    Color lift(Color c, double amount) =>
        Color.lerp(c, AppColors.white, amount)!;

    var sky = a.skyColors.map((c) => lift(c, 0.60)).toList(growable: false);
    final midLuminance = sky[1].computeLuminance();
    if (midLuminance < 0.55) {
      final extra = (((0.55 - midLuminance) / 0.55) + 0.18).clamp(0.0, 0.85);
      sky = sky.map((c) => lift(c, extra)).toList(growable: false);
    }
    if (sky[1].computeLuminance() < 0.42) {
      sky = sky.map((c) => lift(c, 0.35)).toList(growable: false);
    }

    return Atmosphere(
      condition: a.condition,
      isNight: a.isNight,
      skyColors: sky,
      skyStops: a.skyStops,
      horizonGlow: lift(a.horizonGlow, 0.50),
      celestial: a.celestial,
      celestialGlow: lift(a.celestialGlow, 0.35),
      cloudLight: a.cloudLight,
      cloudShade: lift(a.cloudShade, 0.52),
      cloudDeep: lift(a.cloudDeep, 0.58),
      mistColor: lift(a.mistColor, 0.45),
      rainColor: a.rainColor,
      snowColor: a.snowColor,
      fogColor: a.fogColor,
      accent: a.accent,
      cloudAmount: a.cloudAmount,
      cloudDarkness: a.cloudDarkness * 0.32,
      sunOpacity: a.sunOpacity,
      moonOpacity: a.moonOpacity * 0.85,
      rayStrength: a.rayStrength * 0.65,
      starOpacity: 0,
      rainIntensity: a.rainIntensity * 0.55,
      snowIntensity: a.snowIntensity * 0.72,
      fogIntensity: a.fogIntensity * 0.62,
      mistOpacity: a.mistOpacity * 0.6,
      lightning: 0,
      celestialAnchor: a.celestialAnchor,
    );
  }
}

enum _Group { clear, partly, cloudy, rain, snow, fog, storm }

_Group _groupOf(WeatherCondition c) {
  if (c.isThunder) return _Group.storm;
  if (c.isSnow) return _Group.snow;
  if (c.isRain) return _Group.rain;
  if (c.isFoggy) return _Group.fog;
  switch (c) {
    case WeatherCondition.clear:
    case WeatherCondition.mainlyClear:
      return _Group.clear;
    case WeatherCondition.partlyCloudy:
      return _Group.partly;
    case WeatherCondition.overcast:
    case WeatherCondition.unknown:
      return _Group.cloudy;
    default:
      return _Group.cloudy;
  }
}

_Style _styleFor(_Group group, DayPeriod period) {
  switch (group) {
    case _Group.clear:
      return _clear(period);
    case _Group.partly:
      return _partly(period);
    case _Group.cloudy:
      return _cloudy(period);
    case _Group.rain:
      return _rain(period);
    case _Group.snow:
      return _snow(period);
    case _Group.fog:
      return _fog(period);
    case _Group.storm:
      return _storm(period);
  }
}

/// Compact description of one hand-tuned palette.
class _Style {
  const _Style(
    this.sky,
    this.glow,
    this.celestial, {
    required this.accent,
    this.sun = 0,
    this.moon = 0,
    this.rays = 0,
    this.stars = 0,
    this.clouds = 0.5,
    this.dark = 0,
    this.mist = 0.1,
    this.anchor = const Alignment(0.5, -0.5),
  });

  final List<Color> sky;
  final Color glow;
  final Color celestial;
  final Color accent;
  final double sun;
  final double moon;
  final double rays;
  final double stars;
  final double clouds;
  final double dark;
  final double mist;
  final Alignment anchor;
}

_Style _clear(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFF8FA8DC), Color(0xFFD8CBE9), Color(0xFFFDE6D4)],
    Color(0xFFFFD9B8),
    Color(0xFFFFE7BF),
    accent: Color(0xFFF2AE58),
    sun: 1,
    rays: 0.5,
    stars: 0.25,
    clouds: 0.32,
    dark: 0.04,
    mist: 0.25,
    anchor: Alignment(0.12, -0.12),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFF8DBCF0), Color(0xFFC8E1FA), Color(0xFFF2F8FF)],
    Color(0xFFFFFFFF),
    Color(0xFFFFEB9E),
    accent: Color(0xFFF5B84A),
    sun: 1,
    rays: 0.7,
    clouds: 0.42,
    mist: 0.12,
    anchor: Alignment(0.42, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFF5D9DEB), Color(0xFFA6D1F9), Color(0xFFECF6FF)],
    Color(0xFFFFFFFF),
    Color(0xFFFFE47A),
    accent: Color(0xFFF4AC2E),
    sun: 1,
    rays: 0.9,
    clouds: 0.5,
    mist: 0.1,
    anchor: Alignment(0.5, -0.62),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFF7C9BD8), Color(0xFFE2C6C4), Color(0xFFFFEAD4)],
    Color(0xFFFFC99D),
    Color(0xFFFFD07A),
    accent: Color(0xFFF0974E),
    sun: 1,
    rays: 0.6,
    stars: 0.08,
    clouds: 0.5,
    dark: 0.04,
    mist: 0.2,
    anchor: Alignment(0.55, -0.2),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFF6978BE), Color(0xFFDD9E99), Color(0xFFFFD49E)],
    Color(0xFFFFB26A),
    Color(0xFFFFC15C),
    accent: Color(0xFFEE8A48),
    sun: 1,
    rays: 0.7,
    stars: 0.15,
    clouds: 0.55,
    dark: 0.18,
    mist: 0.25,
    anchor: Alignment(0.55, -0.02),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF0B1634), Color(0xFF17284E), Color(0xFF31457A)],
    Color(0xFF7E9BE0),
    Color(0xFFF4F6FF),
    accent: Color(0xFFA9C6FF),
    moon: 1,
    stars: 0.9,
    clouds: 0.3,
    dark: 0.2,
    mist: 0.12,
    anchor: Alignment(0.58, -0.55),
  ),
};

_Style _partly(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFF93A8D8), Color(0xFFDACFE6), Color(0xFFFBE7D8)],
    Color(0xFFFFD3B0),
    Color(0xFFFFE4B5),
    accent: Color(0xFFF2AE58),
    sun: 1,
    rays: 0.35,
    stars: 0.18,
    clouds: 0.72,
    dark: 0.1,
    mist: 0.22,
    anchor: Alignment(0.18, -0.2),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFF8FBBEA), Color(0xFFCDE3F8), Color(0xFFF3F9FF)],
    Color(0xFFFFFFFF),
    Color(0xFFFFE99A),
    accent: Color(0xFFF5B84A),
    sun: 1,
    rays: 0.45,
    clouds: 0.75,
    dark: 0.06,
    mist: 0.12,
    anchor: Alignment(0.45, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFF69A2E6), Color(0xFFB2D5F7), Color(0xFFEDF6FF)],
    Color(0xFFFFFFFF),
    Color(0xFFFFE37A),
    accent: Color(0xFFF4AC2E),
    sun: 1,
    rays: 0.55,
    clouds: 0.8,
    dark: 0.08,
    mist: 0.1,
    anchor: Alignment(0.52, -0.6),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFF82A0D6), Color(0xFFE4CAC8), Color(0xFFFDECDA)],
    Color(0xFFFFC59A),
    Color(0xFFFFCF7C),
    accent: Color(0xFFF0974E),
    sun: 1,
    rays: 0.4,
    stars: 0.06,
    clouds: 0.8,
    dark: 0.12,
    mist: 0.18,
    anchor: Alignment(0.55, -0.22),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFF747FBB), Color(0xFFE0A69E), Color(0xFFFFD5A6)],
    Color(0xFFFFAE68),
    Color(0xFFFFBE5C),
    accent: Color(0xFFEE8A48),
    sun: 1,
    rays: 0.45,
    stars: 0.12,
    clouds: 0.82,
    dark: 0.22,
    mist: 0.2,
    anchor: Alignment(0.56, -0.05),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF0E1A3A), Color(0xFF1B2E56), Color(0xFF374E84)],
    Color(0xFF7996DB),
    Color(0xFFF1F4FF),
    accent: Color(0xFFA9C6FF),
    moon: 1,
    stars: 0.55,
    clouds: 0.72,
    dark: 0.26,
    mist: 0.12,
    anchor: Alignment(0.6, -0.52),
  ),
};

_Style _cloudy(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFF8D99B3), Color(0xFFB5BBCE), Color(0xFFE7DAD3)],
    Color(0xFFF1D3BC),
    Color(0xFFF3DCC4),
    accent: Color(0xFF93A7C4),
    sun: 0.25,
    rays: 0.1,
    clouds: 0.95,
    dark: 0.36,
    mist: 0.35,
    anchor: Alignment(0.3, -0.25),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFF899AB4), Color(0xFFB8C5D7), Color(0xFFE8EEF5)],
    Color(0xFFF4F8FD),
    Color(0xFFF1F4F8),
    accent: Color(0xFF7E97B8),
    sun: 0.22,
    clouds: 0.95,
    dark: 0.34,
    mist: 0.3,
    anchor: Alignment(0.45, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFF7E92AF), Color(0xFFAEBED3), Color(0xFFE4EBF3)],
    Color(0xFFEEF4FB),
    Color(0xFFEEF1F5),
    accent: Color(0xFF718CAB),
    sun: 0.2,
    clouds: 1,
    dark: 0.4,
    mist: 0.3,
    anchor: Alignment(0.5, -0.58),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFF7D8BA7), Color(0xFFB2B5C5), Color(0xFFEBDED3)],
    Color(0xFFEDD2BC),
    Color(0xFFEBD0B8),
    accent: Color(0xFF7C89A3),
    sun: 0.2,
    clouds: 1,
    dark: 0.48,
    mist: 0.3,
    anchor: Alignment(0.5, -0.2),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFF6F7A9A), Color(0xFFB59DA4), Color(0xFFECC5A9)],
    Color(0xFFE9B088),
    Color(0xFFE9B488),
    accent: Color(0xFF84798F),
    sun: 0.18,
    stars: 0.05,
    clouds: 1,
    dark: 0.56,
    mist: 0.32,
    anchor: Alignment(0.52, -0.08),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF131B2D), Color(0xFF212C43), Color(0xFF3E4B65)],
    Color(0xFF5C6E92),
    Color(0xFFDCE4F5),
    accent: Color(0xFF8FA3C2),
    moon: 0.22,
    stars: 0.08,
    clouds: 1,
    dark: 0.55,
    mist: 0.25,
    anchor: Alignment(0.6, -0.5),
  ),
};

_Style _rain(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFF5F7189), Color(0xFF7E8DA3), Color(0xFFBEC5CE)],
    Color(0xFFD9D3CE),
    Color(0xFFE9E3DC),
    accent: Color(0xFF9DB3CC),
    clouds: 1,
    dark: 0.55,
    mist: 0.55,
    anchor: Alignment(0.4, -0.3),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFF586E89), Color(0xFF6F849E), Color(0xFFB3C0CF)],
    Color(0xFFD7E0E9),
    Color(0xFFE6ECF2),
    accent: Color(0xFF9BB4D0),
    clouds: 1,
    dark: 0.52,
    mist: 0.5,
    anchor: Alignment(0.45, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFF4F6683), Color(0xFF687D99), Color(0xFFADBCCD)],
    Color(0xFFCEDAE6),
    Color(0xFFE0E8F0),
    accent: Color(0xFF94B0D0),
    clouds: 1,
    dark: 0.58,
    mist: 0.5,
    anchor: Alignment(0.5, -0.56),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFF586B84), Color(0xFF6F7F97), Color(0xFFB5BAC2)],
    Color(0xFFD4CBC8),
    Color(0xFFE0D6D0),
    accent: Color(0xFF9BA8BE),
    clouds: 1,
    dark: 0.58,
    mist: 0.55,
    anchor: Alignment(0.5, -0.25),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFF565F7F), Color(0xFF736C86), Color(0xFFA88C8E)],
    Color(0xFFC99C8C),
    Color(0xFFD6A98F),
    accent: Color(0xFFA48CA0),
    sun: 0.1,
    clouds: 1,
    dark: 0.64,
    mist: 0.5,
    anchor: Alignment(0.52, -0.12),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF101A2C), Color(0xFF1C2A42), Color(0xFF394B66)],
    Color(0xFF5B7398),
    Color(0xFFCBD8EE),
    accent: Color(0xFF8EA9CF),
    moon: 0.12,
    stars: 0.04,
    clouds: 1,
    dark: 0.62,
    mist: 0.45,
    anchor: Alignment(0.6, -0.52),
  ),
};

_Style _snow(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFFB6C5E1), Color(0xFFD9DFF0), Color(0xFFF5EAEC)],
    Color(0xFFFCE3CF),
    Color(0xFFFFE8C8),
    accent: Color(0xFF8FB4E6),
    sun: 0.7,
    rays: 0.25,
    stars: 0.05,
    clouds: 0.85,
    dark: 0.08,
    mist: 0.35,
    anchor: Alignment(0.35, -0.28),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFFB3C7E5), Color(0xFFD6E3F4), Color(0xFFF3F8FD)],
    Color(0xFFFFFFFF),
    Color(0xFFFFF0C4),
    accent: Color(0xFF7FA8E0),
    sun: 0.8,
    rays: 0.35,
    clouds: 0.82,
    dark: 0.06,
    mist: 0.3,
    anchor: Alignment(0.45, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFFA7BFE2), Color(0xFFCEDFF2), Color(0xFFEFF6FD)],
    Color(0xFFFFFFFF),
    Color(0xFFFFEDB8),
    accent: Color(0xFF7AA3DC),
    sun: 0.8,
    rays: 0.4,
    clouds: 0.85,
    dark: 0.08,
    mist: 0.28,
    anchor: Alignment(0.5, -0.58),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFFA8B8D9), Color(0xFFD4D5E7), Color(0xFFF4E7E4)],
    Color(0xFFF8D8C4),
    Color(0xFFFCE0BC),
    accent: Color(0xFF88A6DA),
    sun: 0.65,
    rays: 0.25,
    stars: 0.05,
    clouds: 0.85,
    dark: 0.12,
    mist: 0.3,
    anchor: Alignment(0.54, -0.22),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFF9EA8CE), Color(0xFFD5BFD3), Color(0xFFF9DAC9)],
    Color(0xFFFBC4A2),
    Color(0xFFFBC894),
    accent: Color(0xFF8E9CC8),
    sun: 0.7,
    rays: 0.3,
    stars: 0.08,
    clouds: 0.88,
    dark: 0.2,
    mist: 0.3,
    anchor: Alignment(0.55, -0.08),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF273555), Color(0xFF44587F), Color(0xFF8CA2C6)],
    Color(0xFFA9BEE8),
    Color(0xFFF2F5FF),
    accent: Color(0xFFB7CDF5),
    moon: 0.65,
    stars: 0.4,
    clouds: 0.8,
    dark: 0.28,
    mist: 0.3,
    anchor: Alignment(0.6, -0.5),
  ),
};

_Style _fog(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFFB7BFCC), Color(0xFFD5DAE2), Color(0xFFF1E7E0)],
    Color(0xFFF6E3D2),
    Color(0xFFF8E8D4),
    accent: Color(0xFF9AA9BE),
    sun: 0.3,
    rays: 0.05,
    clouds: 0.6,
    dark: 0.08,
    mist: 0.85,
    anchor: Alignment(0.35, -0.3),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFFC1C9D5), Color(0xFFDEE3EA), Color(0xFFF5F7FA)],
    Color(0xFFFFFFFF),
    Color(0xFFF6F7F9),
    accent: Color(0xFF93A3B9),
    sun: 0.25,
    clouds: 0.55,
    mist: 0.9,
    anchor: Alignment(0.45, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFFBEC7D3), Color(0xFFDBE1E8), Color(0xFFF3F6F9)],
    Color(0xFFF9FBFC),
    Color(0xFFF3F5F7),
    accent: Color(0xFF90A1B8),
    sun: 0.22,
    clouds: 0.55,
    dark: 0.06,
    mist: 0.9,
    anchor: Alignment(0.5, -0.56),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFFBAC0CC), Color(0xFFD7D9E0), Color(0xFFF1E8E2)],
    Color(0xFFF2DDCB),
    Color(0xFFF1DAC6),
    accent: Color(0xFF98A0B0),
    sun: 0.22,
    clouds: 0.6,
    dark: 0.1,
    mist: 0.9,
    anchor: Alignment(0.52, -0.22),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFFB3B6C7), Color(0xFFD7C7CB), Color(0xFFF4DECD)],
    Color(0xFFF3C8A6),
    Color(0xFFF2C29A),
    accent: Color(0xFFA0969F),
    sun: 0.25,
    clouds: 0.62,
    dark: 0.16,
    mist: 0.88,
    anchor: Alignment(0.54, -0.08),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF4D596C), Color(0xFF6C7889), Color(0xFF98A1AD)],
    Color(0xFF959EAD),
    Color(0xFFE8ECF3),
    accent: Color(0xFFA3AEBD),
    moon: 0.35,
    stars: 0.08,
    clouds: 0.65,
    dark: 0.3,
    mist: 0.9,
    anchor: Alignment(0.6, -0.5),
  ),
};

_Style _storm(DayPeriod p) => switch (p) {
  DayPeriod.dawn => const _Style(
    [Color(0xFF3A4762), Color(0xFF57678A), Color(0xFF8E97AA)],
    Color(0xFF9AA2B5),
    Color(0xFFD8DCE6),
    accent: Color(0xFFA3B2CB),
    clouds: 1,
    dark: 0.8,
    mist: 0.65,
    anchor: Alignment(0.4, -0.35),
  ),
  DayPeriod.morning => const _Style(
    [Color(0xFF384660), Color(0xFF566883), Color(0xFF939EAE)],
    Color(0xFFA3ABB8),
    Color(0xFFDDE1E8),
    accent: Color(0xFF9DB0CC),
    clouds: 1,
    dark: 0.82,
    mist: 0.6,
    anchor: Alignment(0.45, -0.5),
  ),
  DayPeriod.afternoon => const _Style(
    [Color(0xFF32405B), Color(0xFF50637E), Color(0xFF8C9AAD)],
    Color(0xFF9FA8B6),
    Color(0xFFD8DDE5),
    accent: Color(0xFF99AECE),
    clouds: 1,
    dark: 0.85,
    mist: 0.6,
    anchor: Alignment(0.5, -0.56),
  ),
  DayPeriod.evening => const _Style(
    [Color(0xFF3A4660), Color(0xFF58627B), Color(0xFF9595A3)],
    Color(0xFFA69C9C),
    Color(0xFFD6C8BE),
    accent: Color(0xFFA2A6BC),
    clouds: 1,
    dark: 0.84,
    mist: 0.65,
    anchor: Alignment(0.5, -0.25),
  ),
  DayPeriod.sunset => const _Style(
    [Color(0xFF3A3E5D), Color(0xFF615670), Color(0xFFA38689)],
    Color(0xFFB38E86),
    Color(0xFFD0A38E),
    accent: Color(0xFFB08E9C),
    clouds: 1,
    dark: 0.82,
    mist: 0.6,
    anchor: Alignment(0.52, -0.12),
  ),
  DayPeriod.night => const _Style(
    [Color(0xFF0C1427), Color(0xFF1A263F), Color(0xFF374863)],
    Color(0xFF4E628A),
    Color(0xFFC7D2EA),
    accent: Color(0xFF8FA9D2),
    moon: 0.1,
    clouds: 1,
    dark: 0.86,
    mist: 0.55,
    anchor: Alignment(0.6, -0.52),
  ),
};
