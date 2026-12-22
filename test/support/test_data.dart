import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_app/domain/models/place.dart';
import 'package:weather_app/services/location_service.dart';

const Place dhaka = Place(
  name: 'Dhaka',
  latitude: 23.8103,
  longitude: 90.4125,
  admin1: 'Dhaka Division',
  country: 'Bangladesh',
  countryCode: 'BD',
  timezone: 'Asia/Dhaka',
);

const Place london = Place(
  name: 'London',
  latitude: 51.5074,
  longitude: -0.1278,
  admin1: 'England',
  country: 'United Kingdom',
  countryCode: 'GB',
  timezone: 'Europe/London',
);

const Place tokyo = Place(
  name: 'Tokyo',
  latitude: 35.6762,
  longitude: 139.6503,
  admin1: 'Tokyo',
  country: 'Japan',
  countryCode: 'JP',
  timezone: 'Asia/Tokyo',
);

const Place newYork = Place(
  name: 'New York',
  latitude: 40.7128,
  longitude: -74.006,
  admin1: 'New York',
  country: 'United States',
  countryCode: 'US',
  timezone: 'America/New_York',
);

String _two(int v) => v.toString().padLeft(2, '0');

String isoMinute(DateTime t) =>
    '${t.year}-${_two(t.month)}-${_two(t.day)}T${_two(t.hour)}:${_two(t.minute)}';

String isoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// Builds an Open-Meteo shaped forecast payload. Shape mirrors the live API:
/// `current`, `hourly.*[]` and `daily.*[]` blocks with parallel arrays.
Map<String, dynamic> forecastJson({
  double temp = 32,
  double feels = 34,
  int code = 0,
  int isDay = 1,
  int humidity = 45,
  double wind = 12,
  double? visibility = 10000,
  double? uv = 0.7,
  double? pressure = 1012,
  double? cloud = 12,
  double? precip = 0,
  double? snow = 0,
  double? dewPoint = 22,
  double? windDir = 180,
  double? gusts = 18,
  String start = '2026-06-15T10:00',
  String date = '2026-06-15',
  String sunriseTime = '05:32',
  String sunsetTime = '18:21',
  List<int>? hourlyCodes,
  int? precipProb = 10,
  double dailyMin = 28,
  double dailyMax = 34,
  double? uvMax = 5.2,
}) {
  final startDt = DateTime.parse(start);
  final times = <String>[];
  final temps = <double>[];
  final codes = <int>[];
  final dayFlags = <int>[];
  final probs = <int?>[];
  final vis = <double?>[];
  final hum = <int>[];
  final winds = <double>[];
  for (var i = 0; i < 24 * 7; i++) {
    final t = startDt.add(Duration(hours: i));
    times.add(isoMinute(t));
    temps.add(temp + (i % 5));
    codes.add(
      hourlyCodes != null && i < hourlyCodes.length ? hourlyCodes[i] : code,
    );
    dayFlags.add(t.hour >= 6 && t.hour < 18 ? 1 : 0);
    probs.add(precipProb);
    vis.add(visibility);
    hum.add(humidity);
    winds.add(wind);
  }
  final dayDates = <String>[];
  final maxes = <double>[];
  final mins = <double>[];
  final dayCodes = <int>[];
  final sunrises = <String>[];
  final sunsets = <String>[];
  final uvMaxes = <double?>[];
  final pMax = <int?>[];
  final base = DateTime.parse('${date}T00:00');
  for (var d = 0; d < 7; d++) {
    final day = base.add(Duration(days: d));
    final dateText = isoDate(day);
    dayDates.add(dateText);
    maxes.add(dailyMax);
    mins.add(dailyMin);
    dayCodes.add(code);
    sunrises.add('${dateText}T$sunriseTime');
    sunsets.add('${dateText}T$sunsetTime');
    uvMaxes.add(uvMax);
    pMax.add(precipProb);
  }
  return {
    'latitude': 23.8,
    'longitude': 90.41,
    'generationtime_ms': 0.2,
    'utc_offset_seconds': 21600,
    'timezone': 'Asia/Dhaka',
    'timezone_abbreviation': '+06',
    'current': {
      'time': isoMinute(startDt),
      'interval': 900,
      'temperature_2m': temp,
      'relative_humidity_2m': humidity,
      'apparent_temperature': feels,
      'is_day': isDay,
      'precipitation': precip,
      'rain': precip,
      'showers': 0.0,
      'snowfall': snow,
      'weather_code': code,
      'cloud_cover': cloud,
      'pressure_msl': pressure,
      'surface_pressure': pressure,
      'wind_speed_10m': wind,
      'wind_direction_10m': windDir,
      'wind_gusts_10m': gusts,
      'visibility': visibility,
      'dew_point_2m': dewPoint,
      'uv_index': uv,
    },
    'hourly': {
      'time': times,
      'temperature_2m': temps,
      'weather_code': codes,
      'precipitation_probability': probs,
      'is_day': dayFlags,
      'visibility': vis,
      'relative_humidity_2m': hum,
      'wind_speed_10m': winds,
    },
    'daily': {
      'time': dayDates,
      'weather_code': dayCodes,
      'temperature_2m_max': maxes,
      'temperature_2m_min': mins,
      'sunrise': sunrises,
      'sunset': sunsets,
      'uv_index_max': uvMaxes,
      'precipitation_probability_max': pMax,
    },
  };
}

Map<String, dynamic> placeJson(Place p) => {
  'id': (p.latitude * 1000).round(),
  'name': p.name,
  'latitude': p.latitude,
  'longitude': p.longitude,
  'country': p.country,
  'countryCode': p.countryCode,
  'admin1': p.admin1,
  'timezone': p.timezone,
};

/// Forecast payload matched to the requested coordinates so tests can switch
/// between cities and see different weather.
Map<String, dynamic> defaultForecastFor(Uri uri) {
  final lat = double.tryParse(uri.queryParameters['latitude'] ?? '') ?? 23.8103;
  final lon =
      double.tryParse(uri.queryParameters['longitude'] ?? '') ?? 90.4125;
  if (lat > 40 && lat < 60) {
    return forecastJson(
      temp: 18,
      feels: 17,
      code: 3,
      humidity: 78,
      wind: 10,
      dailyMin: 12,
      dailyMax: 20,
    );
  }
  if (lat > 30 && lat < 42 && lon < -60) {
    return forecastJson(
      temp: 26,
      feels: 27,
      code: 2,
      humidity: 60,
      wind: 14,
      dailyMin: 21,
      dailyMax: 30,
    );
  }
  if (lat > 30 && lat < 42 && lon > 100) {
    return forecastJson(
      temp: 29,
      feels: 31,
      code: 1,
      humidity: 70,
      wind: 9,
      dailyMin: 24,
      dailyMax: 31,
    );
  }
  return forecastJson();
}

/// Fake Open-Meteo backend for tests. Replaces the HTTP client completely.
class MockWeatherApi {
  bool failForecast = false;
  int forecastStatus = 500;
  int searchStatus = 200;
  int reverseStatus = 200;
  Duration delay = Duration.zero;
  int forecastCalls = 0;
  int searchCalls = 0;
  int reverseCalls = 0;
  Map<String, dynamic> Function(Uri uri) forecastBuilder = defaultForecastFor;
  List<Map<String, dynamic>> Function(String query)? searchBuilder;
  Map<String, dynamic>? reverseResult;

  late final http.Client client = MockClient(_handle);

  Future<http.Response> _handle(http.Request request) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final uri = request.url;
    if (uri.host.startsWith('geocoding-api')) {
      searchCalls++;
      if (searchStatus != 200) {
        return http.Response('{"error":true}', searchStatus);
      }
      final query = (uri.queryParameters['name'] ?? '').toLowerCase();
      final results = searchBuilder?.call(query) ?? _defaultSearch(query);
      return http.Response(
        jsonEncode(
          results.isEmpty ? {'generationtime_ms': 0.1} : {'results': results},
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (uri.host.contains('bigdatacloud')) {
      reverseCalls++;
      if (reverseStatus != 200) {
        return http.Response('{"error":true}', reverseStatus);
      }
      return http.Response(
        jsonEncode(
          reverseResult ??
              {
                'city': 'Austin',
                'principalSubdivision': 'Texas',
                'countryName': 'United States',
                'countryCode': 'US',
              },
        ),
        200,
      );
    }
    forecastCalls++;
    if (failForecast) {
      return http.Response(
        '{"error":true,"reason":"unavailable"}',
        forecastStatus,
      );
    }
    return http.Response(
      jsonEncode(forecastBuilder(uri)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  List<Map<String, dynamic>> _defaultSearch(String query) {
    final all = [
      placeJson(dhaka),
      placeJson(london),
      placeJson(tokyo),
      placeJson(newYork),
    ];
    return all
        .where((p) => (p['name'] as String).toLowerCase().startsWith(query))
        .toList();
  }
}

/// In-memory location service.
class FakeLocationService implements LocationService {
  FakeLocationService({
    this.check = LocationAccess.denied,
    this.request = LocationAccess.granted,
    this.point = const GeoPoint(latitude: 30.2672, longitude: -97.7431),
  });

  LocationAccess check;
  LocationAccess request;
  GeoPoint? point;
  int openSettingsCalls = 0;

  @override
  Future<LocationAccess> checkAccess() async => check;

  @override
  Future<LocationAccess> requestAccess() async {
    check = request;
    return request;
  }

  @override
  Future<GeoPoint?> currentPosition() async => point;

  @override
  Future<void> openSystemSettings() async {
    openSettingsCalls++;
  }
}
