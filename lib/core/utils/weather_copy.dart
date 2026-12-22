import '../../l10n/app_strings.dart';
import 'formatters.dart';
import 'weather_alerts.dart';
import 'wmo.dart';

/// Localised condition label (`Sunny` style names come from the condition table).
String conditionLabel(WeatherCondition condition, AppStrings strings) =>
    strings(condition.labelKey);

/// Contextual one-line suggestion for the home card.
String conditionMessage(
  WeatherCondition condition, {
  required bool isDay,
  required AppStrings strings,
}) {
  if (condition == WeatherCondition.clear && !isDay) {
    return strings('msg.clearNight');
  }
  return strings(condition.messageKey);
}

/// Placeholder values for an alert body: rain hour / UV index.
Map<String, String> alertParams(WeatherAlert alert, AppStrings strings) {
  return {
    'time': alert.time == null
        ? strings('home.now')
        : formatHourLabel(alert.time!),
    'uv': alert.uv == null ? '—' : alert.uv!.toStringAsFixed(0),
  };
}
