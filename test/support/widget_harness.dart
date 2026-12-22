import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/app.dart';
import 'package:weather_app/data/repositories/settings_repository.dart';
import 'package:weather_app/domain/models/app_settings.dart';
import 'package:weather_app/domain/models/place.dart';
import 'package:weather_app/services/location_service.dart';
import 'package:weather_app/state/providers.dart';

import 'test_data.dart';

/// SharedPreferences pre-filled with the given key/values.
Future<SharedPreferences> testPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Prefs that boot straight into the main shell with the given settings.
Future<SharedPreferences> bootPrefs(
  AppSettings settings, {
  Map<String, Object> extra = const {},
}) {
  return testPrefs({
    SettingsRepository.storageKey: jsonEncode(settings.toJson()),
    ...extra,
  });
}

/// Pumps the real [WeatherApp] over a fake API and in-memory location service.
Future<void> pumpApp(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required MockWeatherApi api,
  LocationService? location,
  Size size = const Size(412, 915),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        httpClientProvider.overrideWithValue(api.client),
        if (location != null)
          locationServiceProvider.overrideWithValue(location),
      ],
      child: const WeatherApp(),
    ),
  );
  await tester.pump();
}

/// Advances the fake clock in small steps; repeating animations never settle.
Future<void> advance(
  WidgetTester tester, [
  Duration total = const Duration(seconds: 3),
]) async {
  const step = Duration(milliseconds: 50);
  var elapsed = Duration.zero;
  while (elapsed < total) {
    await tester.pump(step);
    elapsed += step;
  }
}

/// Finds widgets that declare an accessibility label (same contract as
/// `find.bySemanticsLabel`, without needing a live semantics tree).
Finder byLabel(Pattern label) => find.byWidgetPredicate((widget) {
  if (widget is! Semantics) return false;
  final value = widget.properties.label;
  if (value == null) return false;
  return switch (label) {
    String s => value == s,
    RegExp r => r.hasMatch(value),
    _ => value.contains(label),
  };
});

/// Taps the first widget whose accessibility label matches and lets transitions run.
Future<void> tapLabel(
  WidgetTester tester,
  Pattern label, {
  Duration settle = const Duration(milliseconds: 600),
}) async {
  await tester.tap(byLabel(label).first);
  await advance(tester, settle);
}

/// Default main-shell settings for tests that skip onboarding.
const AppSettings shellSettings = AppSettings(onboardingDone: true);

/// Settings with a manual city, for tests that need a specific place.
AppSettings shellSettingsFor(Place place, {bool locationAllowed = false}) =>
    AppSettings(
      onboardingDone: true,
      manualPlace: place,
      locationAllowed: locationAllowed,
    );
