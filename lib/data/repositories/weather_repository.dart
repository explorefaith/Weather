import '../../domain/models/place.dart';
import '../../domain/models/weather_report.dart';
import '../api/open_meteo_client.dart';
import '../api/open_meteo_mapper.dart';
import 'weather_cache_store.dart';

/// Single entry point for weather data: network first, cache kept for offline use.
class WeatherRepository {
  WeatherRepository({required this.client, required this.cache});

  final OpenMeteoClient client;
  final WeatherCacheStore cache;

  /// Last saved report for [place], or null when nothing is cached.
  WeatherReport? readCache(Place place) => cache.read(place);

  /// Fetches a fresh report and stores it in the cache.
  /// Throws [WeatherApiException] on failure; the cache is left untouched.
  Future<WeatherReport> fetchReport(Place place) async {
    final json = await client.fetchForecast(
      latitude: place.latitude,
      longitude: place.longitude,
    );
    final report = OpenMeteoMapper.parseForecast(
      json,
      place: place,
      fetchedAt: DateTime.now(),
    );
    await cache.write(report);
    return report;
  }

  Future<void> clearCache() => cache.clear();
}
