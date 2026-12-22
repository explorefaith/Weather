import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/api/weather_api_exception.dart';
import 'package:weather_app/data/repositories/settings_repository.dart';
import 'package:weather_app/domain/models/app_settings.dart';
import 'package:weather_app/domain/models/place.dart';
import 'package:weather_app/l10n/app_strings.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/state/place_search_controller.dart';
import 'package:weather_app/state/providers.dart';

import '../support/test_data.dart';

Future<SharedPreferences> testPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

Future<void> waitUntil(bool Function() done) async {
  for (var i = 0; i < 400; i++) {
    if (done()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('Timed out waiting for condition');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsController', () {
    test(
      'unit, display mode, alerts, language and motion changes persist',
      () async {
        final prefs = await testPrefs();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);
        final controller = container.read(settingsProvider.notifier);

        expect(container.read(settingsProvider).unit, TemperatureUnit.celsius);
        await controller.setUnit(TemperatureUnit.fahrenheit);
        await controller.setDisplayMode(DisplayMode.light);
        await controller.setAlertsEnabled(false);
        await controller.setLanguage(AppLanguage.bangla);
        await controller.setReduceMotion(true);

        final state = container.read(settingsProvider);
        expect(state.unit, TemperatureUnit.fahrenheit);
        expect(state.displayMode, DisplayMode.light);
        expect(state.alertsEnabled, isFalse);
        expect(state.language, 'bn');
        expect(state.reduceMotion, isTrue);

        final reloaded = SettingsRepository(prefs).load();
        expect(reloaded.unit, TemperatureUnit.fahrenheit);
        expect(reloaded.displayMode, DisplayMode.light);
        expect(reloaded.alertsEnabled, isFalse);
        expect(reloaded.language, 'bn');
        expect(reloaded.reduceMotion, isTrue);
      },
    );

    test('manual place is remembered, saved and deduplicated', () async {
      final prefs = await testPrefs();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsProvider.notifier);

      await controller.setManualPlace(london);
      await controller.setManualPlace(tokyo);
      await controller.setManualPlace(london);

      final state = container.read(settingsProvider);
      expect(state.manualPlace, london);
      expect(state.savedPlaces, [london, tokyo]);

      await controller.clearManualPlace();
      expect(container.read(settingsProvider).manualPlace, isNull);
      expect(container.read(settingsProvider).savedPlaces, [london, tokyo]);
    });

    test('removing the active saved place clears the manual place', () async {
      final prefs = await testPrefs();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsProvider.notifier);

      await controller.setManualPlace(london);
      await controller.setManualPlace(tokyo);
      await controller.removeSavedPlace(tokyo);

      final state = container.read(settingsProvider);
      expect(state.manualPlace, isNull);
      expect(state.savedPlaces, [london]);

      await controller.setManualPlace(tokyo);
      await controller.removeSavedPlace(london);
      expect(container.read(settingsProvider).manualPlace, tokyo);
    });

    test(
      'recent searches are deduplicated, newest first and capped at six',
      () async {
        final prefs = await testPrefs();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);
        final controller = container.read(settingsProvider.notifier);
        final places = List.generate(
          8,
          (i) => Place(
            name: 'City $i',
            latitude: i.toDouble(),
            longitude: i.toDouble(),
          ),
        );

        for (final place in places) {
          await controller.addRecentSearch(place);
        }
        await controller.addRecentSearch(places[2]);

        final recent = container.read(settingsProvider).recentSearches;
        expect(recent, hasLength(6));
        expect(recent.first, places[2]);
        expect(recent.map((p) => p.name).toSet().length, 6);

        await controller.clearRecentSearches();
        expect(container.read(settingsProvider).recentSearches, isEmpty);
      },
    );

    test('completeOnboarding stores both flags', () async {
      final prefs = await testPrefs();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      final controller = container.read(settingsProvider.notifier);

      await controller.completeOnboarding(locationAllowed: false);
      expect(container.read(settingsProvider).onboardingDone, isTrue);
      expect(container.read(settingsProvider).locationAllowed, isFalse);
      expect(SettingsRepository(prefs).load().onboardingDone, isTrue);
    });

    test('corrupted stored settings fall back to defaults', () async {
      final prefs = await testPrefs({
        SettingsRepository.storageKey: '{not json',
      });
      expect(SettingsRepository(prefs).load().unit, TemperatureUnit.celsius);
      expect(
        SettingsRepository(prefs).load().displayMode,
        DisplayMode.weatherResponsive,
      );
    });

    test('AppSettings.fromJson survives wrong types and invalid places', () {
      final settings = AppSettings.fromJson({
        'unit': 12,
        'displayMode': 'neon',
        'alertsEnabled': 'yes',
        'language': 'fr',
        'reduceMotion': 'true',
        'onboardingDone': 1,
        'manualPlace': {'name': 5},
        'savedPlaces': [
          {'name': 'Broken'},
          placeJson(london),
        ],
        'recentSearches': 'nope',
      });
      expect(settings.unit, TemperatureUnit.celsius);
      expect(settings.displayMode, DisplayMode.weatherResponsive);
      expect(settings.alertsEnabled, isTrue);
      expect(settings.language, 'en');
      expect(settings.reduceMotion, isFalse);
      expect(settings.onboardingDone, isFalse);
      expect(settings.manualPlace, isNull);
      expect(settings.savedPlaces.map((p) => p.name), ['London']);
      expect(settings.recentSearches, isEmpty);
      expect(AppSettings.fromJson(null).unit, TemperatureUnit.celsius);
      expect(AppSettings.fromJson('garbage').onboardingDone, isFalse);
    });
  });

  group('PlaceSearchController', () {
    test(
      'debounces typing into a single request and returns matching places',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpClientProvider.overrideWithValue(api.client),
          ],
        );
        addTearDown(container.dispose);
        container.listen(placeSearchProvider, (_, _) {});
        final notifier = container.read(placeSearchProvider.notifier);

        notifier.onQueryChanged('l');
        notifier.onQueryChanged('lo');
        notifier.onQueryChanged('lon');
        expect(
          container.read(placeSearchProvider).status,
          SearchStatus.loading,
        );
        expect(api.searchCalls, 0);

        await waitUntil(
          () =>
              container.read(placeSearchProvider).status ==
              SearchStatus.success,
        );
        expect(api.searchCalls, 1);
        final results = container.read(placeSearchProvider).results;
        expect(results, hasLength(1));
        expect(results.first.name, 'London');
      },
    );

    test('empty results produce the empty state, not an error', () async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpClientProvider.overrideWithValue(api.client),
        ],
      );
      addTearDown(container.dispose);
      container.listen(placeSearchProvider, (_, _) {});
      container
          .read(placeSearchProvider.notifier)
          .onQueryChanged('Atlantiszzz');

      await waitUntil(
        () => container.read(placeSearchProvider).status == SearchStatus.empty,
      );
      expect(container.read(placeSearchProvider).results, isEmpty);
      expect(container.read(placeSearchProvider).error, isNull);
    });

    test(
      'server failures produce the error state and retry recovers',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi()..searchStatus = 500;
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpClientProvider.overrideWithValue(api.client),
          ],
        );
        addTearDown(container.dispose);
        container.listen(placeSearchProvider, (_, _) {});
        container.read(placeSearchProvider.notifier).submit('lon');

        await waitUntil(
          () =>
              container.read(placeSearchProvider).status == SearchStatus.error,
        );
        expect(
          container.read(placeSearchProvider).error?.kind,
          ApiErrorKind.server,
        );

        api.searchStatus = 200;
        await container.read(placeSearchProvider.notifier).retry();
        expect(
          container.read(placeSearchProvider).status,
          SearchStatus.success,
        );
        expect(
          container.read(placeSearchProvider).results.first.name,
          'London',
        );
      },
    );

    test('a late response for an old query is ignored', () async {
      final prefs = await testPrefs();
      final pending = <String, Completer<http.Response>>{};
      final client = MockClient((request) {
        final name = request.url.queryParameters['name'] ?? '';
        final completer = Completer<http.Response>();
        pending[name] = completer;
        return completer.future;
      });
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);
      container.listen(placeSearchProvider, (_, _) {});
      final notifier = container.read(placeSearchProvider.notifier);

      notifier.submit('lon');
      await waitUntil(() => pending.containsKey('lon'));
      notifier.submit('tok');
      await waitUntil(() => pending.containsKey('tok'));

      pending['tok']!.complete(
        http.Response(
          jsonEncode({
            'results': [placeJson(tokyo)],
          }),
          200,
        ),
      );
      await waitUntil(
        () =>
            container.read(placeSearchProvider).status == SearchStatus.success,
      );
      expect(container.read(placeSearchProvider).results.first.name, 'Tokyo');

      pending['lon']!.complete(
        http.Response(
          jsonEncode({
            'results': [placeJson(london)],
          }),
          200,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(container.read(placeSearchProvider).results.first.name, 'Tokyo');
    });

    test(
      'clearing the query returns to idle and cancels pending searches',
      () async {
        final prefs = await testPrefs();
        final api = MockWeatherApi();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpClientProvider.overrideWithValue(api.client),
          ],
        );
        addTearDown(container.dispose);
        container.listen(placeSearchProvider, (_, _) {});
        final notifier = container.read(placeSearchProvider.notifier);

        notifier.onQueryChanged('lon');
        notifier.clear();
        expect(container.read(placeSearchProvider).status, SearchStatus.idle);
        await Future<void>.delayed(const Duration(milliseconds: 450));
        expect(api.searchCalls, 0);
        expect(container.read(placeSearchProvider).status, SearchStatus.idle);
      },
    );

    test('same query is memoised in the places repository', () async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          httpClientProvider.overrideWithValue(api.client),
        ],
      );
      addTearDown(container.dispose);
      final repo = container.read(placesRepositoryProvider);
      await repo.search('lon');
      await repo.search('  LON ');
      expect(api.searchCalls, 1);
    });
  });

  test('FakeLocationService double behaves like the real contract', () async {
    final service = FakeLocationService(
      check: LocationAccess.denied,
      request: LocationAccess.granted,
    );
    expect(await service.checkAccess(), LocationAccess.denied);
    expect(await service.requestAccess(), LocationAccess.granted);
    expect(await service.checkAccess(), LocationAccess.granted);
    expect(
      (await service.currentPosition())?.latitude,
      closeTo(30.2672, 0.0001),
    );
  });
}
