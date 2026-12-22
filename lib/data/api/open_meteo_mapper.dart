import '../../domain/models/place.dart';
import '../../domain/models/weather_report.dart';
import 'weather_api_exception.dart';

/// Maps raw Open-Meteo JSON into strongly typed models.
///
/// * Required fields that are missing or invalid raise [WeatherApiException] with
///   [ApiErrorKind.format]; no weather data is invented.
/// * Optional fields that are missing stay `null` so the UI can show `—`.
abstract final class OpenMeteoMapper {
  static WeatherReport parseForecast(
    Map<String, dynamic> json, {
    required Place place,
    required DateTime fetchedAt,
  }) {
    final currentRaw = json['current'];
    if (currentRaw is! Map) {
      throw const WeatherApiException(
        ApiErrorKind.format,
        message: 'Missing "current" block',
      );
    }
    final current = _parseCurrent(Map<String, dynamic>.from(currentRaw));

    return WeatherReport(
      place: place,
      fetchedAt: fetchedAt,
      current: current,
      hourly: _parseHourly(json['hourly']),
      daily: _parseDaily(json['daily']),
      timezone: json['timezone'] is String
          ? json['timezone'] as String
          : place.timezone,
      utcOffsetSeconds: _asInt(json['utc_offset_seconds']) ?? 0,
    );
  }

  /// Reads a report written by [WeatherReport.toJson] (cache path).
  static WeatherReport? parseCached(Object? rawJson, {required Place place}) {
    try {
      if (rawJson is! Map) return null;
      final map = Map<String, dynamic>.from(rawJson);
      final currentRaw = map['current'];
      if (currentRaw is! Map) return null;
      final fetchedAt = _asDate(map['fetched_at']);
      final current = _parseCurrent(Map<String, dynamic>.from(currentRaw));
      if (fetchedAt == null) return null;
      return WeatherReport(
        place: place,
        fetchedAt: fetchedAt,
        current: current,
        hourly: _parseCachedHourly(map['hourly']),
        daily: _parseCachedDaily(map['daily']),
        timezone: map['timezone'] as String?,
        utcOffsetSeconds: _asInt(map['utc_offset_seconds']) ?? 0,
      );
    } on WeatherApiException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static CurrentWeather _parseCurrent(Map<String, dynamic> raw) {
    final temperature = _asDouble(raw['temperature_2m']);
    final time = _asDate(raw['time']);
    if (temperature == null || time == null || !temperature.isFinite) {
      throw const WeatherApiException(
        ApiErrorKind.format,
        message: 'Current temperature or time is missing',
      );
    }
    final isDayFlag = _asInt(raw['is_day']);
    return CurrentWeather(
      time: time,
      temperatureC: temperature,
      apparentTemperatureC: _finite(raw['apparent_temperature']),
      dewPointC: _finite(raw['dew_point_2m']),
      humidity: _asInt(raw['relative_humidity_2m']),
      weatherCode: _asInt(raw['weather_code']),
      isDay: isDayFlag == null
          ? (time.hour >= 6 && time.hour < 18)
          : isDayFlag != 0,
      windSpeedKmh: _finite(raw['wind_speed_10m']),
      windDirectionDeg: _finite(raw['wind_direction_10m']),
      windGustsKmh: _finite(raw['wind_gusts_10m']),
      pressureHpa: _finite(raw['pressure_msl']),
      visibilityMeters: _finite(raw['visibility']),
      uvIndex: _finite(raw['uv_index']),
      cloudCover: _finite(raw['cloud_cover']),
      precipitationMm: _finite(raw['precipitation']),
      snowfallCm: _finite(raw['snowfall']),
    );
  }

  static List<HourlyForecast> _parseHourly(Object? block) {
    if (block is! Map) return const [];
    final times = block['time'];
    if (times is! List) return const [];
    final temps = _asList(block['temperature_2m']);
    final codes = _asList(block['weather_code']);
    final isDay = _asList(block['is_day']);
    final precip = _asList(block['precipitation_probability']);
    final visibility = _asList(block['visibility']);
    final humidity = _asList(block['relative_humidity_2m']);
    final wind = _asList(block['wind_speed_10m']);

    final result = <HourlyForecast>[];
    for (var i = 0; i < times.length; i++) {
      final time = _asDate(times[i]);
      final temp = i < temps.length ? _finite(temps[i]) : null;
      if (time == null || temp == null) continue;
      final dayFlag = _intAt(isDay, i);
      result.add(
        HourlyForecast(
          time: time,
          temperatureC: temp,
          weatherCode: _intAt(codes, i),
          isDay: dayFlag == null
              ? (time.hour >= 6 && time.hour < 18)
              : dayFlag != 0,
          precipitationProbability: _intAt(precip, i),
          visibilityMeters: _finiteAt(visibility, i),
          humidity: _intAt(humidity, i),
          windSpeedKmh: _finiteAt(wind, i),
        ),
      );
    }
    return result;
  }

  static List<DailyForecast> _parseDaily(Object? block) {
    if (block is! Map) return const [];
    final times = block['time'];
    if (times is! List) return const [];
    final maxes = _asList(block['temperature_2m_max']);
    final mins = _asList(block['temperature_2m_min']);
    final codes = _asList(block['weather_code']);
    final sunrises = _asList(block['sunrise']);
    final sunsets = _asList(block['sunset']);
    final uvs = _asList(block['uv_index_max']);
    final precip = _asList(block['precipitation_probability_max']);

    final result = <DailyForecast>[];
    for (var i = 0; i < times.length; i++) {
      final date = _asDate(times[i]);
      final max = _finiteAt(maxes, i);
      final min = _finiteAt(mins, i);
      if (date == null || max == null || min == null) continue;
      result.add(
        DailyForecast(
          date: DateTime(date.year, date.month, date.day),
          minC: min < max ? min : max,
          maxC: max < min ? min : max,
          weatherCode: _intAt(codes, i),
          sunrise: _dateAt(sunrises, i),
          sunset: _dateAt(sunsets, i),
          uvIndexMax: _finiteAt(uvs, i),
          precipitationProbabilityMax: _intAt(precip, i),
        ),
      );
    }
    return result;
  }

  /// Hourly entries stored by [WeatherReport.toJson] (list of flat maps).
  static List<HourlyForecast> _parseCachedHourly(Object? raw) {
    if (raw is! List) return const [];
    final result = <HourlyForecast>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final time = _asDate(entry['time']);
      final temp = _finite(entry['temperature_2m']);
      if (time == null || temp == null) continue;
      final dayFlag = _asInt(entry['is_day']);
      result.add(
        HourlyForecast(
          time: time,
          temperatureC: temp,
          weatherCode: _asInt(entry['weather_code']),
          isDay: dayFlag == null
              ? (time.hour >= 6 && time.hour < 18)
              : dayFlag != 0,
          precipitationProbability: _asInt(entry['precipitation_probability']),
          visibilityMeters: _finite(entry['visibility']),
          humidity: _asInt(entry['relative_humidity_2m']),
          windSpeedKmh: _finite(entry['wind_speed_10m']),
        ),
      );
    }
    return result;
  }

  /// Daily entries stored by [WeatherReport.toJson].
  static List<DailyForecast> _parseCachedDaily(Object? raw) {
    if (raw is! List) return const [];
    final result = <DailyForecast>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final date = _asDate(entry['date']);
      final min = _finite(entry['temperature_2m_min']);
      final max = _finite(entry['temperature_2m_max']);
      if (date == null || min == null || max == null) continue;
      result.add(
        DailyForecast(
          date: DateTime(date.year, date.month, date.day),
          minC: min < max ? min : max,
          maxC: max < min ? min : max,
          weatherCode: _asInt(entry['weather_code']),
          sunrise: _asDate(entry['sunrise']),
          sunset: _asDate(entry['sunset']),
          uvIndexMax: _finite(entry['uv_index_max']),
          precipitationProbabilityMax: _asInt(
            entry['precipitation_probability_max'],
          ),
        ),
      );
    }
    return result;
  }

  static List<Object?> _asList(Object? value) =>
      value is List ? value : const [];

  static double? _finite(Object? value) {
    final number = _asDouble(value);
    if (number == null || !number.isFinite) return null;
    return number;
  }

  static double? _finiteAt(List<Object?> list, int index) =>
      index < list.length ? _finite(list[index]) : null;

  static int? _intAt(List<Object?> list, int index) =>
      index < list.length ? _asInt(list[index]) : null;

  static DateTime? _dateAt(List<Object?> list, int index) =>
      index < list.length ? _asDate(list[index]) : null;

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.isFinite ? value.round() : null;
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime? _asDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}
