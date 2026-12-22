import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/day_period.dart';
import 'package:weather_app/core/utils/wmo.dart';

void main() {
  final sunrise = DateTime(2026, 6, 15, 5, 32);
  final sunset = DateTime(2026, 6, 15, 18, 21);

  DayPeriod periodAt(int hour, int minute) => resolveDayPeriod(
    localTime: DateTime(2026, 6, 15, hour, minute),
    sunrise: sunrise,
    sunset: sunset,
  );

  group('resolveDayPeriod', () {
    test('recognises every part of the day around sunrise and sunset', () {
      expect(periodAt(3, 0), DayPeriod.night);
      expect(periodAt(5, 20), DayPeriod.dawn);
      expect(periodAt(6, 20), DayPeriod.dawn);
      expect(periodAt(6, 30), DayPeriod.morning);
      expect(periodAt(8, 0), DayPeriod.morning);
      expect(periodAt(12, 0), DayPeriod.afternoon);
      expect(periodAt(15, 59), DayPeriod.afternoon);
      expect(periodAt(16, 30), DayPeriod.evening);
      expect(periodAt(17, 45), DayPeriod.sunset);
      expect(periodAt(18, 40), DayPeriod.sunset);
      expect(periodAt(20, 0), DayPeriod.night);
      expect(periodAt(23, 59), DayPeriod.night);
    });

    test('falls back to 06:00 / 18:30 when sun times are unknown', () {
      expect(
        resolveDayPeriod(localTime: DateTime(2026, 6, 15, 6, 0)),
        DayPeriod.dawn,
      );
      expect(
        resolveDayPeriod(localTime: DateTime(2026, 6, 15, 10, 0)),
        DayPeriod.morning,
      );
      expect(
        resolveDayPeriod(localTime: DateTime(2026, 6, 15, 14, 0)),
        DayPeriod.afternoon,
      );
      expect(
        resolveDayPeriod(localTime: DateTime(2026, 6, 15, 17, 0)),
        DayPeriod.evening,
      );
      expect(
        resolveDayPeriod(localTime: DateTime(2026, 6, 15, 18, 30)),
        DayPeriod.sunset,
      );
      expect(
        resolveDayPeriod(localTime: DateTime(2026, 6, 15, 22, 0)),
        DayPeriod.night,
      );
    });

    test('handles polar day where sunset is before sunrise', () {
      DayPeriod polarAt(int hour) => resolveDayPeriod(
        localTime: DateTime(2026, 6, 21, hour, 0),
        sunrise: DateTime(2026, 6, 21, 1, 0),
        sunset: DateTime(2026, 6, 21, 0, 30),
      );
      expect(polarAt(10), DayPeriod.morning);
      expect(polarAt(13), DayPeriod.afternoon);
      expect(polarAt(20), DayPeriod.evening);
    });
  });

  group('reconcileDayPeriod', () {
    test('API is_day flag wins outside golden hours', () {
      expect(reconcileDayPeriod(DayPeriod.morning, false), DayPeriod.night);
      expect(reconcileDayPeriod(DayPeriod.afternoon, false), DayPeriod.night);
      expect(reconcileDayPeriod(DayPeriod.evening, false), DayPeriod.night);
    });

    test('golden hour windows stay golden and daylight keeps night away', () {
      expect(reconcileDayPeriod(DayPeriod.dawn, false), DayPeriod.dawn);
      expect(reconcileDayPeriod(DayPeriod.sunset, false), DayPeriod.sunset);
      expect(reconcileDayPeriod(DayPeriod.night, true), DayPeriod.evening);
      expect(reconcileDayPeriod(DayPeriod.morning, null), DayPeriod.morning);
      expect(reconcileDayPeriod(DayPeriod.morning, true), DayPeriod.morning);
    });
  });

  test('atmosphereCondition clears mainly-clear at night', () {
    expect(
      atmosphereCondition(WeatherCondition.mainlyClear, DayPeriod.night),
      WeatherCondition.clear,
    );
    expect(
      atmosphereCondition(WeatherCondition.mainlyClear, DayPeriod.morning),
      WeatherCondition.mainlyClear,
    );
    expect(
      atmosphereCondition(WeatherCondition.rain, DayPeriod.night),
      WeatherCondition.rain,
    );
  });
}
