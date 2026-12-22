/// WMO weather interpretation codes used by Open-Meteo.
/// https://open-meteo.com/en/docs (Weather code variable)
enum WeatherCondition {
  clear,
  mainlyClear,
  partlyCloudy,
  overcast,
  fog,
  drizzle,
  freezingDrizzle,
  rain,
  freezingRain,
  snow,
  snowGrains,
  rainShowers,
  snowShowers,
  thunderstorm,
  thunderstormHail,
  unknown;

  static WeatherCondition fromWmo(int? code) {
    switch (code) {
      case 0:
        return clear;
      case 1:
        return mainlyClear;
      case 2:
        return partlyCloudy;
      case 3:
        return overcast;
      case 45:
      case 48:
        return fog;
      case 51:
      case 53:
      case 55:
        return drizzle;
      case 56:
      case 57:
        return freezingDrizzle;
      case 61:
      case 63:
      case 65:
        return rain;
      case 66:
      case 67:
        return freezingRain;
      case 71:
      case 73:
      case 75:
        return snow;
      case 77:
        return snowGrains;
      case 80:
      case 81:
      case 82:
        return rainShowers;
      case 85:
      case 86:
        return snowShowers;
      case 95:
        return thunderstorm;
      case 96:
      case 99:
        return thunderstormHail;
      default:
        return unknown;
    }
  }

  /// Open-Meteo reports "mainly clear" at night too. For display a clear night is just clear.
  static WeatherCondition forDisplay(
    WeatherCondition condition, {
    required bool isDay,
  }) {
    if (!isDay && (condition == mainlyClear || condition == partlyCloudy)) {
      return condition == mainlyClear ? clear : partlyCloudy;
    }
    return condition;
  }
}

extension WeatherConditionX on WeatherCondition {
  bool get isSnow =>
      this == WeatherCondition.snow ||
      this == WeatherCondition.snowGrains ||
      this == WeatherCondition.snowShowers;

  bool get isRain =>
      this == WeatherCondition.drizzle ||
      this == WeatherCondition.freezingDrizzle ||
      this == WeatherCondition.rain ||
      this == WeatherCondition.freezingRain ||
      this == WeatherCondition.rainShowers;

  bool get isThunder =>
      this == WeatherCondition.thunderstorm ||
      this == WeatherCondition.thunderstormHail;

  bool get isFoggy => this == WeatherCondition.fog;

  bool get isWet => isRain || isSnow || isThunder;

  /// Localisation key for the condition label.
  String get labelKey => 'cond.$name';

  /// Localisation key for the contextual suggestion shown on the home card.
  String get messageKey => 'msg.$name';
}

/// Normalised precipitation strength (0–1), derived from the WMO code.
double wmoPrecipitationIntensity(int? code) {
  switch (code) {
    case 51:
      return 0.25;
    case 53:
      return 0.42;
    case 55:
      return 0.58;
    case 56:
    case 57:
      return 0.45;
    case 61:
      return 0.45;
    case 63:
      return 0.72;
    case 65:
      return 1.0;
    case 66:
    case 67:
      return 0.6;
    case 71:
      return 0.35;
    case 73:
      return 0.62;
    case 75:
      return 0.9;
    case 77:
      return 0.4;
    case 80:
      return 0.5;
    case 81:
      return 0.75;
    case 82:
      return 1.0;
    case 85:
      return 0.5;
    case 86:
      return 0.85;
    case 95:
      return 0.78;
    case 96:
      return 0.9;
    case 99:
      return 1.0;
    default:
      return 0;
  }
}
