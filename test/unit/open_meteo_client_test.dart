import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_app/data/api/open_meteo_client.dart';
import 'package:weather_app/data/api/weather_api_exception.dart';

import '../support/test_data.dart';

void main() {
  group('OpenMeteoClient.fetchForecast', () {
    test(
      'requests the documented variables with timezone=auto and 7 days',
      () async {
        Uri? requested;
        final client = OpenMeteoClient(
          httpClient: MockClient((request) async {
            requested = request.url;
            return http.Response(jsonEncode(forecastJson()), 200);
          }),
        );
        await client.fetchForecast(latitude: 23.8103, longitude: 90.4125);

        expect(requested, isNotNull);
        expect(requested!.path, '/v1/forecast');
        final q = requested!.queryParameters;
        expect(q['latitude'], '23.8103');
        expect(q['longitude'], '90.4125');
        expect(q['timezone'], 'auto');
        expect(q['forecast_days'], '7');
        final current = q['current']!.split(',');
        for (final field in [
          'temperature_2m',
          'apparent_temperature',
          'relative_humidity_2m',
          'is_day',
          'weather_code',
          'visibility',
          'wind_speed_10m',
          'wind_direction_10m',
          'wind_gusts_10m',
          'pressure_msl',
          'cloud_cover',
          'uv_index',
          'dew_point_2m',
          'precipitation',
          'snowfall',
        ]) {
          expect(current, contains(field));
        }
        final hourly = q['hourly']!.split(',');
        for (final field in [
          'temperature_2m',
          'weather_code',
          'precipitation_probability',
          'is_day',
          'visibility',
        ]) {
          expect(hourly, contains(field));
        }
        final daily = q['daily']!.split(',');
        for (final field in [
          'weather_code',
          'temperature_2m_max',
          'temperature_2m_min',
          'sunrise',
          'sunset',
          'uv_index_max',
          'precipitation_probability_max',
        ]) {
          expect(daily, contains(field));
        }
      },
    );

    test('maps server errors to a server exception with status code', () async {
      for (final status in [400, 404, 429, 500, 503]) {
        final client = OpenMeteoClient(
          httpClient: MockClient(
            (_) async => http.Response('{"error":true,"reason":"bad"}', status),
          ),
        );
        await expectLater(
          client.fetchForecast(latitude: 1, longitude: 2),
          throwsA(
            isA<WeatherApiException>()
                .having((e) => e.kind, 'kind', ApiErrorKind.server)
                .having((e) => e.statusCode, 'status', status),
          ),
        );
      }
    });

    test('maps malformed or unexpected bodies to a format exception', () async {
      for (final body in ['<html>not json</html>', '[1,2,3]', '"text"']) {
        final client = OpenMeteoClient(
          httpClient: MockClient((_) async => http.Response(body, 200)),
        );
        await expectLater(
          client.fetchForecast(latitude: 1, longitude: 2),
          throwsA(
            isA<WeatherApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.format,
            ),
          ),
          reason: body,
        );
      }
    });

    test('maps slow responses to a timeout exception', () async {
      final client = OpenMeteoClient(
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return http.Response('{}', 200);
        }),
        timeout: const Duration(milliseconds: 30),
      );
      await expectLater(
        client.fetchForecast(latitude: 1, longitude: 2),
        throwsA(
          isA<WeatherApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.timeout,
          ),
        ),
      );
    });

    test('maps connection failures to a network exception', () async {
      final client = OpenMeteoClient(
        httpClient: MockClient(
          (_) async => throw http.ClientException('Failed host lookup'),
        ),
      );
      await expectLater(
        client.fetchForecast(latitude: 1, longitude: 2),
        throwsA(
          isA<WeatherApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.network,
          ),
        ),
      );
    });
  });

  group('OpenMeteoClient.searchPlaces', () {
    test('builds the geocoding query and parses results', () async {
      Uri? requested;
      final client = OpenMeteoClient(
        httpClient: MockClient((request) async {
          requested = request.url;
          return http.Response(
            jsonEncode({
              'results': [
                placeJson(london),
                {'bad': 'entry'},
                placeJson(tokyo),
              ],
            }),
            200,
          );
        }),
      );
      final results = await client.searchPlaces('  Lon ');

      expect(requested!.host, 'geocoding-api.open-meteo.com');
      expect(requested!.queryParameters['name'], 'Lon');
      expect(requested!.queryParameters['count'], '8');
      expect(requested!.queryParameters['format'], 'json');
      expect(results.map((p) => p.name), ['London', 'Tokyo']);
      expect(results.first.countryCode, 'GB');
    });

    test('returns an empty list when the API reports no results', () async {
      final client = OpenMeteoClient(
        httpClient: MockClient(
          (_) async => http.Response('{"generationtime_ms":0.1}', 200),
        ),
      );
      expect(await client.searchPlaces('Atlantiszzz'), isEmpty);
    });

    test('blank queries never hit the network', () async {
      var calls = 0;
      final client = OpenMeteoClient(
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('{}', 200);
        }),
      );
      expect(await client.searchPlaces('   '), isEmpty);
      expect(calls, 0);
    });

    test('search errors are reported as exceptions', () async {
      final client = OpenMeteoClient(
        httpClient: MockClient((_) async => http.Response('nope', 502)),
      );
      await expectLater(
        client.searchPlaces('London'),
        throwsA(isA<WeatherApiException>()),
      );
    });
  });

  group('OpenMeteoClient.reverseGeocodeName', () {
    test('returns a label on success', () async {
      final client = OpenMeteoClient(
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'city': 'Austin',
              'principalSubdivision': 'Texas',
              'countryName': 'United States',
              'countryCode': 'US',
            }),
            200,
          ),
        ),
      );
      final label = await client.reverseGeocodeName(
        latitude: 30.26,
        longitude: -97.74,
      );
      expect(label?.name, 'Austin');
      expect(label?.admin1, 'Texas');
      expect(label?.country, 'United States');
      expect(label?.countryCode, 'US');
    });

    test('falls back to locality when city is missing', () async {
      final client = OpenMeteoClient(
        httpClient: MockClient(
          (_) async => http.Response(jsonEncode({'locality': 'Uttara'}), 200),
        ),
      );
      expect(
        (await client.reverseGeocodeName(
          latitude: 23.8,
          longitude: 90.4,
        ))?.name,
        'Uttara',
      );
    });

    test(
      'returns null on failure so the caller can use a generic label',
      () async {
        final client = OpenMeteoClient(
          httpClient: MockClient((_) async => http.Response('error', 500)),
        );
        expect(
          await client.reverseGeocodeName(latitude: 0, longitude: 0),
          isNull,
        );
        final empty = OpenMeteoClient(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
        );
        expect(
          await empty.reverseGeocodeName(latitude: 0, longitude: 0),
          isNull,
        );
      },
    );
  });
}
