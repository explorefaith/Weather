import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/open_meteo_client.dart';
import '../data/repositories/places_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/weather_cache_store.dart';
import '../data/repositories/weather_repository.dart';
import '../domain/models/app_settings.dart';
import '../l10n/app_strings.dart';
import '../services/location_service.dart';
import 'place_search_controller.dart';
import 'settings_controller.dart';
import 'weather_controller.dart';

/// Shared HTTP client. Closed automatically when the container is disposed.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Overridden in `main()` with the initialized instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider is overridden at startup',
  ),
);

final openMeteoClientProvider = Provider<OpenMeteoClient>(
  (ref) => OpenMeteoClient(httpClient: ref.watch(httpClientProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(sharedPreferencesProvider)),
);

final weatherCacheStoreProvider = Provider<WeatherCacheStore>(
  (ref) => WeatherCacheStore(ref.watch(sharedPreferencesProvider)),
);

final weatherRepositoryProvider = Provider<WeatherRepository>(
  (ref) => WeatherRepository(
    client: ref.watch(openMeteoClientProvider),
    cache: ref.watch(weatherCacheStoreProvider),
  ),
);

final placesRepositoryProvider = Provider<PlacesRepository>(
  (ref) => PlacesRepository(ref.watch(openMeteoClientProvider)),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

final weatherProvider = NotifierProvider<WeatherController, WeatherState>(
  WeatherController.new,
);

final placeSearchProvider =
    NotifierProvider<PlaceSearchController, PlaceSearchState>(
      PlaceSearchController.new,
    );

/// Active string table, derived from the language setting.
final stringsProvider = Provider<AppStrings>((ref) {
  final code = ref.watch(
    settingsProvider.select((settings) => settings.language),
  );
  return AppStrings(AppLanguage.parse(code));
});
