import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/weather_api_exception.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/place.dart';
import '../domain/models/weather_report.dart';
import '../services/location_service.dart';
import 'providers.dart';

/// State of the weather screen: the active place, the report on screen and
/// the status of the latest request.
@immutable
class WeatherState {
  const WeatherState({
    required this.place,
    this.report,
    this.loading = false,
    this.error,
    this.fromCache = false,
    this.needsLocationHint = false,
  });

  final Place place;

  /// Report shown on screen. May come from the offline cache while loading or
  /// after a failed refresh.
  final WeatherReport? report;

  /// True while a request is in flight.
  final bool loading;

  /// Last failure. When [report] is present the UI keeps showing the cached
  /// report together with a "could not update" notice.
  final WeatherApiException? error;

  /// The displayed report was not refreshed in this session.
  final bool fromCache;

  /// The active place is a fallback because device location is unavailable.
  final bool needsLocationHint;

  bool get hasReport => report != null;

  static const Object _unset = Object();

  WeatherState copyWith({
    Place? place,
    Object? report = _unset,
    bool? loading,
    Object? error = _unset,
    bool? fromCache,
    bool? needsLocationHint,
  }) {
    return WeatherState(
      place: place ?? this.place,
      report: identical(report, _unset)
          ? this.report
          : report as WeatherReport?,
      loading: loading ?? this.loading,
      error: identical(error, _unset)
          ? this.error
          : error as WeatherApiException?,
      fromCache: fromCache ?? this.fromCache,
      needsLocationHint: needsLocationHint ?? this.needsLocationHint,
    );
  }
}

/// Loads weather for the active place, keeps cached data on failures and
/// discards stale responses when the user switches place quickly.
class WeatherController extends Notifier<WeatherState> {
  int _requestToken = 0;
  bool _disposed = false;

  @override
  WeatherState build() {
    ref.onDispose(() {
      _disposed = true;
      _requestToken++;
    });
    final settings = ref.read(settingsProvider);
    final initialPlace = settings.manualPlace ?? AppSettings.defaultPlace;
    Future<void>.microtask(_bootstrap);
    return WeatherState(place: initialPlace, loading: true);
  }

  void _emit(WeatherState next) {
    if (_disposed) return;
    state = next;
  }

  Future<void> _bootstrap() async {
    final settings = ref.read(settingsProvider);
    final manual = settings.manualPlace;
    if (manual != null) {
      await load(manual);
      return;
    }
    if (settings.locationAllowed) {
      final access = await useDeviceLocation(allowPrompt: false);
      if (access == LocationAccess.granted) return;
    }
    await load(AppSettings.defaultPlace, fallback: true);
  }

  /// Loads weather for [place]. Shows cached data immediately when it exists,
  /// then replaces it with a fresh report. A failure keeps the cached report.
  Future<void> load(Place place, {bool fallback = false}) async {
    final token = ++_requestToken;
    final repository = ref.read(weatherRepositoryProvider);
    final cached = repository.readCache(place);
    final kept = cached ?? (state.place == place ? state.report : null);
    _emit(
      WeatherState(
        place: place,
        report: kept,
        loading: true,
        fromCache: kept != null,
        needsLocationHint: fallback,
      ),
    );
    try {
      final fresh = await repository.fetchReport(place);
      if (token != _requestToken) return;
      _emit(
        WeatherState(
          place: place,
          report: fresh,
          loading: false,
          fromCache: false,
          needsLocationHint: fallback,
        ),
      );
    } on WeatherApiException catch (error) {
      if (token != _requestToken || error.kind == ApiErrorKind.canceled) return;
      _emit(
        WeatherState(
          place: place,
          report: kept,
          loading: false,
          error: error,
          fromCache: kept != null,
          needsLocationHint: fallback,
        ),
      );
    } catch (_) {
      if (token != _requestToken) return;
      _emit(
        WeatherState(
          place: place,
          report: kept,
          loading: false,
          error: const WeatherApiException(ApiErrorKind.network),
          fromCache: kept != null,
          needsLocationHint: fallback,
        ),
      );
    }
  }

  Future<void> refresh() =>
      load(state.place, fallback: state.needsLocationHint);

  /// Switches to a city picked from search or a saved list.
  Future<void> selectPlace(Place place) async {
    final settings = ref.read(settingsProvider.notifier);
    await settings.setManualPlace(place);
    await settings.addRecentSearch(place);
    await load(place);
  }

  /// Requests location access when [allowPrompt] is true, then loads weather
  /// for the device position. Returns `granted` on success, otherwise the
  /// reason it failed.
  Future<LocationAccess> useDeviceLocation({bool allowPrompt = true}) async {
    final service = ref.read(locationServiceProvider);
    var access = await service.checkAccess();
    if (access == LocationAccess.denied && allowPrompt) {
      access = await service.requestAccess();
    }
    if (access != LocationAccess.granted) return access;

    final point = await service.currentPosition();
    if (point == null) return LocationAccess.unavailable;

    final label = await ref
        .read(openMeteoClientProvider)
        .reverseGeocodeName(
          latitude: point.latitude,
          longitude: point.longitude,
        );
    final place = Place(
      name: label?.name ?? Place.deviceFallbackName,
      admin1: label?.admin1,
      country: label?.country,
      countryCode: label?.countryCode,
      latitude: point.latitude,
      longitude: point.longitude,
      isDeviceLocation: true,
    );
    final settings = ref.read(settingsProvider.notifier);
    final current = ref.read(settingsProvider);
    if (current.manualPlace != null) await settings.clearManualPlace();
    if (!current.locationAllowed) await settings.setLocationAllowed(true);
    await load(place);
    return LocationAccess.granted;
  }

  /// Forgets a saved city. When it was the active place, the app falls back to
  /// the device location (if allowed) or the default city.
  Future<void> forgetPlace(Place place) async {
    await ref.read(settingsProvider.notifier).removeSavedPlace(place);
    if (state.place != place) return;
    if (ref.read(settingsProvider).locationAllowed) {
      final access = await useDeviceLocation(allowPrompt: false);
      if (access == LocationAccess.granted) return;
    }
    await load(AppSettings.defaultPlace, fallback: true);
  }

  /// Removes cached forecasts and clears the report shown on screen.
  Future<void> clearCache() async {
    _requestToken++;
    await ref.read(weatherRepositoryProvider).clearCache();
    _emit(
      WeatherState(
        place: state.place,
        needsLocationHint: state.needsLocationHint,
      ),
    );
    if (state.report == null) {
      await load(state.place, fallback: state.needsLocationHint);
    }
  }
}
