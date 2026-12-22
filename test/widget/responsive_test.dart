import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_data.dart';
import '../support/widget_harness.dart';

void main() {
  testWidgets(
    'small phone (320x568) at 1.35 text scale: home, tabs, search, details and forecast do not overflow',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final prefs = await bootPrefs(shellSettingsFor(tokyo));
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api, size: const Size(320, 568));
      await advance(tester, const Duration(seconds: 3));

      expect(find.text('Feels like 31°C'), findsOneWidget);
      expect(find.text('Hourly forecast'), findsOneWidget);

      // Scroll the whole home page to build and lay out every section.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
      await advance(tester, const Duration(milliseconds: 600));
      expect(find.text('Sun & Moon'), findsOneWidget);

      for (final tab in ['Map', 'Forecast', 'Settings', 'Home']) {
        await tapLabel(tester, tab, settle: const Duration(milliseconds: 800));
        expect(tester.takeException(), isNull, reason: 'tab $tab');
      }

      await tapLabel(
        tester,
        'Weather Details',
        settle: const Duration(seconds: 1),
      );
      expect(find.text('Pressure'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
      await advance(tester, const Duration(milliseconds: 500));
      await tapLabel(tester, 'Back', settle: const Duration(seconds: 1));

      await tapLabel(
        tester,
        'Search city',
        settle: const Duration(milliseconds: 800),
      );
      expect(find.text('Popular Cities'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await advance(tester, const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'small phone (320x568) at 1.35 text scale: permission screen fits',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final prefs = await testPrefs();
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api, size: const Size(320, 568));
      await advance(tester, const Duration(milliseconds: 2900));

      expect(find.text('Allow Location Access'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tablet (834x1112) lays out the home and forecast tabs without overflow',
    (tester) async {
      final prefs = await bootPrefs(shellSettingsFor(london));
      final api = MockWeatherApi();
      await pumpApp(
        tester,
        prefs: prefs,
        api: api,
        size: const Size(834, 1112),
      );
      await advance(tester, const Duration(seconds: 3));

      expect(find.text('Feels like 17°C'), findsOneWidget);
      await tapLabel(
        tester,
        'Forecast',
        settle: const Duration(milliseconds: 800),
      );
      expect(find.text('7-Day Forecast'), findsOneWidget);
      await tapLabel(tester, 'Map', settle: const Duration(milliseconds: 800));
      expect(find.text('Weather Map'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'short landscape window (740x360) keeps home scrollable without overflow',
    (tester) async {
      final prefs = await bootPrefs(shellSettings);
      final api = MockWeatherApi();
      await pumpApp(tester, prefs: prefs, api: api, size: const Size(740, 360));
      await advance(tester, const Duration(seconds: 3));

      expect(find.text('Feels like 34°C'), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await advance(tester, const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
    },
  );
}
