import '../core/utils/day_period.dart';
import '../core/utils/wmo.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/weather_report.dart';
import 'atmosphere.dart';
import 'atmosphere_resolver.dart';

/// Resolves the scene for a [WeatherReport], applying the user's display mode.
///
/// Uses the place's local time (from the API response) together with the
/// report's sunrise / sunset and `is_day` flag.
Atmosphere atmosphereForReport(WeatherReport report, DisplayMode mode) {
  final current = report.current;
  final today = report.today;
  final period = resolveDayPeriod(
    localTime: current.time,
    sunrise: today?.sunrise,
    sunset: today?.sunset,
  );
  final base = AtmosphereResolver.resolve(
    condition: current.rawCondition,
    period: period,
    precipitationIntensity: current.precipitationIntensity,
    isDay: current.isDay,
  );
  return mode == DisplayMode.light ? AtmosphereResolver.soften(base) : base;
}

/// Calm fallback scene used while no report is available yet.
Atmosphere placeholderAtmosphere({
  required DisplayMode mode,
  DateTime? localTime,
}) {
  final base = AtmosphereResolver.resolve(
    condition: WeatherCondition.partlyCloudy,
    period: resolveDayPeriod(localTime: localTime ?? DateTime.now()),
  );
  return mode == DisplayMode.light ? AtmosphereResolver.soften(base) : base;
}
