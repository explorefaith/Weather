import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/wmo.dart';

void main() {
  group('WeatherCondition.fromWmo', () {
    test('maps every documented Open-Meteo WMO code', () {
      const expected = {
        0: WeatherCondition.clear,
        1: WeatherCondition.mainlyClear,
        2: WeatherCondition.partlyCloudy,
        3: WeatherCondition.overcast,
        45: WeatherCondition.fog,
        48: WeatherCondition.fog,
        51: WeatherCondition.drizzle,
        53: WeatherCondition.drizzle,
        55: WeatherCondition.drizzle,
        56: WeatherCondition.freezingDrizzle,
        57: WeatherCondition.freezingDrizzle,
        61: WeatherCondition.rain,
        63: WeatherCondition.rain,
        65: WeatherCondition.rain,
        66: WeatherCondition.freezingRain,
        67: WeatherCondition.freezingRain,
        71: WeatherCondition.snow,
        73: WeatherCondition.snow,
        75: WeatherCondition.snow,
        77: WeatherCondition.snowGrains,
        80: WeatherCondition.rainShowers,
        81: WeatherCondition.rainShowers,
        82: WeatherCondition.rainShowers,
        85: WeatherCondition.snowShowers,
        86: WeatherCondition.snowShowers,
        95: WeatherCondition.thunderstorm,
        96: WeatherCondition.thunderstormHail,
        99: WeatherCondition.thunderstormHail,
      };
      expected.forEach((code, condition) {
        expect(WeatherCondition.fromWmo(code), condition, reason: 'WMO $code');
      });
    });

    test('returns unknown for missing or unexpected codes', () {
      expect(WeatherCondition.fromWmo(null), WeatherCondition.unknown);
      expect(WeatherCondition.fromWmo(-1), WeatherCondition.unknown);
      expect(WeatherCondition.fromWmo(4), WeatherCondition.unknown);
      expect(WeatherCondition.fromWmo(100), WeatherCondition.unknown);
      expect(WeatherCondition.fromWmo(12345), WeatherCondition.unknown);
    });

    test('normalises mainly clear at night to clear for display', () {
      expect(
        WeatherCondition.forDisplay(WeatherCondition.mainlyClear, isDay: false),
        WeatherCondition.clear,
      );
      expect(
        WeatherCondition.forDisplay(WeatherCondition.mainlyClear, isDay: true),
        WeatherCondition.mainlyClear,
      );
      expect(
        WeatherCondition.forDisplay(
          WeatherCondition.partlyCloudy,
          isDay: false,
        ),
        WeatherCondition.partlyCloudy,
      );
    });
  });

  group('condition groups', () {
    test('classifies wet, snowy and stormy conditions', () {
      expect(WeatherCondition.rain.isRain, isTrue);
      expect(WeatherCondition.drizzle.isRain, isTrue);
      expect(WeatherCondition.snow.isSnow, isTrue);
      expect(WeatherCondition.snowGrains.isSnow, isTrue);
      expect(WeatherCondition.thunderstorm.isThunder, isTrue);
      expect(WeatherCondition.thunderstormHail.isThunder, isTrue);
      expect(WeatherCondition.fog.isFoggy, isTrue);
      expect(WeatherCondition.clear.isWet, isFalse);
      expect(WeatherCondition.overcast.isWet, isFalse);
      expect(WeatherCondition.rain.isWet, isTrue);
      expect(WeatherCondition.snow.isWet, isTrue);
    });
  });

  group('wmoPrecipitationIntensity', () {
    test('scales with severity and is zero for dry codes', () {
      expect(wmoPrecipitationIntensity(null), 0);
      expect(wmoPrecipitationIntensity(0), 0);
      expect(wmoPrecipitationIntensity(3), 0);
      expect(
        wmoPrecipitationIntensity(51),
        lessThan(wmoPrecipitationIntensity(53)),
      );
      expect(
        wmoPrecipitationIntensity(53),
        lessThan(wmoPrecipitationIntensity(55)),
      );
      expect(
        wmoPrecipitationIntensity(61),
        lessThan(wmoPrecipitationIntensity(63)),
      );
      expect(
        wmoPrecipitationIntensity(63),
        lessThan(wmoPrecipitationIntensity(65)),
      );
      expect(wmoPrecipitationIntensity(65), 1.0);
      expect(wmoPrecipitationIntensity(82), 1.0);
      expect(
        wmoPrecipitationIntensity(71),
        lessThan(wmoPrecipitationIntensity(75)),
      );
      expect(wmoPrecipitationIntensity(95), greaterThan(0.5));
      expect(wmoPrecipitationIntensity(99), 1.0);
    });
  });
}
