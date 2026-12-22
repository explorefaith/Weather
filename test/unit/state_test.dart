import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/data/api/open_meteo_mapper.dart';
import 'package:weather_app/data/api/weather_api_exception.dart';
import 'package:weather_app/data/repositories/settings_repository.dart';
import 'package:weather_app/data/repositories/weather_cache_store.dart';
import 'package:weather_app/domain/models/app_settings.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/state/providers.dart';
import 'package:weather_app/state/weather_controller.dart';

import '../support/test_data.dart';

Future<SharedPreferences> testPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

ProviderContainer makeContainer({
  required SharedPreferences prefs,
  required http.Client client,
  LocationService? location,
}) {
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      httpClientProvider.overrideWithValue(client),
      if (location != null) locationServiceProvider.overrideWithValue(location),
    ],
  );
  addTearDown(container.dispose);
  container.listen(weatherProvider, (_, _) {});
  return container;
}

Future<WeatherState> waitForWeather(
  ProviderContainer container,
  bool Function(WeatherState s) done,
) async {
  for (var i = 0; i < 400; i++) {
    final state = container.read(weatherProvider);
    if (done(state)) return state;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail(
    'Timed out waiting for weather state (loading=${container.read(weatherProvider).loading})',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WeatherController', () {
    test('loads the default city when nothing is saved and location is not allowed', () async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final container = makeContainer(prefs: prefs, client: api.client);

      final state = await waitForWeather(
        container,
        (s) => !s.loading && s.report != null,
      );
      expect(state.place, AppSettings.defaultPlace);
      expect(state.report!.current.temperatureC, 32);
      expect(state.error, isNull);
      expect(state.fromCache, isFalse);
      expect(state.needsLocationHint, isTrue);
      expect(api.forecastCalls, 1);
    });

    test('uses the saved manual place on startup', () async {
      final prefs = await testPrefs({
        SettingsRepository.storageKey: jsonEncode(
          const AppSettings(onboardingDone: true, manualPlace: london).toJson(),
        ),
      });
      final api = MockWeatherApi();
      final container = makeContainer(prefs: prefs, client: api.client);

      final state = await waitForWeather(
        container,
        (s) => !s.loading && s.report != null,
      );
      expect(state.place, london);
      expect(state.report!.current.temperatureC, 18);
      expect(state.needsLocationHint, isFalse);
    });

    test(
      'uses device location on startup when permission was granted',
      () async {
        final prefs = await testPrefs({
          SettingsRepository.storageKey: jsonEncode(
            const AppSettings(
              onboardingDone: true,
              locationAllowed: true,
            ).toJson(),
          ),
        });
        final api = MockWeatherApi();
        final location = FakeLocationService(check: LocationAccess.granted);
        final container = makeContainer(
          prefs: prefs,
          client: api.client,
          location: location,
        );

        final state = await waitForWeather(
          container,
          (s) => !s.loading && s.report != null,
        );
        expect(state.place.isDeviceLocation, isTrue);
        expect(state.place.name, 'Austin');
        expect(state.place.latitude, closeTo(30.2672, 0.0001));
        expect(state.place.country, 'United States');
        expect(state.needsLocationHint, isFalse);
        expect(api.reverseCalls, 1);
        expect(container.read(settingsProvider).manualPlace, isNull);
        expect(container.read(settingsProvider).locationAllowed, isTrue);
      },
    );

    test(
      'falls back to the default city when the device position is unavailable',
      () async {
        final prefs = await testPrefs({
          SettingsRepository.storageKey: jsonEncode(
            const AppSettings(
              onboardingDone: true,
              locationAllowed: true,
            ).toJson(),
          ),
        });
        final api = MockWeatherApi();
        final location = FakeLocationService(
          check: LocationAccess.granted,
          point: null,
        );
        final container = makeContainer(
          prefs: prefs,
          client: api.client,
          location: location,
        );

        final state = await waitForWeather(
          container,
          (s) => !s.loading && s.report != null,
        );
        expect(state.place, AppSettings.defaultPlace);
        expect(state.needsLocationHint, isTrue);
      },
    );

    test('keeps a generic place name when reverse geocoding fails', () async {
      final prefs = await testPrefs({
        SettingsRepository.storageKey: jsonEncode(
          const AppSettings(
            onboardingDone: true,
            locationAllowed: true,
          ).toJson(),
        ),
      });
      final api = MockWeatherApi()..reverseStatus = 500;
      final location = FakeLocationService(check: LocationAccess.granted);
      final container = makeContainer(
        prefs: prefs,
        client: api.client,
        location: location,
      );

      final state = await waitForWeather(
        container,
        (s) => !s.loading && s.report != null,
      );
      expect(state.place.name, 'My location');
      expect(state.place.isDeviceLocation, isTrue);
    });

    test(
      'selectPlace switches city, persists settings and remembers recents',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi();
        final container = makeContainer(prefs: prefs, client: api.client);
        await waitForWeather(container, (s) => !s.loading && s.report != null);

        await container.read(weatherProvider.notifier).selectPlace(tokyo);
        final state = await waitForWeather(
          container,
          (s) => !s.loading && s.place == tokyo && s.report?.place == tokyo,
        );
        expect(state.report!.current.temperatureC, 29);

        final settings = container.read(settingsProvider);
        expect(settings.manualPlace, tokyo);
        expect(settings.savedPlaces, contains(tokyo));
        expect(settings.recentSearches.first, tokyo);

        final persisted = SettingsRepository(prefs).load();
        expect(persisted.manualPlace, tokyo);
        expect(persisted.savedPlaces, contains(tokyo));
      },
    );

    test(
      'a failed refresh keeps the cached report and flags the error',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi();
        final container = makeContainer(prefs: prefs, client: api.client);
        await waitForWeather(container, (s) => !s.loading && s.report != null);

        api.failForecast = true;
        await container.read(weatherProvider.notifier).refresh();
        final state = await waitForWeather(container, (s) => !s.loading);
        expect(state.report, isNotNull);
        expect(state.report!.current.temperatureC, 32);
        expect(state.error?.kind, ApiErrorKind.server);
        expect(state.error?.statusCode, 500);
        expect(state.fromCache, isTrue);

        api.failForecast = false;
        await container.read(weatherProvider.notifier).refresh();
        final recovered = await waitForWeather(
          container,
          (s) => !s.loading && s.error == null,
        );
        expect(recovered.fromCache, isFalse);
        expect(recovered.report, isNotNull);
      },
    );

    test(
      'a cold failure without cache exposes the error and no report',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi()..failForecast = true;
        final container = makeContainer(prefs: prefs, client: api.client);

        final state = await waitForWeather(container, (s) => !s.loading);
        expect(state.report, isNull);
        expect(state.error?.kind, ApiErrorKind.server);
        expect(state.fromCache, isFalse);
      },
    );

    test('connection failures become network errors', () async {
      final prefs = await testPrefs();
      final client = MockClient(
        (_) async => throw http.ClientException('offline'),
      );
      final container = makeContainer(prefs: prefs, client: client);

      final state = await waitForWeather(container, (s) => !s.loading);
      expect(state.report, isNull);
      expect(state.error?.kind, ApiErrorKind.network);
    });

    test(
      'cached data is shown immediately while the fresh request is in flight',
      () async {
        final prefs = await testPrefs();
        final cached = OpenMeteoMapper.parseForecast(
          forecastJson(temp: 17.0, start: '2026-06-15T09:00'),
          place: london,
          fetchedAt: DateTime(2026, 6, 15, 9, 5),
        );
        await WeatherCacheStore(prefs).write(cached);
        await SettingsRepository(prefs)
            .save(const AppSettings(onboardingDone: true, manualPlace: london));

        final api = MockWeatherApi()..delay = const Duration(milliseconds: 80);
        final container = makeContainer(prefs: prefs, client: api.client);
        final first = await waitForWeather(container, (s) => s.report != null);
        expect(first.loading, isTrue);
        expect(first.fromCache, isTrue);
        expect(first.report!.current.temperatureC, 17.0);

        final fresh = await waitForWeather(container, (s) => !s.loading);
        expect(fresh.fromCache, isFalse);
        expect(fresh.report!.current.temperatureC, 18);
      },
    );

    test(
      'stale responses are ignored when the user switches place quickly',
      () async {
        final prefs = await testPrefs();
        final completers = <Completer<http.Response>>[];
        final client = MockClient((request) {
          final completer = Completer<http.Response>();
          completers.add(completer);
          return completer.future;
        });
        final container = makeContainer(prefs: prefs, client: client);
        for (var i = 0; i < 100 && completers.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(completers, hasLength(1), reason: 'bootstrap request for Dhaka');

        final switching = container
            .read(weatherProvider.notifier)
            .selectPlace(london);
        for (var i = 0; i < 100 && completers.length < 2; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(completers, hasLength(2));

        // London answers first.
        completers[1].complete(
          http.Response(jsonEncode(forecastJson(temp: 18)), 200),
        );
        await switching;
        var state = await waitForWeather(
          container,
          (s) => !s.loading && s.place == london,
        );
        expect(state.report!.current.temperatureC, 18);

        // The slow Dhaka response arrives late and must be discarded.
        completers[0].complete(
          http.Response(jsonEncode(forecastJson(temp: 32)), 200),
        );
        await Future<void>.delayed(const Duration(milliseconds: 40));
        state = container.read(weatherProvider);
        expect(state.place, london);
        expect(state.report!.current.temperatureC, 18);
        expect(state.loading, isFalse);
      },
    );

    test(
      'useDeviceLocation asks for permission and loads the position',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi();
        final location = FakeLocationService(
          check: LocationAccess.denied,
          request: LocationAccess.granted,
        );
        final container = makeContainer(
          prefs: prefs,
          client: api.client,
          location: location,
        );
        await waitForWeather(container, (s) => !s.loading && s.report != null);

        final access = await container
            .read(weatherProvider.notifier)
            .useDeviceLocation();
        expect(access, LocationAccess.granted);
        final state = await waitForWeather(
          container,
          (s) => !s.loading && s.place.isDeviceLocation && s.report != null,
        );
        expect(state.place.name, 'Austin');
        expect(container.read(settingsProvider).locationAllowed, isTrue);
        expect(container.read(settingsProvider).manualPlace, isNull);
      },
    );

    test('useDeviceLocation reports a refusal without touching the weather on screen', () async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final location = FakeLocationService(
        check: LocationAccess.denied,
        request: LocationAccess.deniedForever,
      );
      final container = makeContainer(
        prefs: prefs,
        client: api.client,
        location: location,
      );
      await waitForWeather(container, (s) => !s.loading && s.report != null);

      final access = await container
          .read(weatherProvider.notifier)
          .useDeviceLocation();
      expect(access, LocationAccess.deniedForever);
      expect(container.read(weatherProvider).place, AppSettings.defaultPlace);
      expect(container.read(weatherProvider).report, isNotNull);
    });

    test(
      'forgetPlace removes a saved city and falls back when it was active',
      () async {
        final prefs = await testPrefs({
          SettingsRepository.storageKey: jsonEncode(
            const AppSettings(
              onboardingDone: true,
              manualPlace: london,
              savedPlaces: [london, tokyo],
            ).toJson(),
          ),
        });
        final api = MockWeatherApi();
        final container = makeContainer(prefs: prefs, client: api.client);
        await waitForWeather(container, (s) => !s.loading && s.place == london);

        await container.read(weatherProvider.notifier).forgetPlace(london);
        final state = await waitForWeather(
          container,
          (s) =>
              !s.loading &&
              s.place == AppSettings.defaultPlace &&
              s.report != null,
        );
        expect(state.report!.current.temperatureC, 32);
        final settings = container.read(settingsProvider);
        expect(settings.savedPlaces, [tokyo]);
        expect(settings.manualPlace, isNull);
      },
    );

    test('clearCache removes stored forecasts', () async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final container = makeContainer(prefs: prefs, client: api.client);
      await waitForWeather(container, (s) => !s.loading && s.report != null);
      expect(
        WeatherCacheStore(prefs).read(AppSettings.defaultPlace),
        isNotNull,
      );

      await container.read(weatherProvider.notifier).clearCache();
      await waitForWeather(container, (s) => !s.loading && s.report != null);
      // Only one fresh entry exists again (the reload after clearing).
      final keys = prefs.getKeys().where(
        (k) => k.startsWith('weather_cache_v1_'),
      );
      expect(keys, hasLength(1));
    });
  });
}
