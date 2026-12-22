import 'wmo.dart';

/// Part of the day that drives the lighting of the atmosphere.
enum DayPeriod {
  dawn,
  morning,
  afternoon,
  evening,
  sunset,
  night;

  bool get isDark => this == night;

  bool get isGolden => this == dawn || this == sunset;

  String get labelKey => 'period.$name';
}

const int _dawnWindow = 50;
const int _sunsetWindow = 55;

int _minutesOf(DateTime t) => t.hour * 60 + t.minute;

/// Resolves the part of day from local time and (optional) local sunrise / sunset.
/// Falls back to 06:00 / 18:30 when sun times are unknown, and treats
/// sunset <= sunrise as midnight sun (no sunset or night).
DayPeriod resolveDayPeriod({
  required DateTime localTime,
  DateTime? sunrise,
  DateTime? sunset,
}) {
  final minutes = _minutesOf(localTime);
  var sunriseMinutes = sunrise == null ? 6 * 60 : _minutesOf(sunrise);
  var sunsetMinutes = sunset == null ? 18 * 60 + 30 : _minutesOf(sunset);
  // Midnight sun: the sun does not set today, so there is no sunset or night.
  final polarDay = sunsetMinutes <= sunriseMinutes;
  if (polarDay) sunsetMinutes = 24 * 60;

  if (minutes >= sunriseMinutes - _dawnWindow &&
      minutes <= sunriseMinutes + _dawnWindow) {
    return DayPeriod.dawn;
  }
  if (!polarDay &&
      minutes >= sunsetMinutes - _sunsetWindow &&
      minutes <= sunsetMinutes + _sunsetWindow) {
    return DayPeriod.sunset;
  }
  if (minutes > sunriseMinutes + _dawnWindow && minutes < 12 * 60) {
    return DayPeriod.morning;
  }
  if (minutes >= 12 * 60 && minutes < 16 * 60) {
    return DayPeriod.afternoon;
  }
  if (minutes >= 16 * 60 && minutes < sunsetMinutes - _sunsetWindow) {
    return DayPeriod.evening;
  }
  if (polarDay && minutes >= 16 * 60) return DayPeriod.evening;
  return DayPeriod.night;
}

/// API `is_day` is authoritative for daylight. A golden-hour window around
/// sunrise or sunset counts as day-light scene even if the flag already flipped.
DayPeriod reconcileDayPeriod(DayPeriod period, bool? isDay) {
  if (isDay == null) return period;
  if (!isDay && !period.isGolden) return DayPeriod.night;
  if (isDay && period == DayPeriod.night) return DayPeriod.evening;
  return period;
}

/// The condition used for the atmosphere. "Mainly clear" becomes clear at night.
WeatherCondition atmosphereCondition(
  WeatherCondition condition,
  DayPeriod period,
) {
  return WeatherCondition.forDisplay(condition, isDay: !period.isDark);
}
