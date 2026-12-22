import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/day_period.dart';
import 'package:weather_app/core/utils/wmo.dart';
import 'package:weather_app/theme_engine/atmosphere.dart';
import 'package:weather_app/theme_engine/atmosphere_resolver.dart';

void main() {
  test(
    'every condition resolves for every period with finite, normalised values',
    () {
      for (final condition in WeatherCondition.values) {
        for (final period in DayPeriod.values) {
          final a = AtmosphereResolver.resolve(
            condition: condition,
            period: period,
            precipitationIntensity: 0.7,
            isDay: !period.isDark,
          );
          expect(a.skyColors, hasLength(3), reason: '$condition $period');
          expect(a.skyStops, hasLength(3));
          for (final value in [
            a.cloudAmount,
            a.cloudDarkness,
            a.rainIntensity,
            a.snowIntensity,
            a.fogIntensity,
            a.starOpacity,
            a.sunOpacity,
            a.moonOpacity,
            a.rayStrength,
            a.mistOpacity,
            a.lightning,
          ]) {
            expect(value.isFinite, isTrue, reason: '$condition $period');
            expect(
              value,
              inInclusiveRange(0.0, 1.0),
              reason: '$condition $period',
            );
          }
        }
      }
    },
  );

  test('API condition drives particles: only rain rains, only storms flash, snow only snows', () {
    final rain = AtmosphereResolver.resolve(
      condition: WeatherCondition.rain,
      period: DayPeriod.morning,
      precipitationIntensity: 0.72,
    );
    final clear = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.morning,
    );
    final snow = AtmosphereResolver.resolve(
      condition: WeatherCondition.snow,
      period: DayPeriod.morning,
      precipitationIntensity: 0.62,
    );
    final storm = AtmosphereResolver.resolve(
      condition: WeatherCondition.thunderstorm,
      period: DayPeriod.morning,
      precipitationIntensity: 0.78,
    );
    final fog = AtmosphereResolver.resolve(
      condition: WeatherCondition.fog,
      period: DayPeriod.morning,
    );

    expect(rain.rainIntensity, greaterThan(0));
    expect(rain.snowIntensity, 0);
    expect(rain.lightning, 0);
    expect(clear.rainIntensity, 0);
    expect(clear.snowIntensity, 0);
    expect(clear.fogIntensity, 0);
    expect(clear.lightning, 0);
    expect(snow.snowIntensity, greaterThan(0));
    expect(snow.rainIntensity, 0);
    expect(storm.lightning, 1.0);
    expect(storm.rainIntensity, greaterThan(0.8));
    expect(fog.fogIntensity, 1.0);
  });

  test('rain density scales with precipitation intensity', () {
    final light = AtmosphereResolver.resolve(
      condition: WeatherCondition.rain,
      period: DayPeriod.afternoon,
      precipitationIntensity: 0.45,
    );
    final heavy = AtmosphereResolver.resolve(
      condition: WeatherCondition.rain,
      period: DayPeriod.afternoon,
      precipitationIntensity: 1.0,
    );
    expect(heavy.rainIntensity, greaterThan(light.rainIntensity));
    final lightSnow = AtmosphereResolver.resolve(
      condition: WeatherCondition.snow,
      period: DayPeriod.afternoon,
      precipitationIntensity: 0.35,
    );
    final heavySnow = AtmosphereResolver.resolve(
      condition: WeatherCondition.snow,
      period: DayPeriod.afternoon,
      precipitationIntensity: 0.9,
    );
    expect(heavySnow.snowIntensity, greaterThan(lightSnow.snowIntensity));
  });

  test('time of day changes the scene for the same condition', () {
    final morning = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.morning,
      isDay: true,
    );
    final afternoon = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.afternoon,
      isDay: true,
    );
    final sunset = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.sunset,
      isDay: true,
    );
    final night = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.night,
      isDay: false,
    );

    expect(morning.skyColors, isNot(equals(afternoon.skyColors)));
    expect(morning.skyColors, isNot(equals(sunset.skyColors)));
    expect(morning.skyColors, isNot(equals(night.skyColors)));
    expect(sunset.horizonGlow, isNot(equals(morning.horizonGlow)));
    expect(morning.sunOpacity, 1);
    expect(morning.starOpacity, 0);
    expect(night.sunOpacity, 0);
    expect(night.moonOpacity, 1);
    expect(night.starOpacity, greaterThan(0.5));
    expect(night.isNight, isTrue);
    expect(morning.isNight, isFalse);
    expect(morning.isDark, isFalse);
    expect(night.isDark, isTrue);
    expect(night.heroForeground, const Color(0xFFFFFFFF));
    expect(morning.heroForeground, const Color(0xFF182442));
  });

  test('the same weather looks different by day and by night', () {
    final dayRain = AtmosphereResolver.resolve(
      condition: WeatherCondition.rain,
      period: DayPeriod.morning,
      precipitationIntensity: 0.72,
      isDay: true,
    );
    final nightRain = AtmosphereResolver.resolve(
      condition: WeatherCondition.rain,
      period: DayPeriod.night,
      precipitationIntensity: 0.72,
      isDay: false,
    );
    expect(dayRain.skyColors, isNot(equals(nightRain.skyColors)));
    expect(
      nightRain.skyColors[0].computeLuminance(),
      lessThan(dayRain.skyColors[0].computeLuminance()),
    );
    expect(nightRain.rainColor, isNot(equals(dayRain.rainColor)));
    expect(dayRain.isDark, isTrue);
    expect(nightRain.isDark, isTrue);
  });

  test('API is_day flag overrides a mismatched period', () {
    final a = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.morning,
      isDay: false,
    );
    expect(a.isNight, isTrue);
    expect(a.moonOpacity, greaterThan(0));
    expect(a.sunOpacity, 0);
  });

  test('cloudy day is diffuse and muted while storm is darker with full cloud cover', () {
    final cloudy = AtmosphereResolver.resolve(
      condition: WeatherCondition.overcast,
      period: DayPeriod.afternoon,
      isDay: true,
    );
    final storm = AtmosphereResolver.resolve(
      condition: WeatherCondition.thunderstorm,
      period: DayPeriod.afternoon,
      isDay: true,
    );
    final clear = AtmosphereResolver.resolve(
      condition: WeatherCondition.clear,
      period: DayPeriod.afternoon,
      isDay: true,
    );
    expect(cloudy.cloudAmount, greaterThan(clear.cloudAmount));
    expect(cloudy.sunOpacity, lessThan(0.4));
    expect(storm.cloudDarkness, greaterThan(cloudy.cloudDarkness));
    expect(storm.cloudAmount, 1.0);
    expect(
      storm.skyColors[1].computeLuminance(),
      lessThan(cloudy.skyColors[1].computeLuminance()),
    );
  });

  test(
    'soften keeps the always-light preference light and calmer for every state',
    () {
      for (final condition in WeatherCondition.values) {
        for (final period in DayPeriod.values) {
          final base = AtmosphereResolver.resolve(
            condition: condition,
            period: period,
            precipitationIntensity: 1.0,
            isDay: !period.isDark,
          );
          final soft = AtmosphereResolver.soften(base);
          final reason = '$condition $period';
          expect(soft.isDark, isFalse, reason: reason);
          expect(soft.heroForeground, const Color(0xFF182442), reason: reason);
          expect(soft.lightning, 0, reason: reason);
          expect(soft.starOpacity, 0, reason: reason);
          expect(
            soft.rainIntensity,
            lessThanOrEqualTo(base.rainIntensity),
            reason: reason,
          );
          expect(
            soft.snowIntensity,
            lessThanOrEqualTo(base.snowIntensity),
            reason: reason,
          );
          expect(
            soft.fogIntensity,
            lessThanOrEqualTo(base.fogIntensity),
            reason: reason,
          );
          expect(
            soft.skyColors[1].computeLuminance(),
            greaterThanOrEqualTo(base.skyColors[1].computeLuminance()),
            reason: reason,
          );
        }
      }
    },
  );

  test(
    'Atmosphere.lerp returns the endpoints and blends values in between',
    () {
      final a = AtmosphereResolver.resolve(
        condition: WeatherCondition.clear,
        period: DayPeriod.morning,
        isDay: true,
      );
      final b = AtmosphereResolver.resolve(
        condition: WeatherCondition.thunderstorm,
        period: DayPeriod.night,
        isDay: false,
      );
      expect(identical(Atmosphere.lerp(a, b, 0), a), isTrue);
      expect(identical(Atmosphere.lerp(a, b, 1), b), isTrue);
      final mid = Atmosphere.lerp(a, b, 0.5);
      expect(
        mid.rainIntensity,
        closeTo((a.rainIntensity + b.rainIntensity) / 2, 1e-9),
      );
      expect(mid.lightning, closeTo(0.5, 1e-9));
      for (var i = 0; i < 3; i++) {
        expect(
          mid.skyColors[i],
          Color.lerp(a.skyColors[i], b.skyColors[i], 0.5),
        );
      }
    },
  );
}
