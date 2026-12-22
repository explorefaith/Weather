import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../domain/models/place.dart';
import 'weather_api_exception.dart';

/// Place name resolved from coordinates.
typedef ReverseGeocode = ({
  String? name,
  String? admin1,
  String? country,
  String? countryCode,
});

/// Thin HTTP client for the Open-Meteo forecast and geocoding APIs.
///
/// Endpoints (no API key required):
/// * Forecast:  https://api.open-meteo.com/v1/forecast
/// * Geocoding: https://geocoding-api.open-meteo.com/v1/search
/// * Reverse geocoding (optional label): https://api.bigdatacloud.net/data/reverse-geocode-client
class OpenMeteoClient {
  OpenMeteoClient({
    required http.Client httpClient,
    Uri? forecastBase,
    Uri? geocodingBase,
    Uri? reverseGeocodeBase,
    this.timeout = const Duration(seconds: 12),
  }) : _http = httpClient,
       _forecastBase =
           forecastBase ?? Uri.parse('https://api.open-meteo.com/v1/forecast'),
       _geocodingBase =
           geocodingBase ??
           Uri.parse('https://geocoding-api.open-meteo.com/v1/search'),
       _reverseBase =
           reverseGeocodeBase ??
           Uri.parse(
             'https://api.bigdatacloud.net/data/reverse-geocode-client',
           );

  final http.Client _http;
  final Uri _forecastBase;
  final Uri _geocodingBase;
  final Uri _reverseBase;
  final Duration timeout;

  static final String _currentFields = [
    'temperature_2m',
    'relative_humidity_2m',
    'apparent_temperature',
    'is_day',
    'precipitation',
    'rain',
    'snowfall',
    'weather_code',
    'cloud_cover',
    'pressure_msl',
    'wind_speed_10m',
    'wind_direction_10m',
    'wind_gusts_10m',
    'visibility',
    'dew_point_2m',
    'uv_index',
  ].join(',');

  static final String _hourlyFields = [
    'temperature_2m',
    'weather_code',
    'precipitation_probability',
    'is_day',
    'visibility',
    'relative_humidity_2m',
    'wind_speed_10m',
  ].join(',');

  static final String _dailyFields = [
    'weather_code',
    'temperature_2m_max',
    'temperature_2m_min',
    'sunrise',
    'sunset',
    'uv_index_max',
    'precipitation_probability_max',
  ].join(',');

  /// Fetches current, hourly and daily weather for a coordinate.
  /// All times in the response use the location's local time (`timezone=auto`).
  Future<Map<String, dynamic>> fetchForecast({
    required double latitude,
    required double longitude,
  }) async {
    final uri = _forecastBase.replace(
      queryParameters: {
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current': _currentFields,
        'hourly': _hourlyFields,
        'daily': _dailyFields,
        'timezone': 'auto',
        'forecast_days': '7',
      },
    );
    return _getJsonObject(uri);
  }

  /// Searches places by name. Returns an empty list when nothing matches.
  Future<List<Place>> searchPlaces(
    String query, {
    int count = 8,
    String language = 'en',
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final uri = _geocodingBase.replace(
      queryParameters: {
        'name': trimmed,
        'count': '$count',
        'language': language,
        'format': 'json',
      },
    );
    final json = await _getJsonObject(uri);
    final rawResults = json['results'];
    if (rawResults is! List) return const [];
    final places = <Place>[];
    for (final raw in rawResults) {
      if (raw is! Map) continue;
      final place = Place.fromJson(Map<String, dynamic>.from(raw));
      if (place != null && place.name.isNotEmpty) places.add(place);
    }
    return places;
  }

  /// Best-effort human readable name for a coordinate. Returns null on failure;
  /// callers fall back to a generic "My location" label.
  Future<ReverseGeocode?> reverseGeocodeName({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = _reverseBase.replace(
        queryParameters: {
          'latitude': latitude.toStringAsFixed(4),
          'longitude': longitude.toStringAsFixed(4),
          'localityLanguage': 'en',
        },
      );
      final json = await _getJsonObject(uri);
      String? pick(List<String> keys) {
        for (final key in keys) {
          final value = json[key];
          if (value is String && value.trim().isNotEmpty) return value.trim();
        }
        return null;
      }

      final name = pick(['city', 'locality', 'principalSubdivision']);
      if (name == null) return null;
      return (
        name: name,
        admin1: pick(['principalSubdivision']),
        country: pick(['countryName']),
        countryCode: pick(['countryCode']),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _getJsonObject(Uri uri) async {
    http.Response response;
    try {
      response = await _http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw const WeatherApiException(ApiErrorKind.timeout);
    } on SocketException catch (error) {
      throw WeatherApiException(ApiErrorKind.network, message: error.message);
    } on http.ClientException catch (error) {
      throw WeatherApiException(ApiErrorKind.network, message: error.message);
    } on HandshakeException catch (error) {
      throw WeatherApiException(ApiErrorKind.network, message: error.message);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw WeatherApiException(
        ApiErrorKind.server,
        statusCode: response.statusCode,
      );
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const WeatherApiException(
          ApiErrorKind.format,
          message: 'Expected a JSON object',
        );
      }
      return Map<String, dynamic>.from(decoded);
    } on FormatException catch (error) {
      throw WeatherApiException(ApiErrorKind.format, message: error.message);
    }
  }
}
