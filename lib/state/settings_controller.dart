import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/temperature.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/place.dart';
import '../l10n/app_strings.dart';
import 'providers.dart';

/// Owns user settings. Every change is written to disk immediately.
class SettingsController extends Notifier<AppSettings> {
  bool _disposed = false;

  @override
  AppSettings build() {
    ref.onDispose(() => _disposed = true);
    return ref.read(settingsRepositoryProvider).load();
  }

  Future<void> _commit(AppSettings next) async {
    if (_disposed) return;
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }

  Future<void> setUnit(TemperatureUnit unit) {
    if (state.unit == unit) return Future.value();
    return _commit(state.copyWith(unit: unit));
  }

  Future<void> setDisplayMode(DisplayMode mode) {
    if (state.displayMode == mode) return Future.value();
    return _commit(state.copyWith(displayMode: mode));
  }

  Future<void> setAlertsEnabled(bool enabled) =>
      _commit(state.copyWith(alertsEnabled: enabled));

  Future<void> setLanguage(AppLanguage language) {
    if (state.language == language.code) return Future.value();
    return _commit(state.copyWith(language: language.code));
  }

  Future<void> setReduceMotion(bool value) =>
      _commit(state.copyWith(reduceMotion: value));

  Future<void> setLocationAllowed(bool allowed) =>
      _commit(state.copyWith(locationAllowed: allowed));

  Future<void> completeOnboarding({required bool locationAllowed}) => _commit(
    state.copyWith(onboardingDone: true, locationAllowed: locationAllowed),
  );

  /// Selects a fixed city. The city is remembered and added to saved places.
  Future<void> setManualPlace(Place place) {
    return _commit(
      state.copyWith(
        manualPlace: place,
        savedPlaces: _upsert(state.savedPlaces, place),
      ),
    );
  }

  /// Drops the fixed city so the app falls back to device location / default.
  Future<void> clearManualPlace() => _commit(state.copyWith(manualPlace: null));

  Future<void> removeSavedPlace(Place place) {
    final remaining = state.savedPlaces
        .where((p) => p != place)
        .toList(growable: false);
    final activeWasRemoved = state.manualPlace == place;
    return _commit(
      state.copyWith(
        savedPlaces: remaining,
        manualPlace: activeWasRemoved ? null : state.manualPlace,
      ),
    );
  }

  Future<void> addRecentSearch(Place place) {
    return _commit(
      state.copyWith(
        recentSearches: _upsert(state.recentSearches, place, limit: 6),
      ),
    );
  }

  Future<void> clearRecentSearches() =>
      _commit(state.copyWith(recentSearches: const []));

  static List<Place> _upsert(List<Place> list, Place place, {int? limit}) {
    final next = <Place>[place, ...list.where((p) => p != place)];
    if (limit != null && next.length > limit) return next.sublist(0, limit);
    return next;
  }
}
