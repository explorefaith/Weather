import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/temperature.dart';

void main() {
  group('TemperatureUnit', () {
    test('defaults to Celsius when parsing unknown storage values', () {
      expect(TemperatureUnit.parse(null), TemperatureUnit.celsius);
      expect(TemperatureUnit.parse('kelvin'), TemperatureUnit.celsius);
      expect(TemperatureUnit.parse('fahrenheit'), TemperatureUnit.fahrenheit);
      expect(TemperatureUnit.parse('celsius'), TemperatureUnit.celsius);
    });

    test('converts Celsius to Fahrenheit and back', () {
      const f = TemperatureUnit.fahrenheit;
      expect(f.fromCelsius(0), 32);
      expect(f.fromCelsius(100), 212);
      expect(f.fromCelsius(-40), -40);
      expect(f.fromCelsius(32), closeTo(89.6, 0.0001));
      expect(f.toCelsius(32), 0);
      expect(f.toCelsius(212), 100);
      expect(f.toCelsius(f.fromCelsius(21.5)), closeTo(21.5, 0.0001));
      expect(TemperatureUnit.celsius.fromCelsius(19.3), 19.3);
    });

    test('formats whole degrees without producing negative zero', () {
      expect(roundedTemperature(19.3, TemperatureUnit.celsius), 19);
      expect(roundedTemperature(19.6, TemperatureUnit.celsius), 20);
      expect(roundedTemperature(-0.2, TemperatureUnit.celsius), 0);
      expect(roundedTemperature(-0.6, TemperatureUnit.celsius), -1);
      expect(formatTempValue(32, TemperatureUnit.celsius), '32°');
      expect(formatTemp(32, TemperatureUnit.celsius), '32°C');
      expect(formatTemp(0, TemperatureUnit.fahrenheit), '32°F');
      expect(formatTemp(32, TemperatureUnit.fahrenheit), '90°F');
      expect(roundedTemperature(-0.1, TemperatureUnit.celsius), 0);
    });
  });
}
