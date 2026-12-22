import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/day_period.dart';
import 'package:weather_app/core/utils/formatters.dart';
import 'package:weather_app/core/utils/place_labels.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/core/utils/weather_alerts.dart';
import 'package:weather_app/core/utils/weather_copy.dart';
import 'package:weather_app/core/utils/wmo.dart';
import 'package:weather_app/data/api/open_meteo_mapper.dart';
import 'package:weather_app/domain/models/app_settings.dart';
import 'package:weather_app/domain/models/place.dart';
import 'package:weather_app/domain/models/weather_report.dart';
import 'package:weather_app/l10n/app_strings.dart';
import 'package:weather_app/services/location_service.dart';

import '../support/test_data.dart';

WeatherReport reportFrom(Map<String, dynamic> json, {Place place = dhaka}) =>
    OpenMeteoMapper.parseForecast(
      json,
      place: place,
      fetchedAt: DateTime(2026, 6, 15, 10, 1),
    );

void main() {
  group('formatters', () {
    test('hour and clock labels', () {
      expect(formatHourLabel(DateTime(2026, 6, 15, 10)), '10AM');
      expect(formatHourLabel(DateTime(2026, 6, 15, 13)), '1PM');
      expect(formatHourLabel(DateTime(2026, 6, 15, 0)), '12AM');
      expect(formatClock(DateTime(2026, 6, 15, 5, 32)), '5:32 AM');
      expect(formatClock(DateTime(2026, 6, 15, 18, 21)), '6:21 PM');
      expect(formatWeekday(DateTime(2026, 6, 16)), 'Tue');
      expect(formatShortDate(DateTime(2026, 6, 16)), '16 Jun');
    });

    test('visibility formatting', () {
      expect(formatVisibility(null), '—');
      expect(formatVisibility(-10), '—');
      expect(formatVisibility(400), '<1 km');
      expect(formatVisibility(5980), '6.0 km');
      expect(formatVisibility(10000), '10 km');
      expect(formatVisibility(24000), '24 km');
    });

    test('wind follows the temperature unit', () {
      expect(formatWindSpeed(12, TemperatureUnit.celsius), '12');
      expect(windUnitLabel(TemperatureUnit.celsius), 'km/h');
      expect(formatWindSpeed(12, TemperatureUnit.fahrenheit), '7');
      expect(windUnitLabel(TemperatureUnit.fahrenheit), 'mph');
      expect(formatWindSpeed(null, TemperatureUnit.celsius), '—');
    });

    test('pressure, uv, percent, precipitation and dew point', () {
      expect(formatPressure(1012.6), '1013 hPa');
      expect(formatPressure(null), '—');
      expect(formatUv(5.24), '5.2');
      expect(formatUv(null), '—');
      expect(formatPercent(45.4), '45%');
      expect(formatPercent(null), '—');
      expect(formatPrecip(1.24), '1.2 mm');
      expect(formatDewPoint(22, TemperatureUnit.celsius), '22°C');
      expect(formatDewPoint(null, TemperatureUnit.celsius), '—');
      expect(formatDewPoint(22, TemperatureUnit.fahrenheit), '72°F');
    });

    test('compass and UV bands', () {
      expect(compassPoint(null), 'N');
      expect(compassPoint(0), 'N');
      expect(compassPoint(44), 'NE');
      expect(compassPoint(90), 'E');
      expect(compassPoint(180), 'S');
      expect(compassPoint(225), 'SW');
      expect(compassPoint(270), 'W');
      expect(compassPoint(315), 'NW');
      expect(compassPoint(360), 'N');
      expect(compassPoint(-45), 'NW');

      expect(uvBandKey(null), 'uv.unknown');
      expect(uvBandKey(1), 'uv.low');
      expect(uvBandKey(4), 'uv.moderate');
      expect(uvBandKey(7), 'uv.high');
      expect(uvBandKey(9), 'uv.veryHigh');
      expect(uvBandKey(12), 'uv.extreme');
    });

    test('daylight duration and date comparison', () {
      expect(
        formatDaylight(
          DateTime(2026, 6, 15, 5, 32),
          DateTime(2026, 6, 15, 18, 21),
        ),
        '12h 49m',
      );
      expect(
        formatDaylight(
          DateTime(2026, 6, 15, 8, 0),
          DateTime(2026, 6, 15, 7, 0),
        ),
        '0h 0m',
      );
      expect(
        isSameDate(DateTime(2026, 6, 15, 1), DateTime(2026, 6, 15, 23)),
        isTrue,
      );
      expect(isSameDate(DateTime(2026, 6, 15), DateTime(2026, 6, 16)), isFalse);
      expect(
        isSameHour(DateTime(2026, 6, 15, 10, 1), DateTime(2026, 6, 15, 10, 59)),
        isTrue,
      );
      expect(
        isSameHour(DateTime(2026, 6, 15, 10, 1), DateTime(2026, 6, 15, 11, 0)),
        isFalse,
      );
    });
  });

  group('weather alerts', () {
    test('thunderstorms produce a storm alert', () {
      final alert = deriveWeatherAlert(reportFrom(forecastJson(code: 95)));
      expect(alert?.kind, WeatherAlertKind.storm);
      expect(alert?.titleKey, 'alert.storm.title');
    });

    test('snow produces a snow alert', () {
      expect(
        deriveWeatherAlert(reportFrom(forecastJson(code: 73, temp: -2)))?.kind,
        WeatherAlertKind.snow,
      );
      expect(
        deriveWeatherAlert(reportFrom(forecastJson(code: 86, temp: -4)))?.kind,
        WeatherAlertKind.snow,
      );
    });

    test('rain alerts carry the wettest hour', () {
      final hourlyCodes = List<int>.filled(24 * 7, 0);
      hourlyCodes[5] = 63; // 15:00 heavy rain
      final alert = deriveWeatherAlert(
        reportFrom(forecastJson(code: 61, hourlyCodes: hourlyCodes)),
      );
      expect(alert?.kind, WeatherAlertKind.rain);
      expect(alert?.time, DateTime(2026, 6, 15, 15, 0));
    });

    test('high precipitation probability alone triggers a rain alert', () {
      final alert = deriveWeatherAlert(
        reportFrom(forecastJson(code: 2, precipProb: 85)),
      );
      expect(alert?.kind, WeatherAlertKind.rain);
    });

    test('high UV triggers the heat alert', () {
      final alert = deriveWeatherAlert(
        reportFrom(forecastJson(code: 0, uvMax: 9.4)),
      );
      expect(alert?.kind, WeatherAlertKind.heat);
      expect(alert?.uv, 9.4);
      expect(alertParams(alert!, AppStrings.english)['uv'], '9');
    });

    test('fog triggers the fog alert and calm weather triggers nothing', () {
      expect(
        deriveWeatherAlert(reportFrom(forecastJson(code: 45)))?.kind,
        WeatherAlertKind.fog,
      );
      expect(
        deriveWeatherAlert(
          reportFrom(forecastJson(code: 0, uvMax: 4, precipProb: 5)),
        ),
        isNull,
      );
      expect(
        deriveWeatherAlert(
          reportFrom(forecastJson(code: 2, uvMax: 4, precipProb: 10)),
        ),
        isNull,
      );
    });

    test('no daily data means no alert', () {
      final json = forecastJson(code: 95)..remove('daily');
      expect(deriveWeatherAlert(reportFrom(json)), isNull);
    });
  });

  group('copy helpers', () {
    const strings = AppStrings.english;
    test('condition labels and messages', () {
      expect(conditionLabel(WeatherCondition.clear, strings), 'Clear');
      expect(conditionLabel(WeatherCondition.rain, strings), 'Rainy');
      expect(conditionLabel(WeatherCondition.overcast, strings), 'Cloudy');
      expect(conditionLabel(WeatherCondition.snow, strings), 'Snowy');
      expect(
        conditionMessage(WeatherCondition.clear, isDay: true, strings: strings),
        'Clear sky. Enjoy the sunshine!',
      );
      expect(
        conditionMessage(
          WeatherCondition.clear,
          isDay: false,
          strings: strings,
        ),
        'Clear skies. A calm night ahead.',
      );
      expect(
        conditionMessage(WeatherCondition.rain, isDay: true, strings: strings),
        'Take an umbrella!',
      );
    });

    test('device place labels are localised and regional', () {
      const device = Place(
        name: Place.deviceFallbackName,
        latitude: 1,
        longitude: 2,
        isDeviceLocation: true,
        country: 'United States',
      );
      expect(localizedPlaceName(device, strings), 'Current location');
      expect(localizedPlaceName(device, AppStrings.bangla), 'বর্তমান অবস্থান');
      expect(localizedPlaceName(dhaka, strings), 'Dhaka');
      expect(
        localizedPlaceSubtitle(dhaka, strings),
        'Dhaka Division, Bangladesh',
      );
      expect(
        localizedPlaceSubtitle(
          const Place(name: 'X', latitude: 0, longitude: 0),
          strings,
        ),
        '',
      );
    });

    test('location issue keys', () {
      expect(locationIssueKey(LocationAccess.granted), '');
      expect(locationIssueKey(LocationAccess.denied), 'err.locationDenied');
      expect(
        locationIssueKey(LocationAccess.deniedForever),
        'err.locationDenied',
      );
      expect(
        locationIssueKey(LocationAccess.serviceDisabled),
        'err.locationOff',
      );
      expect(
        locationIssueKey(LocationAccess.unavailable),
        'err.locationUnavailable',
      );
    });

    test('place helpers: subtitle, full name, flag, cache key, json', () {
      expect(dhaka.subtitle, 'Dhaka Division, Bangladesh');
      expect(dhaka.fullName, 'Dhaka, Bangladesh');
      expect(dhaka.flagEmoji, '🇧🇩');
      expect(dhaka.cacheKey, '23.81_90.41');
      expect(
        const Place(
          name: 'X',
          latitude: 0,
          longitude: 0,
          countryCode: 'USA',
        ).flagEmoji,
        '',
      );
      final restored = Place.fromJson(dhaka.toJson());
      expect(restored, dhaka);
      expect(Place.fromJson(null), isNull);
      expect(
        Place.fromJson({'name': '', 'latitude': 1, 'longitude': 2}),
        isNull,
      );
      expect(
        Place.fromJson({'name': 'A', 'latitude': 'x', 'longitude': 2}),
        isNull,
      );
    });
  });

  group('string tables', () {
    test('English and Bangla tables contain exactly the same keys', () {
      final en = AppStrings.englishTable.keys.toSet();
      final bn = AppStrings.banglaTable.keys.toSet();
      expect(
        bn.difference(en),
        isEmpty,
        reason: 'Bangla keys missing from English',
      );
      expect(
        en.difference(bn),
        isEmpty,
        reason: 'English keys missing from Bangla',
      );
    });

    test('placeholders match between languages', () {
      final placeholder = RegExp(r'\{(\w+)\}');
      for (final key in AppStrings.englishTable.keys) {
        final en = placeholder
            .allMatches(AppStrings.englishTable[key]!)
            .map((m) => m.group(1))
            .toSet();
        final bn = placeholder
            .allMatches(AppStrings.banglaTable[key]!)
            .map((m) => m.group(1))
            .toSet();
        expect(bn, en, reason: 'placeholders differ for "$key"');
      }
    });

    test(
      'every condition, period, alert and error key exists in both languages',
      () {
        final en = AppStrings.englishTable;
        final bn = AppStrings.banglaTable;
        for (final condition in WeatherCondition.values) {
          expect(
            en.containsKey(condition.labelKey),
            isTrue,
            reason: condition.labelKey,
          );
          expect(
            en.containsKey(condition.messageKey),
            isTrue,
            reason: condition.messageKey,
          );
          expect(
            bn.containsKey(condition.labelKey),
            isTrue,
            reason: condition.labelKey,
          );
          expect(
            bn.containsKey(condition.messageKey),
            isTrue,
            reason: condition.messageKey,
          );
        }
        for (final period in DayPeriod.values) {
          expect(en.containsKey(period.labelKey), isTrue);
          expect(bn.containsKey(period.labelKey), isTrue);
        }
        for (final kind in WeatherAlertKind.values) {
          expect(en.containsKey('alert.${kind.name}.title'), isTrue);
          expect(en.containsKey('alert.${kind.name}.body'), isTrue);
          expect(bn.containsKey('alert.${kind.name}.title'), isTrue);
          expect(bn.containsKey('alert.${kind.name}.body'), isTrue);
        }
        for (final unit in TemperatureUnit.values) {
          expect(en.containsKey(unit.labelKey), isTrue);
          expect(bn.containsKey(unit.labelKey), isTrue);
        }
      },
    );

    test('parameter interpolation, fallback and language switching', () {
      expect(
        const AppStrings(AppLanguage.english)('home.feelsLike', {'t': '34°C'}),
        'Feels like 34°C',
      );
      expect(
        const AppStrings(AppLanguage.bangla)('home.feelsLike', {'t': '34°C'}),
        'অনুভূত হয় 34°C',
      );
      expect(
        const AppStrings(AppLanguage.english)('missing.key'),
        '«missing.key»',
      );
      expect(const AppStrings(AppLanguage.bangla)('nav.home'), 'হোম');
      expect(const AppStrings(AppLanguage.bangla)('home.humidity'), 'আর্দ্রতা');
      expect(const AppStrings(AppLanguage.bangla)('cond.rain'), 'বৃষ্টি');
    });

    test('settings defaults are sane', () {
      const settings = AppSettings();
      expect(settings.unit, TemperatureUnit.celsius);
      expect(settings.displayMode, DisplayMode.weatherResponsive);
      expect(settings.alertsEnabled, isTrue);
      expect(settings.language, 'en');
      expect(settings.reduceMotion, isFalse);
      expect(settings.onboardingDone, isFalse);
      expect(settings.locationAllowed, isFalse);
      expect(settings.manualPlace, isNull);
      expect(AppSettings.defaultPlace.name, 'Dhaka');
    });
  });
}
