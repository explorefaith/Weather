import '../../domain/models/weather_report.dart';
import 'wmo.dart';

/// Heads-up categories derived from today's forecast. Shown in-app when the
/// "Weather alerts" setting is on.
enum WeatherAlertKind { storm, snow, heat, fog, rain, air }

class WeatherAlert {
  const WeatherAlert({required this.kind, this.time, this.uv});

  final WeatherAlertKind kind;

  /// Hour of the expected rain, when relevant.
  final DateTime? time;

  /// Peak UV index of the day, when relevant.
  final double? uv;

  String get titleKey => 'alert.${kind.name}.title';
  String get bodyKey => 'alert.${kind.name}.body';
}

/// Derives at most one alert from the report. Returns null when nothing
/// noteworthy is expected.
WeatherAlert? deriveWeatherAlert(WeatherReport report) {
  final today = report.today;
  if (today == null) return null;
  final code = today.weatherCode;
  final condition = WeatherCondition.fromWmo(code);

  if (condition.isThunder) {
    return const WeatherAlert(kind: WeatherAlertKind.storm);
  }
  if (condition.isSnow) {
    return const WeatherAlert(kind: WeatherAlertKind.snow);
  }

  final rainChance = today.precipitationProbabilityMax;
  final rainy = condition.isRain && code != 51 && code != 53 && code != 56;
  if (rainy || (rainChance != null && rainChance >= 70)) {
    final hour = _wettestHour(report);
    return WeatherAlert(kind: WeatherAlertKind.rain, time: hour?.time);
  }

  final uvMax = today.uvIndexMax;
  if (uvMax != null && uvMax >= 8) {
    return WeatherAlert(kind: WeatherAlertKind.heat, uv: uvMax);
  }

  if (condition.isFoggy) {
    return const WeatherAlert(kind: WeatherAlertKind.fog);
  }

  if (_hasSharpChange(report)) {
    return const WeatherAlert(kind: WeatherAlertKind.air);
  }
  return null;
}

HourlyForecast? _wettestHour(WeatherReport report) {
  final upcoming = report.upcomingHours(count: 12);
  HourlyForecast? best;
  var bestScore = -1;
  for (final hour in upcoming) {
    final chance = hour.precipitationProbability ?? 0;
    final wet = hour.condition.isWet ? 40 : 0;
    final score = chance + wet;
    if (score > bestScore) {
      bestScore = score;
      best = hour;
    }
  }
  return bestScore >= 40 ? best : null;
}

bool _hasSharpChange(WeatherReport report) {
  final upcoming = report.upcomingHours(count: 8);
  if (upcoming.length < 3) return false;
  var min = double.infinity;
  var max = double.negativeInfinity;
  for (final hour in upcoming) {
    if (hour.temperatureC < min) min = hour.temperatureC;
    if (hour.temperatureC > max) max = hour.temperatureC;
  }
  return max - min >= 9;
}
