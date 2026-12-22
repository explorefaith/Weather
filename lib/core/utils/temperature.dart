/// Temperature unit used for every temperature shown in the app.
/// Storage and API values are always Celsius.
enum TemperatureUnit {
  celsius('°C', 'unit.celsius'),
  fahrenheit('°F', 'unit.fahrenheit');

  const TemperatureUnit(this.symbol, this.labelKey);

  final String symbol;
  final String labelKey;

  double fromCelsius(double value) =>
      this == TemperatureUnit.celsius ? value : value * 9 / 5 + 32;

  double toCelsius(double value) =>
      this == TemperatureUnit.celsius ? value : (value - 32) * 5 / 9;

  static TemperatureUnit parse(String? raw) =>
      TemperatureUnit.values.firstWhere(
        (unit) => unit.name == raw,
        orElse: () => TemperatureUnit.celsius,
      );
}

/// Rounds to a whole degree, never producing "-0".
int roundedTemperature(double celsius, TemperatureUnit unit) {
  final rounded = unit.fromCelsius(celsius).round();
  return rounded == 0 ? 0 : rounded;
}

/// `34°`
String formatTempValue(double celsius, TemperatureUnit unit) =>
    '${roundedTemperature(celsius, unit)}°';

/// `34°C`
String formatTemp(double celsius, TemperatureUnit unit) {
  final suffix = unit == TemperatureUnit.celsius ? 'C' : 'F';
  return '${formatTempValue(celsius, unit)}$suffix';
}
