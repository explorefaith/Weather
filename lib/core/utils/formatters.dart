import 'package:intl/intl.dart';

import 'temperature.dart';

// Default (en_US) locale data ships with intl, so no initialisation is needed.
final DateFormat _hourFormat = DateFormat('h');
final DateFormat _ampmFormat = DateFormat('a');
final DateFormat _clockFormat = DateFormat('h:mm a');
final DateFormat _dayFormat = DateFormat('EEE');
final DateFormat _dateFormat = DateFormat('d MMM');

/// `10AM`
String formatHourLabel(DateTime time) =>
    '${_hourFormat.format(time)}${_ampmFormat.format(time)}';

/// `5:32 AM`
String formatClock(DateTime time) => _clockFormat.format(time);

/// `Tue`
String formatWeekday(DateTime date) => _dayFormat.format(date);

/// `24 Dec`
String formatShortDate(DateTime date) => _dateFormat.format(date);

bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isSameHour(DateTime a, DateTime b) => isSameDate(a, b) && a.hour == b.hour;

/// Visibility in kilometres: `<1 km`, `5.9 km`, `10 km`.
String formatVisibility(double? meters) {
  if (meters == null || meters.isNaN || meters < 0) return '—';
  final km = meters / 1000;
  if (km < 1) return '<1 km';
  if (km >= 10) return '${km.round()} km';
  return '${km.toStringAsFixed(1)} km';
}

double windValue(double? kmh, TemperatureUnit unit) {
  final value = kmh ?? 0;
  return unit == TemperatureUnit.celsius ? value : value * 0.621371;
}

String formatWindSpeed(double? kmh, TemperatureUnit unit) {
  if (kmh == null) return '—';
  return '${windValue(kmh, unit).round()}';
}

String windUnitLabel(TemperatureUnit unit) =>
    unit == TemperatureUnit.celsius ? 'km/h' : 'mph';

String formatPressure(double? hpa) => hpa == null ? '—' : '${hpa.round()} hPa';

String formatUv(double? uv) => uv == null ? '—' : uv.toStringAsFixed(1);

String formatPercent(num? value) => value == null ? '—' : '${value.round()}%';

String formatPrecip(double? mm) =>
    mm == null ? '—' : '${mm.toStringAsFixed(1)} mm';

String formatDewPoint(double? celsius, TemperatureUnit unit) =>
    celsius == null ? '—' : formatTemp(celsius, unit);

/// 8-point compass: `N`, `NE`, `E`, …
String compassPoint(double? degrees) {
  if (degrees == null) return 'N';
  const points = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final index = (((degrees % 360) + 360) % 360 / 45).round() % 8;
  return points[index];
}

/// UV band localisation key.
String uvBandKey(double? uv) {
  if (uv == null) return 'uv.unknown';
  if (uv < 3) return 'uv.low';
  if (uv < 6) return 'uv.moderate';
  if (uv < 8) return 'uv.high';
  if (uv < 11) return 'uv.veryHigh';
  return 'uv.extreme';
}

/// Daylight duration: `10h 41m`.
String formatDaylight(DateTime sunrise, DateTime sunset) {
  var diff = sunset.difference(sunrise);
  if (diff.isNegative) diff = Duration.zero;
  final hours = diff.inHours;
  final minutes = diff.inMinutes % 60;
  return '${hours}h ${minutes}m';
}
