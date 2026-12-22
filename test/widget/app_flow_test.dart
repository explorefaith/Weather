import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/api/open_meteo_mapper.dart';
import 'package:weather_app/data/repositories/settings_repository.dart';
import 'package:weather_app/data/repositories/weather_cache_store.dart';
import 'package:weather_app/domain/models/app_settings.dart';
import 'package:weather_app/services/location_service.dart';

import '../support/test_data.dart';
import '../support/widget_harness.dart';

void main() {
  testWidgets(
    'first launch shows the splash, then the permission explanation, and Not Now opens the home screen',
    (tester) async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api);

      expect(find.text('Preparing your sky'), findsOneWidget);
      expect(find.text('Weather'), findsOneWidget);

      await advance(tester, const Duration(seconds: 1));
      expect(find.text('Preparing your sky'), findsOneWidget);

      await advance(tester, const Duration(milliseconds: 2600));
      expect(find.text('Allow Location Access'), findsOneWidget);
      expect(
        find.text('Get accurate weather for your current location.'),
        findsOneWidget,
      );
      expect(byLabel('Allow'), findsOneWidget);
      expect(byLabel('Not Now'), findsOneWidget);
      expect(
        api.reverseCalls,
        0,
        reason: 'no permission is requested before the user taps Allow',
      );

      await tapLabel(tester, 'Not Now', settle: const Duration(seconds: 1));
      expect(find.text('Feels like 34°C'), findsOneWidget);
      expect(find.text('Dhaka'), findsWidgets);
      expect(find.text('Humidity'), findsOneWidget);
      expect(find.text('Wind'), findsOneWidget);
      expect(find.text('Visibility'), findsOneWidget);
      expect(find.text('Hourly forecast'), findsOneWidget);
      expect(find.text('Sun & Moon'), findsOneWidget);
      expect(find.textContaining('Location off'), findsOneWidget);
      expect(api.forecastCalls, 1);

      final saved = SettingsRepository(prefs).load();
      expect(saved.onboardingDone, isTrue);
      expect(saved.locationAllowed, isFalse);
      expect(saved.manualPlace, isNull);
    },
  );

  testWidgets(
    'Allow with a granted permission loads the device location and shows its name',
    (tester) async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final location = FakeLocationService(
        check: LocationAccess.denied,
        request: LocationAccess.granted,
      );
      await pumpApp(tester, prefs: prefs, api: api, location: location);

      await advance(tester, const Duration(milliseconds: 2900));
      expect(find.text('Allow Location Access'), findsOneWidget);

      await tapLabel(tester, 'Allow', settle: const Duration(seconds: 2));
      expect(find.text('Feels like 27°C'), findsOneWidget);
      expect(find.text('Austin'), findsWidgets);
      expect(api.reverseCalls, 1);
      expect(
        find.textContaining('Location off'),
        findsNothing,
        reason: 'the hint is hidden once a real location is used',
      );

      final saved = SettingsRepository(prefs).load();
      expect(saved.onboardingDone, isTrue);
      expect(saved.locationAllowed, isTrue);
      expect(saved.manualPlace, isNull);
    },
  );

  testWidgets(
    'a denied permission explains the problem and still lets the user continue',
    (tester) async {
      final prefs = await testPrefs();
      final api = MockWeatherApi();
      final location = FakeLocationService(
        check: LocationAccess.denied,
        request: LocationAccess.denied,
      );
      await pumpApp(tester, prefs: prefs, api: api, location: location);

      await advance(tester, const Duration(milliseconds: 2900));
      await tapLabel(
        tester,
        'Allow',
        settle: const Duration(milliseconds: 800),
      );

      expect(find.text('Location permission was denied.'), findsOneWidget);
      expect(byLabel('Try again'), findsOneWidget);
      expect(find.text('Allow Location Access'), findsOneWidget);

      await tapLabel(tester, 'Not Now', settle: const Duration(seconds: 1));
      expect(find.text('Feels like 34°C'), findsOneWidget);
      expect(SettingsRepository(prefs).load().locationAllowed, isFalse);
    },
  );

  testWidgets(
    'changing unit to Fahrenheit and language to Bangla applies across the app and persists',
    (tester) async {
      final prefs = await bootPrefs(shellSettings);
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api);
      await advance(tester, const Duration(seconds: 3));
      expect(find.text('Feels like 34°C'), findsOneWidget);

      await tapLabel(
        tester,
        'Settings',
        settle: const Duration(milliseconds: 700),
      );
      expect(find.text('Temperature Unit'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Weather alerts'), findsOneWidget);
      expect(find.text('About App'), findsOneWidget);
      expect(find.text('Data & Privacy'), findsOneWidget);

      await tester.tap(find.text('Temperature Unit'));
      await advance(tester, const Duration(milliseconds: 600));
      expect(find.text('Fahrenheit (°F)'), findsOneWidget);
      await tester.tap(find.text('Fahrenheit (°F)'));
      await advance(tester, const Duration(milliseconds: 600));

      await tapLabel(tester, 'Home', settle: const Duration(milliseconds: 700));
      expect(byLabel('90°F'), findsOneWidget);
      expect(find.text('Feels like 93°F'), findsOneWidget);
      expect(
        find.text('90°'),
        findsWidgets,
        reason: 'hourly strip also uses Fahrenheit',
      );
      expect(find.text('34°C'), findsNothing);

      await tapLabel(
        tester,
        'Settings',
        settle: const Duration(milliseconds: 700),
      );
      await tester.tap(find.text('Language'));
      await advance(tester, const Duration(milliseconds: 600));
      await tester.tap(find.text('বাংলা'));
      await advance(tester, const Duration(milliseconds: 700));

      expect(find.text('তাপমাত্রার একক'), findsOneWidget);
      expect(find.text('সেটিংস'), findsWidgets);

      await tapLabel(tester, 'হোম', settle: const Duration(milliseconds: 700));
      expect(find.text('অনুভূত হয় 93°F'), findsOneWidget);
      expect(find.text('আর্দ্রতা'), findsOneWidget);

      final saved = SettingsRepository(prefs).load();
      expect(saved.unit, TemperatureUnit.fahrenheit);
      expect(saved.language, 'bn');
    },
  );

  testWidgets(
    'search finds a city, selects it and updates home plus saved places',
    (tester) async {
      final prefs = await bootPrefs(shellSettings);
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api);
      await advance(tester, const Duration(seconds: 3));

      await tapLabel(
        tester,
        'Search city',
        settle: const Duration(milliseconds: 800),
      );
      expect(find.text('Search Location'), findsOneWidget);
      expect(find.text('Popular Cities'), findsOneWidget);
      expect(find.text('Dhaka'), findsWidgets);
      expect(find.text('Tokyo'), findsOneWidget);

      await tester.enterText(find.byType(EditableText).first, 'lon');
      await advance(tester, const Duration(milliseconds: 250));
      expect(api.searchCalls, 0, reason: 'typing is debounced');

      await advance(tester, const Duration(milliseconds: 700));
      expect(api.searchCalls, 1);
      expect(find.text('London'), findsOneWidget);

      await tester.tap(find.text('London'));
      await advance(tester, const Duration(seconds: 1));
      expect(find.text('Feels like 17°C'), findsOneWidget);
      expect(find.text('Location updated'), findsOneWidget);
      expect(find.text('London'), findsWidgets);

      final saved = SettingsRepository(prefs).load();
      expect(saved.manualPlace?.name, 'London');
      expect(saved.recentSearches.first.name, 'London');
      expect(saved.savedPlaces.map((p) => p.name), contains('London'));
    },
  );

  testWidgets('search shows the empty state when nothing matches', (
    tester,
  ) async {
    final prefs = await bootPrefs(shellSettings);
    final api = MockWeatherApi();
    await pumpApp(tester, prefs: prefs, api: api);
    await advance(tester, const Duration(seconds: 3));

    await tapLabel(
      tester,
      'Search city',
      settle: const Duration(milliseconds: 800),
    );
    await tester.enterText(find.byType(EditableText).first, 'Atlantiszzz');
    await advance(tester, const Duration(milliseconds: 900));
    expect(find.text('No places found'), findsOneWidget);
    expect(
      find.text('Check the spelling or try a nearby city.'),
      findsOneWidget,
    );
  });

  testWidgets('search shows an error state with retry that recovers', (
    tester,
  ) async {
    final prefs = await bootPrefs(shellSettings);
    final api = MockWeatherApi()..searchStatus = 500;
    await pumpApp(tester, prefs: prefs, api: api);
    await advance(tester, const Duration(seconds: 3));

    await tapLabel(
      tester,
      'Search city',
      settle: const Duration(milliseconds: 800),
    );
    await tester.enterText(find.byType(EditableText).first, 'lon');
    await advance(tester, const Duration(milliseconds: 900));
    expect(find.text('Could not search right now'), findsOneWidget);

    api.searchStatus = 200;
    await tapLabel(
      tester,
      'Try again',
      settle: const Duration(milliseconds: 600),
    );
    expect(find.text('London'), findsOneWidget);
  });

  testWidgets(
    'cold network failure shows a readable error and retry loads the weather',
    (tester) async {
      final prefs = await bootPrefs(shellSettings);
      final api = MockWeatherApi()..failForecast = true;
      await pumpApp(tester, prefs: prefs, api: api);
      await advance(tester, const Duration(seconds: 3));

      expect(
        find.text('The weather service is unavailable right now.'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Humidity'), findsNothing);

      api.failForecast = false;
      await tapLabel(tester, 'Try again', settle: const Duration(seconds: 1));
      expect(find.text('Feels like 34°C'), findsOneWidget);
      expect(
        find.text('The weather service is unavailable right now.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'offline refresh keeps the cached forecast, labels it as saved, and a successful retry clears the notice',
    (tester) async {
      final prefs = await testPrefs();
      final cached = OpenMeteoMapper.parseForecast(
        forecastJson(temp: 17.0, code: 3, start: '2026-06-15T09:00'),
        place: london,
        fetchedAt: DateTime(2026, 6, 15, 9, 5),
      );
      await WeatherCacheStore(prefs).write(cached);
      await SettingsRepository(prefs).save(shellSettingsFor(london));

      final api = MockWeatherApi()..failForecast = true;
      await pumpApp(tester, prefs: prefs, api: api);
      await advance(tester, const Duration(seconds: 3));

      expect(byLabel('17°C'), findsOneWidget);
      final offlineNotice = find.textContaining(
        'Offline · showing saved data from',
      );
      expect(offlineNotice, findsOneWidget);
      expect(
        find.text('The weather service is unavailable right now.'),
        findsNothing,
      );

      // The notice sits below the fold and above the floating nav bar.
      await tester.dragFrom(const Offset(200, 380), const Offset(0, -520));
      await advance(tester, const Duration(milliseconds: 700));
      expect(tester.getCenter(offlineNotice).dy, lessThan(740));

      api.failForecast = false;
      await tester.tap(offlineNotice);
      await advance(tester, const Duration(seconds: 1));
      expect(find.textContaining('Offline · showing saved data'), findsNothing);
      expect(find.text('Feels like 17°C'), findsOneWidget);
    },
  );

  testWidgets(
    'bottom navigation opens Map, Forecast, Settings and back Home, and details opens from the metrics card',
    (tester) async {
      final prefs = await bootPrefs(
        const AppSettings(onboardingDone: true, savedPlaces: [tokyo]),
      );
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api);
      await advance(tester, const Duration(seconds: 3));

      await tapLabel(tester, 'Map', settle: const Duration(milliseconds: 800));
      expect(find.text('Weather Map'), findsOneWidget);
      expect(
        find.text('Schematic overview · not a navigation map'),
        findsOneWidget,
      );
      expect(find.text('Location overview'), findsOneWidget);
      expect(find.text('Saved cities'), findsOneWidget);

      await tapLabel(
        tester,
        'Forecast',
        settle: const Duration(milliseconds: 800),
      );
      expect(find.text('7-Day Forecast'), findsOneWidget);
      expect(find.text('Hourly · Today'), findsOneWidget);
      expect(find.text('Tue'), findsOneWidget);
      expect(find.text('Tap a day to see its hours'), findsOneWidget);

      await tester.tap(byLabel(RegExp('^Tue,')).first);
      await advance(tester, const Duration(milliseconds: 600));
      expect(find.text('Hourly · Tue, 16 Jun'), findsOneWidget);

      await tapLabel(
        tester,
        'Settings',
        settle: const Duration(milliseconds: 800),
      );
      expect(find.text('Temperature Unit'), findsOneWidget);

      await tapLabel(tester, 'Home', settle: const Duration(milliseconds: 800));
      expect(find.text('Feels like 34°C'), findsOneWidget);

      await tapLabel(
        tester,
        'Weather Details',
        settle: const Duration(seconds: 1),
      );
      expect(find.text('Pressure'), findsOneWidget);
      expect(find.text('UV Index'), findsOneWidget);
      expect(find.text('Dew Point'), findsOneWidget);
      expect(find.text('Wind gusts'), findsOneWidget);
      expect(find.text('Sun & Moon'), findsOneWidget);

      await tapLabel(tester, 'Back', settle: const Duration(seconds: 1));
      expect(find.text('Feels like 34°C'), findsOneWidget);
    },
  );

  testWidgets('settings sub-pages open: Appearance, About and Data & Privacy', (
    tester,
  ) async {
    final prefs = await bootPrefs(shellSettings);
    final api = MockWeatherApi();
    await pumpApp(tester, prefs: prefs, api: api);
    await advance(tester, const Duration(seconds: 3));
    await tapLabel(
      tester,
      'Settings',
      settle: const Duration(milliseconds: 700),
    );

    await tester.tap(find.text('Appearance'));
    await advance(tester, const Duration(milliseconds: 900));
    expect(find.text('Weather responsive'), findsOneWidget);
    expect(find.text('Always light'), findsOneWidget);
    expect(find.text('Reduce motion'), findsOneWidget);
    await tapLabel(tester, 'Back', settle: const Duration(milliseconds: 800));

    await tester.scrollUntilVisible(
      find.text('About App'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('About App'));
    await advance(tester, const Duration(milliseconds: 900));
    expect(find.textContaining('Open-Meteo'), findsWidgets);
    expect(find.text('Open-source licenses'), findsOneWidget);
    await tapLabel(tester, 'Back', settle: const Duration(milliseconds: 800));

    await tester.scrollUntilVisible(
      find.text('Data & Privacy'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Data & Privacy'));
    await advance(tester, const Duration(milliseconds: 900));
    expect(find.text('Stored on this device'), findsOneWidget);
    expect(byLabel('Clear cached data'), findsOneWidget);
    await tapLabel(
      tester,
      'Clear cached data',
      settle: const Duration(milliseconds: 600),
    );
    expect(find.text('Cached data cleared'), findsOneWidget);
  });

  testWidgets('hiding alerts in settings removes the alert card from home', (
    tester,
  ) async {
    final prefs = await bootPrefs(shellSettings);
    final api = MockWeatherApi()
      ..forecastBuilder = (uri) => forecastJson(
        code: 95,
        temp: 30,
        feels: 33,
        dailyMax: 32,
        dailyMin: 26,
      );
    await pumpApp(tester, prefs: prefs, api: api);
    await advance(tester, const Duration(seconds: 3));

    expect(find.text('Thunderstorms ahead'), findsOneWidget);

    await tapLabel(
      tester,
      'Settings',
      settle: const Duration(milliseconds: 700),
    );
    await tester.tap(byLabel('Weather alerts').last);
    await advance(tester, const Duration(milliseconds: 500));
    expect(SettingsRepository(prefs).load().alertsEnabled, isFalse);

    await tapLabel(tester, 'Home', settle: const Duration(milliseconds: 800));
    expect(find.text('Thunderstorms ahead'), findsNothing);
  });

  testWidgets(
    'always-light and reduce-motion settings render a stormy night without errors or lightning motion',
    (tester) async {
      final prefs = await bootPrefs(
        const AppSettings(
          onboardingDone: true,
          displayMode: DisplayMode.light,
          reduceMotion: true,
        ),
      );
      final api = MockWeatherApi()
        ..forecastBuilder = (uri) => forecastJson(
          code: 95,
          isDay: 0,
          temp: 22,
          feels: 24,
          start: '2026-06-15T22:00',
        );
      await pumpApp(tester, prefs: prefs, api: api);
      await advance(tester, const Duration(seconds: 3));

      expect(find.text('Thunderstorms ahead'), findsOneWidget);
      expect(find.text('Feels like 24°C'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
