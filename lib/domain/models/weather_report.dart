import 'package:flutter/foundation.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/wmo.dart';
import 'place.dart';

/// Weather measured at the current moment. All values are stored in metric units.
@immutable
class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.temperatureC,
    required this.isDay,
    this.apparentTemperatureC,
    this.dewPointC,
    this.humidity,
    this.weatherCode,
    this.windSpeedKmh,
    this.windDirectionDeg,
    this.windGustsKmh,
    this.pressureHpa,
    this.visibilityMeters,
    this.uvIndex,
    this.cloudCover,
    this.precipitationMm,
    this.snowfallCm,
  });

  final DateTime time;
  final double temperatureC;
  final double? apparentTemperatureC;
  final double? dewPointC;
  final int? humidity;
  final int? weatherCode;
  final bool isDay;
  final double? windSpeedKmh;
  final double? windDirectionDeg;
  final double? windGustsKmh;
  final double? pressureHpa;
  final double? visibilityMeters;
  final double? uvIndex;
  final double? cloudCover;
  final double? precipitationMm;
  final double? snowfallCm;

  double get feelsLikeC => apparentTemperatureC ?? temperatureC;

  double? get visibilityKm =>
      visibilityMeters == null ? null : visibilityMeters! / 1000;

  WeatherCondition get condition => WeatherCondition.forDisplay(
    WeatherCondition.fromWmo(weatherCode),
    isDay: isDay,
  );

  /// Raw WMO condition before night normalisation.
  WeatherCondition get rawCondition => WeatherCondition.fromWmo(weatherCode);

  double get precipitationIntensity => wmoPrecipitationIntensity(weatherCode);

  Map<String, dynamic> toJson() => {
    'time': time.toIso8601String(),
    'temperature_2m': temperatureC,
    'apparent_temperature': apparentTemperatureC,
    'dew_point_2m': dewPointC,
    'relative_humidity_2m': humidity,
    'weather_code': weatherCode,
    'is_day': isDay ? 1 : 0,
    'wind_speed_10m': windSpeedKmh,
    'wind_direction_10m': windDirectionDeg,
    'wind_gusts_10m': windGustsKmh,
    'pressure_msl': pressureHpa,
    'visibility': visibilityMeters,
    'uv_index': uvIndex,
    'cloud_cover': cloudCover,
    'precipitation': precipitationMm,
    'snowfall': snowfallCm,
  };
}

/// One hour of the forecast.
@immutable
class HourlyForecast {
  const HourlyForecast({
    required this.time,
    required this.temperatureC,
    this.weatherCode,
    this.isDay = true,
    this.precipitationProbability,
    this.visibilityMeters,
    this.humidity,
    this.windSpeedKmh,
  });

  final DateTime time;
  final double temperatureC;
  final int? weatherCode;
  final bool isDay;
  final int? precipitationProbability;
  final double? visibilityMeters;
  final int? humidity;
  final double? windSpeedKmh;

  WeatherCondition get condition => WeatherCondition.forDisplay(
    WeatherCondition.fromWmo(weatherCode),
    isDay: isDay,
  );

  Map<String, dynamic> toJson() => {
    'time': time.toIso8601String(),
    'temperature_2m': temperatureC,
    'weather_code': weatherCode,
    'is_day': isDay ? 1 : 0,
    'precipitation_probability': precipitationProbability,
    'visibility': visibilityMeters,
    'relative_humidity_2m': humidity,
    'wind_speed_10m': windSpeedKmh,
  };
}

/// One day of the forecast.
@immutable
class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.minC,
    required this.maxC,
    this.weatherCode,
    this.sunrise,
    this.sunset,
    this.uvIndexMax,
    this.precipitationProbabilityMax,
  });

  /// Local date at midnight.
  final DateTime date;
  final double minC;
  final double maxC;
  final int? weatherCode;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double? uvIndexMax;
  final int? precipitationProbabilityMax;

  WeatherCondition get condition => WeatherCondition.fromWmo(weatherCode);

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'temperature_2m_min': minC,
    'temperature_2m_max': maxC,
    'weather_code': weatherCode,
    'sunrise': sunrise?.toIso8601String(),
    'sunset': sunset?.toIso8601String(),
    'uv_index_max': uvIndexMax,
    'precipitation_probability_max': precipitationProbabilityMax,
  };
}

/// Complete weather bundle for one place at one moment.
@immutable
class WeatherReport {
  const WeatherReport({
    required this.place,
    required this.fetchedAt,
    required this.current,
    required this.hourly,
    required this.daily,
    this.timezone,
    this.utcOffsetSeconds = 0,
  });

  final Place place;
  final DateTime fetchedAt;
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final String? timezone;
  final int utcOffsetSeconds;

  /// Hourly entries from the current hour onward (falls back to the list start).
  List<HourlyForecast> upcomingHours({int count = 8}) {
    final start = DateTime(
      current.time.year,
      current.time.month,
      current.time.day,
      current.time.hour,
    );
    final upcoming = hourly
        .where((h) => !h.time.isBefore(start))
        .take(count)
        .toList();
    return upcoming.isEmpty ? hourly.take(count).toList() : upcoming;
  }

  List<HourlyForecast> hoursForDay(DateTime day) =>
      hourly.where((h) => isSameDate(h.time, day)).toList();

  /// Today's daily entry when present, otherwise the first day.
  DailyForecast? get today {
    for (final day in daily) {
      if (isSameDate(day.date, current.time)) return day;
    }
    return daily.isEmpty ? null : daily.first;
  }

  /// Date used to anchor "today" in lists (API local date).
  DateTime get localDate =>
      DateTime(current.time.year, current.time.month, current.time.day);

  Map<String, dynamic> toJson() => {
    'place': place.toJson(),
    'fetched_at': fetchedAt.toIso8601String(),
    'timezone': timezone,
    'utc_offset_seconds': utcOffsetSeconds,
    'current': current.toJson(),
    'hourly': hourly.map((h) => h.toJson()).toList(),
    'daily': daily.map((d) => d.toJson()).toList(),
  };
}
