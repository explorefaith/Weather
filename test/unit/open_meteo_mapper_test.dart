import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/wmo.dart';
import 'package:weather_app/data/api/open_meteo_mapper.dart';
import 'package:weather_app/data/api/weather_api_exception.dart';

import '../support/test_data.dart';

void main() {
  final fetchedAt = DateTime(2026, 6, 15, 10, 1);

  group('OpenMeteoMapper.parseForecast', () {
    test('maps current, hourly and daily blocks from a full payload', () {
      final report = OpenMeteoMapper.parseForecast(
        forecastJson(),
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      final current = report.current;

      expect(current.temperatureC, 32);
      expect(current.feelsLikeC, 34);
      expect(current.humidity, 45);
      expect(current.weatherCode, 0);
      expect(current.condition, WeatherCondition.clear);
      expect(current.isDay, isTrue);
      expect(current.visibilityMeters, 10000);
      expect(current.visibilityKm, 10);
      expect(current.windSpeedKmh, 12);
      expect(current.windDirectionDeg, 180);
      expect(current.windGustsKmh, 18);
      expect(current.pressureHpa, 1012);
      expect(current.uvIndex, 0.7);
      expect(current.cloudCover, 12);
      expect(current.precipitationMm, 0);
      expect(current.dewPointC, 22);
      expect(current.time, DateTime(2026, 6, 15, 10, 0));

      expect(report.hourly, hasLength(168));
      expect(report.daily, hasLength(7));
      expect(report.timezone, 'Asia/Dhaka');
      expect(report.utcOffsetSeconds, 21600);
      expect(report.place, dhaka);
      expect(report.fetchedAt, fetchedAt);

      final today = report.today!;
      expect(today.date, DateTime(2026, 6, 15));
      expect(today.maxC, 34);
      expect(today.minC, 28);
      expect(today.sunrise, DateTime(2026, 6, 15, 5, 32));
      expect(today.sunset, DateTime(2026, 6, 15, 18, 21));
      expect(today.uvIndexMax, 5.2);
      expect(today.precipitationProbabilityMax, 10);
    });

    test('upcomingHours starts at the current hour and honours the count', () {
      final report = OpenMeteoMapper.parseForecast(
        forecastJson(),
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      final hours = report.upcomingHours(count: 8);
      expect(hours, hasLength(8));
      expect(hours.first.time, DateTime(2026, 6, 15, 10, 0));
      expect(hours.last.time, DateTime(2026, 6, 15, 17, 0));
    });

    test('hoursForDay returns the 24 hours of the requested date', () {
      final report = OpenMeteoMapper.parseForecast(
        forecastJson(),
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      final hours = report.hoursForDay(DateTime(2026, 6, 16));
      expect(hours, hasLength(24));
      expect(hours.first.time, DateTime(2026, 6, 16, 0, 0));
    });

    test(
      'keeps missing optional fields as null instead of inventing values',
      () {
        final json = forecastJson();
        final current = json['current'] as Map<String, dynamic>;
        for (final key in [
          'apparent_temperature',
          'dew_point_2m',
          'relative_humidity_2m',
          'cloud_cover',
          'pressure_msl',
          'wind_speed_10m',
          'wind_direction_10m',
          'wind_gusts_10m',
          'visibility',
          'uv_index',
          'precipitation',
          'snowfall',
        ]) {
          current.remove(key);
        }
        final report = OpenMeteoMapper.parseForecast(
          json,
          place: dhaka,
          fetchedAt: fetchedAt,
        );
        final c = report.current;
        expect(c.apparentTemperatureC, isNull);
        expect(c.feelsLikeC, 32, reason: 'falls back to the air temperature');
        expect(c.dewPointC, isNull);
        expect(c.humidity, isNull);
        expect(c.cloudCover, isNull);
        expect(c.pressureHpa, isNull);
        expect(c.windSpeedKmh, isNull);
        expect(c.windDirectionDeg, isNull);
        expect(c.windGustsKmh, isNull);
        expect(c.visibilityMeters, isNull);
        expect(c.visibilityKm, isNull);
        expect(c.uvIndex, isNull);
        expect(c.precipitationMm, isNull);
        expect(c.snowfallCm, isNull);
      },
    );

    test(
      'missing weather_code becomes unknown instead of guessing a condition',
      () {
        final json = forecastJson(code: 0);
        (json['current'] as Map<String, dynamic>).remove('weather_code');
        (json['daily'] as Map<String, dynamic>)['weather_code'] =
            List<int?>.filled(7, null);
        final report = OpenMeteoMapper.parseForecast(
          json,
          place: dhaka,
          fetchedAt: fetchedAt,
        );
        expect(report.current.weatherCode, isNull);
        expect(report.current.condition, WeatherCondition.unknown);
        expect(report.today!.condition, WeatherCondition.unknown);
      },
    );

    test('unexpected weather codes are treated as unknown', () {
      final report = OpenMeteoMapper.parseForecast(
        forecastJson(code: 12345),
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      expect(report.current.condition, WeatherCondition.unknown);
    });

    test('night-time mainly clear is normalised to clear for display', () {
      final json = forecastJson(code: 1, isDay: 0, start: '2026-06-15T22:00');
      final report = OpenMeteoMapper.parseForecast(
        json,
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      expect(report.current.rawCondition, WeatherCondition.mainlyClear);
      expect(report.current.condition, WeatherCondition.clear);
      expect(report.current.isDay, isFalse);
    });

    test('derives is_day from the hour when the flag is missing', () {
      final dayJson = forecastJson(start: '2026-06-15T10:00');
      (dayJson['current'] as Map<String, dynamic>).remove('is_day');
      expect(
        OpenMeteoMapper.parseForecast(
          dayJson,
          place: dhaka,
          fetchedAt: fetchedAt,
        ).current.isDay,
        isTrue,
      );

      final nightJson = forecastJson(start: '2026-06-15T23:00');
      (nightJson['current'] as Map<String, dynamic>).remove('is_day');
      expect(
        OpenMeteoMapper.parseForecast(
          nightJson,
          place: dhaka,
          fetchedAt: fetchedAt,
        ).current.isDay,
        isFalse,
      );
    });

    test(
      'throws a format error when current temperature is missing or invalid',
      () {
        final missing = forecastJson();
        (missing['current'] as Map<String, dynamic>).remove('temperature_2m');
        expect(
          () => OpenMeteoMapper.parseForecast(
            missing,
            place: dhaka,
            fetchedAt: fetchedAt,
          ),
          throwsA(
            isA<WeatherApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.format,
            ),
          ),
        );

        for (final bad in <Object?>[
          null,
          'warm',
          double.nan,
          double.infinity,
        ]) {
          final json = forecastJson();
          (json['current'] as Map<String, dynamic>)['temperature_2m'] = bad;
          expect(
            () => OpenMeteoMapper.parseForecast(
              json,
              place: dhaka,
              fetchedAt: fetchedAt,
            ),
            throwsA(
              isA<WeatherApiException>().having(
                (e) => e.kind,
                'kind',
                ApiErrorKind.format,
              ),
            ),
            reason: 'temperature_2m = $bad',
          );
        }
      },
    );

    test(
      'throws a format error when the current block or its time is missing',
      () {
        final noCurrent = forecastJson()..remove('current');
        expect(
          () => OpenMeteoMapper.parseForecast(
            noCurrent,
            place: dhaka,
            fetchedAt: fetchedAt,
          ),
          throwsA(isA<WeatherApiException>()),
        );

        final badTime = forecastJson();
        (badTime['current'] as Map<String, dynamic>)['time'] = 'not-a-date';
        expect(
          () => OpenMeteoMapper.parseForecast(
            badTime,
            place: dhaka,
            fetchedAt: fetchedAt,
          ),
          throwsA(isA<WeatherApiException>()),
        );

        final currentNotMap = forecastJson();
        currentNotMap['current'] = 'oops';
        expect(
          () => OpenMeteoMapper.parseForecast(
            currentNotMap,
            place: dhaka,
            fetchedAt: fetchedAt,
          ),
          throwsA(isA<WeatherApiException>()),
        );
      },
    );

    test('skips hourly and daily entries with invalid values and survives missing blocks', () {
      final json = forecastJson();
      final hourly = json['hourly'] as Map<String, dynamic>;
      (hourly['temperature_2m'] as List<double>)[2] = double.nan;
      (hourly['time'] as List<String>)[3] = 'broken';
      final daily = json['daily'] as Map<String, dynamic>;
      daily['temperature_2m_max'] = <double?>[
        34.0,
        null,
        34.0,
        34.0,
        34.0,
        34.0,
        34.0,
      ];

      final report = OpenMeteoMapper.parseForecast(
        json,
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      expect(report.hourly.length, 166);
      expect(report.daily.length, 6);

      final noBlocks = forecastJson()
        ..remove('hourly')
        ..remove('daily');
      final minimal = OpenMeteoMapper.parseForecast(
        noBlocks,
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      expect(minimal.hourly, isEmpty);
      expect(minimal.daily, isEmpty);
      expect(minimal.today, isNull);
      expect(minimal.upcomingHours(), isEmpty);
      expect(minimal.current.temperatureC, 32);
    });

    test('tolerates swapped daily min/max values', () {
      final json = forecastJson();
      final daily = json['daily'] as Map<String, dynamic>;
      daily['temperature_2m_max'] = List<double>.filled(7, 10);
      daily['temperature_2m_min'] = List<double>.filled(7, 20);
      final report = OpenMeteoMapper.parseForecast(
        json,
        place: dhaka,
        fetchedAt: fetchedAt,
      );
      expect(report.today!.minC, 10);
      expect(report.today!.maxC, 20);
    });
  });

  group('cache round trip', () {
    test('toJson → jsonEncode → parseCached keeps the report intact', () {
      final report = OpenMeteoMapper.parseForecast(
        forecastJson(temp: -3.5, code: 73, isDay: 1),
        place: london,
        fetchedAt: fetchedAt,
      );
      final decoded = jsonDecode(jsonEncode(report.toJson()));
      final restored = OpenMeteoMapper.parseCached(decoded, place: london);
      expect(restored, isNotNull);
      expect(restored!.current.temperatureC, -3.5);
      expect(restored.current.weatherCode, 73);
      expect(restored.current.condition, WeatherCondition.snow);
      expect(restored.hourly.length, report.hourly.length);
      expect(restored.daily.length, 7);
      expect(restored.fetchedAt, fetchedAt);
      expect(restored.place, london);
      expect(restored.today!.sunrise, report.today!.sunrise);
    });

    test('garbage cache input returns null instead of throwing', () {
      expect(OpenMeteoMapper.parseCached(null, place: dhaka), isNull);
      expect(OpenMeteoMapper.parseCached('text', place: dhaka), isNull);
      expect(
        OpenMeteoMapper.parseCached({'current': 'oops'}, place: dhaka),
        isNull,
      );
      expect(
        OpenMeteoMapper.parseCached({
          'fetched_at': fetchedAt.toIso8601String(),
        }, place: dhaka),
        isNull,
      );
      expect(
        OpenMeteoMapper.parseCached({
          'fetched_at': fetchedAt.toIso8601String(),
          'current': {'temperature_2m': null, 'time': '2026-06-15T10:00'},
        }, place: dhaka),
        isNull,
      );
    });
  });
}
